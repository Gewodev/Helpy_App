-- Helpy: Atomic per-user daily quota for AI food photo analysis (OWASP API4 defense)
-- Enforced in PostgreSQL with RLS so quotas persist across Edge Function cold starts.

CREATE TABLE IF NOT EXISTS public.photo_usage_daily (
  user_id       UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  usage_date    DATE NOT NULL DEFAULT (CURRENT_DATE AT TIME ZONE 'UTC'),
  request_count INTEGER NOT NULL DEFAULT 0 CHECK (request_count >= 0),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (user_id, usage_date)
);

ALTER TABLE public.photo_usage_daily ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users read own photo usage" ON public.photo_usage_daily;
CREATE POLICY "Users read own photo usage"
  ON public.photo_usage_daily
  FOR SELECT
  USING (auth.uid() = user_id);

CREATE OR REPLACE FUNCTION public.consume_photo_quota(p_daily_limit INTEGER DEFAULT 25)
RETURNS TABLE (allowed BOOLEAN, used_today INTEGER, remaining INTEGER)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_uid   UUID := auth.uid();
  v_today DATE := (CURRENT_DATE AT TIME ZONE 'UTC');
  v_count INTEGER;
BEGIN
  IF v_uid IS NULL OR p_daily_limit < 1 THEN
    RETURN QUERY SELECT FALSE, 0, 0;
    RETURN;
  END IF;

  INSERT INTO public.photo_usage_daily (user_id, usage_date, request_count)
  VALUES (v_uid, v_today, 0)
  ON CONFLICT (user_id, usage_date) DO NOTHING;

  UPDATE public.photo_usage_daily
  SET request_count = request_count + 1,
      updated_at = NOW()
  WHERE user_id = v_uid
    AND usage_date = v_today
    AND request_count < p_daily_limit
  RETURNING request_count INTO v_count;

  IF NOT FOUND THEN
    SELECT request_count INTO v_count
    FROM public.photo_usage_daily
    WHERE user_id = v_uid AND usage_date = v_today;
    RETURN QUERY SELECT FALSE, COALESCE(v_count, p_daily_limit), 0;
  ELSE
    RETURN QUERY SELECT TRUE, v_count, GREATEST(p_daily_limit - v_count, 0);
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.consume_photo_quota(INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.consume_photo_quota(INTEGER) TO authenticated;
