// Gemini proxy for the Dawnlit app. Keeps the Gemini key on the server and
// only answers requests carrying a valid Firebase ID token for this project.
//
// Deploy:
//   supabase secrets set --env-file tutor_secrets.env   (GCP_SA_KEY_B64, from scripts/tutor_vertex_setup.py)
//   supabase functions deploy ai-tutor --no-verify-jwt
// Fallback without a service account: supabase secrets set GEMINI_API_KEY=...
// (--no-verify-jwt because callers are verified by their Firebase token below,
//  not by a Supabase session.)

import { createRemoteJWKSet, importPKCS8, jwtVerify, SignJWT } from "https://deno.land/x/jose@v5.2.0/index.ts";

const PROJECT = Deno.env.get("FIREBASE_PROJECT_ID") ?? "arunachal-exam-app";
const GEMINI_KEY = Deno.env.get("GEMINI_API_KEY") ?? "";
const ALLOWED_MODELS = new Set(["gemini-3.6-flash"]);
const MAX_BODY_BYTES = 2_000_000; // one compressed photo plus a short chat
// Tutor questions one student may ask per day (India time). Keeps the monthly
// Gemini credit from being drained by a single account. Change with:
//   supabase secrets set AI_DAILY_LIMIT=40
const DAILY_LIMIT = Number(Deno.env.get("AI_DAILY_LIMIT") ?? "30");
// Vertex AI route. The Gemini API account is prepay-only, so the Developer
// Program credit (on the Cloud billing account) can't pay for it; Vertex AI
// bills that account directly. Set GCP_SA_KEY_B64 to the base64 of a service
// account JSON key that has roles/aiplatform.user. Without it the function
// falls back to the Gemini API with GEMINI_API_KEY.
const SA_KEY_B64 = Deno.env.get("GCP_SA_KEY_B64") ?? "";
const SA = SA_KEY_B64 ? JSON.parse(atob(SA_KEY_B64)) as { client_email: string; private_key: string; project_id: string } : null;
const VERTEX_PROJECT = Deno.env.get("VERTEX_PROJECT") ?? SA?.project_id ?? "";
const VERTEX_LOCATION = Deno.env.get("VERTEX_LOCATION") ?? "global";
// The app asks for gemini-3.6-flash, which Vertex AI does not serve to this
// project; on the Vertex route every request uses this model instead
// (checked 2026-12-07: only gemini-3-flash-preview on "global" answered).
// Change it with: supabase secrets set VERTEX_MODEL=...
const VERTEX_MODEL = Deno.env.get("VERTEX_MODEL") ?? "gemini-3-flash-preview";

let cachedToken = { value: "", expires: 0 };
/** OAuth access token for the service account, reused until a minute before it expires. */
async function vertexToken(): Promise<string> {
  if (cachedToken.value && Date.now() < cachedToken.expires - 60_000) return cachedToken.value;
  const now = Math.floor(Date.now() / 1000);
  const assertion = await new SignJWT({ scope: "https://www.googleapis.com/auth/cloud-platform" })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(SA!.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt(now)
    .setExpirationTime(now + 3600)
    .sign(await importPKCS8(SA!.private_key, "RS256"));
  const r = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({ grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer", assertion }),
  });
  if (!r.ok) throw new Error(`token ${r.status} ${await r.text()}`);
  const t = await r.json();
  cachedToken = { value: t.access_token, expires: Date.now() + t.expires_in * 1000 };
  return cachedToken.value;
}

/** URL and auth header for one generateContent call on the configured route. */
async function upstreamFor(model: string): Promise<{ url: string; headers: Record<string, string> }> {
  if (SA) {
    const host = VERTEX_LOCATION === "global" ? "aiplatform.googleapis.com" : `${VERTEX_LOCATION}-aiplatform.googleapis.com`;
    return {
      url: `https://${host}/v1/projects/${VERTEX_PROJECT}/locations/${VERTEX_LOCATION}/publishers/google/models/${VERTEX_MODEL}:generateContent`,
      headers: { Authorization: `Bearer ${await vertexToken()}` },
    };
  }
  return {
    url: `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
    headers: { "x-goog-api-key": GEMINI_KEY },
  };
}
// Supabase fills these two in for every edge function.
const SB_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SB_SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

/** Today's date in India (UTC+5:30), so the limit resets at local midnight. */
const indiaDay = () => new Date(Date.now() + 5.5 * 3600_000).toISOString().slice(0, 10);

/** Adds one to the student's count for today and returns the new total.
 *  Returns null when the counter can't be reached, so the tutor still works. */
async function bumpUsage(uid: string): Promise<number | null> {
  if (!SB_URL || !SB_SERVICE_KEY) return null;
  try {
    const r = await fetch(`${SB_URL}/rest/v1/rpc/bump_ai_usage`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        apikey: SB_SERVICE_KEY,
        Authorization: `Bearer ${SB_SERVICE_KEY}`,
      },
      body: JSON.stringify({ p_uid: uid, p_day: indiaDay() }),
    });
    if (!r.ok) {
      console.error("usage counter failed", r.status);
      return null;
    }
    const n = await r.json();
    return typeof n === "number" ? n : null;
  } catch (e) {
    console.error("usage counter error", e);
    return null;
  }
}

const jwks = createRemoteJWKSet(
  new URL("https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"),
);

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-firebase-token",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const json = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json(405, { error: "method not allowed" });
  if (!GEMINI_KEY && !SA) return json(500, { error: "server not configured" });

  const token = req.headers.get("x-firebase-token") ?? "";
  let uid = "";
  try {
    const { payload } = await jwtVerify(token, jwks, {
      issuer: `https://securetoken.google.com/${PROJECT}`,
      audience: PROJECT,
    });
    uid = String(payload.sub ?? "");
  } catch {
    return json(401, { error: "sign in required" });
  }
  if (!uid) return json(401, { error: "sign in required" });

  const raw = await req.text();
  if (raw.length > MAX_BODY_BYTES) return json(413, { error: "request too large" });

  let model: string, request: unknown;
  try {
    ({ model, request } = JSON.parse(raw));
  } catch {
    return json(400, { error: "bad json" });
  }
  if (!ALLOWED_MODELS.has(model)) return json(400, { error: "model not allowed" });

  // Counted only after the request is known to be valid, so bad calls are free.
  const used = await bumpUsage(uid);
  if (used !== null && used > DAILY_LIMIT) {
    return json(429, { error: "daily_limit", limit: DAILY_LIMIT });
  }

  let target: { url: string; headers: Record<string, string> };
  try {
    target = await upstreamFor(model);
  } catch (e) {
    console.error("vertex auth failed", e);
    return json(502, { error: "upstream auth failed" });
  }
  const upstream = await fetch(target.url, {
    method: "POST",
    headers: { "Content-Type": "application/json", ...target.headers },
    body: JSON.stringify(request),
  });
  return new Response(await upstream.text(), {
    status: upstream.status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
});
