-- Migration: 011_answer_recording.sql
-- Description: Server-side answer evaluation RPC with ACID transaction, idempotency,
--              SM-2 spaced-repetition state updates, and Bayesian topic mastery updates.
-- Reversible: Yes (see 011_answer_recording.down.sql)

BEGIN;

CREATE OR REPLACE FUNCTION public.submit_answer(
    p_item_id uuid,
    p_chosen text,
    p_client_id uuid,
    p_ms_taken integer DEFAULT NULL,
    p_session_id uuid DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id uuid;
    v_topic text;
    v_source text;
    v_source_id text;
    v_correct_answer text;
    v_explanation text;
    v_chosen_clean text;
    v_key_clean text;
    v_correct boolean;
    v_existing_correct boolean;
    v_existing_answer text;
    v_existing_explanation text;
BEGIN
    -- 1. Identify user from JWT or session setting
    v_user_id := coalesce(auth.uid(), nullif(current_setting('request.jwt.claim.sub', true), '')::uuid);
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required to submit answers';
    END IF;

    IF p_client_id IS NULL THEN
        RAISE EXCEPTION 'client_id is required for idempotent submission';
    END IF;

    -- 2. Idempotency check: Return existing stored result if client_id already exists for this user
    SELECT 
        a.correct, 
        coalesce(nullif(btrim(q.correct_answer), ''), nullif(btrim(q.correct_option), '')),
        q.explanation
    INTO 
        v_existing_correct, 
        v_existing_answer, 
        v_existing_explanation
    FROM public.attempts a
    JOIN public.items i ON i.id = a.item_id
    LEFT JOIN public.questions q ON (i.source = 'questions' AND i.source_id = q.id::text)
    WHERE a.user_id = v_user_id AND a.client_id = p_client_id;

    IF FOUND THEN
        RETURN jsonb_build_object(
            'correct', v_existing_correct,
            'correct_answer', v_existing_answer,
            'explanation', v_existing_explanation
        );
    END IF;

    -- 3. Lookup item and server-side ground truth answer
    SELECT 
        i.topic,
        i.source,
        i.source_id,
        coalesce(nullif(btrim(q.correct_answer), ''), nullif(btrim(q.correct_option), '')),
        q.explanation
    INTO
        v_topic,
        v_source,
        v_source_id,
        v_correct_answer,
        v_explanation
    FROM public.items i
    LEFT JOIN public.questions q ON (i.source = 'questions' AND i.source_id = q.id::text)
    WHERE i.id = p_item_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Item % does not exist', p_item_id;
    END IF;

    -- 4. Server decides correctness
    v_chosen_clean := lower(btrim(coalesce(p_chosen, '')));
    v_key_clean := lower(btrim(coalesce(v_correct_answer, '')));

    IF v_key_clean IS NULL OR v_key_clean = '' THEN
        -- Unkeyed or draft question
        v_correct := NULL;
    ELSE
        v_correct := (v_chosen_clean = v_key_clean);
    END IF;

    -- 5. Insert append-only attempt (with unique collision guard for racing calls)
    BEGIN
        INSERT INTO public.attempts (
            id,
            user_id,
            item_id,
            session_id,
            chosen,
            correct,
            ms_taken,
            shown_at,
            answered_at,
            client_id
        )
        VALUES (
            gen_random_uuid(),
            v_user_id,
            p_item_id,
            p_session_id,
            p_chosen,
            v_correct,
            p_ms_taken,
            coalesce(now() - ((coalesce(p_ms_taken, 0) || ' milliseconds')::interval), now()),
            now(),
            p_client_id
        );
    EXCEPTION WHEN unique_violation THEN
        SELECT 
            a.correct, 
            coalesce(nullif(btrim(q.correct_answer), ''), nullif(btrim(q.correct_option), '')),
            q.explanation
        INTO 
            v_existing_correct, 
            v_existing_answer, 
            v_existing_explanation
        FROM public.attempts a
        JOIN public.items i ON i.id = a.item_id
        LEFT JOIN public.questions q ON (i.source = 'questions' AND i.source_id = q.id::text)
        WHERE a.user_id = v_user_id AND a.client_id = p_client_id;

        RETURN jsonb_build_object(
            'correct', v_existing_correct,
            'correct_answer', v_existing_answer,
            'explanation', v_existing_explanation
        );
    END;

    -- 6. Update user_item_state (SM-2 Spaced Repetition)
    INSERT INTO public.user_item_state (
        user_id,
        item_id,
        seen_count,
        last_seen,
        ease,
        interval_days,
        due_at,
        lapses
    )
    VALUES (
        v_user_id,
        p_item_id,
        1,
        now(),
        CASE WHEN coalesce(v_correct, false) THEN 2.5 ELSE 2.3 END,
        1,
        now() + interval '1 day',
        CASE WHEN coalesce(v_correct, false) THEN 0 ELSE 1 END
    )
    ON CONFLICT (user_id, item_id) DO UPDATE SET
        seen_count = user_item_state.seen_count + 1,
        last_seen = now(),
        ease = CASE 
            WHEN coalesce(v_correct, false) THEN 
                greatest(1.3, user_item_state.ease + 0.05)
            ELSE 
                greatest(1.3, user_item_state.ease - 0.20)
        END,
        interval_days = CASE
            WHEN coalesce(v_correct, false) THEN
                CASE 
                    WHEN user_item_state.seen_count = 1 THEN 6
                    ELSE greatest(1, round(user_item_state.interval_days * user_item_state.ease)::int)
                END
            ELSE 1
        END,
        due_at = now() + (
            CASE
                WHEN coalesce(v_correct, false) THEN
                    CASE 
                        WHEN user_item_state.seen_count = 1 THEN interval '6 days'
                        ELSE (greatest(1, round(user_item_state.interval_days * user_item_state.ease)::int) || ' days')::interval
                    END
                ELSE interval '1 day'
            END
        ),
        lapses = CASE
            WHEN coalesce(v_correct, false) THEN user_item_state.lapses
            ELSE user_item_state.lapses + 1
        END;

    -- 7. Update user_topic_mastery (Bayesian learner model)
    INSERT INTO public.user_topic_mastery (
        user_id,
        topic,
        mu,
        sigma,
        answered,
        correct,
        updated_at
    )
    VALUES (
        v_user_id,
        v_topic,
        CASE WHEN coalesce(v_correct, false) THEN 26.25 ELSE 23.75 END,
        8.16,
        1,
        CASE WHEN coalesce(v_correct, false) THEN 1 ELSE 0 END,
        now()
    )
    ON CONFLICT (user_id, topic) DO UPDATE SET
        answered = user_topic_mastery.answered + 1,
        correct = user_topic_mastery.correct + CASE WHEN coalesce(v_correct, false) THEN 1 ELSE 0 END,
        mu = CASE 
            WHEN coalesce(v_correct, false) THEN 
                user_topic_mastery.mu + least(2.5, user_topic_mastery.sigma * 0.15)
            ELSE 
                greatest(0.0, user_topic_mastery.mu - least(2.5, user_topic_mastery.sigma * 0.15))
        END,
        sigma = greatest(1.5, user_topic_mastery.sigma * 0.98),
        updated_at = now();

    -- 8. Return result
    RETURN jsonb_build_object(
        'correct', v_correct,
        'correct_answer', v_correct_answer,
        'explanation', v_explanation
    );
END;
$$;

-- Security & Permissions
REVOKE ALL ON FUNCTION public.submit_answer(uuid, text, uuid, integer, uuid) FROM public, anon;
GRANT EXECUTE ON FUNCTION public.submit_answer(uuid, text, uuid, integer, uuid) TO authenticated;

COMMIT;

