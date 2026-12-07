"""Check a service-account key against Vertex AI, then write the Supabase secret file.

usage: python scripts/tutor_vertex_setup.py path/to/tutor-key.json [model]

1. Gets an access token with the key and asks Vertex AI for a one-word reply,
   the same call the ai-tutor function makes.
2. If that works, writes tutor_secrets.env (gitignored) containing
   GCP_SA_KEY_B64=<base64 of the key>, for:
       supabase secrets set --env-file tutor_secrets.env --project-ref fllopztywwblbucvaths
   Delete tutor_secrets.env and the key file afterwards.
Never prints the key.
"""
import base64
import json
import os
import sys

import google.auth.transport.requests
import requests
from google.oauth2 import service_account

key_path = sys.argv[1]
model = sys.argv[2] if len(sys.argv) > 2 else 'gemini-3-flash-preview'  # VERTEX_MODEL default in ai-tutor
info = json.load(open(key_path, encoding='utf-8'))
creds = service_account.Credentials.from_service_account_info(
    info, scopes=['https://www.googleapis.com/auth/cloud-platform'])
creds.refresh(google.auth.transport.requests.Request())
print('token ok for', info['client_email'])

url = (f"https://aiplatform.googleapis.com/v1/projects/{info['project_id']}/locations/global"
       f"/publishers/google/models/{model}:generateContent")
body = {'system_instruction': {'parts': [{'text': 'You are a test.'}]},
        'contents': [{'role': 'user', 'parts': [{'text': 'Reply with the single word: ready'}]}]}
r = requests.post(url, json=body, headers={'Authorization': f'Bearer {creds.token}'}, timeout=60)
if r.status_code != 200:
    sys.exit(f'Vertex AI refused: HTTP {r.status_code} {r.text[:400]}')
print('Vertex AI reply:', r.json()['candidates'][0]['content']['parts'][0]['text'].strip()[:40])

out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tutor_secrets.env')
with open(out, 'w', encoding='utf-8') as f:
    f.write('GCP_SA_KEY_B64=' + base64.b64encode(json.dumps(info).encode()).decode() + '\n')
print('wrote', out)
