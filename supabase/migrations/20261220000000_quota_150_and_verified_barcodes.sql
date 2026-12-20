-- Helpy: Raise default daily AI quota to 150 and add shared verified barcode catalog flywheel

CREATE OR REPLACE FUNCTION public.consume_photo_quota(p_daily_limit INTEGER DEFAULT 150)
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

CREATE TABLE IF NOT EXISTS public.verified_barcodes (
  gtin13      TEXT PRIMARY KEY CHECK (gtin13 ~ '^\d{8,14}$'),
  name        TEXT NOT NULL CHECK (char_length(name) BETWEEN 2 AND 120),
  brand       TEXT CHECK (brand IS NULL OR char_length(brand) <= 60),
  serving     TEXT NOT NULL DEFAULT '100 g' CHECK (char_length(serving) BETWEEN 2 AND 24),
  calories    DOUBLE PRECISION NOT NULL CHECK (calories >= 0 AND calories <= 950),
  protein     DOUBLE PRECISION NOT NULL CHECK (protein >= 0 AND protein <= 100),
  carbs       DOUBLE PRECISION NOT NULL CHECK (carbs >= 0 AND carbs <= 100),
  fat         DOUBLE PRECISION NOT NULL CHECK (fat >= 0 AND fat <= 100),
  source      TEXT NOT NULL DEFAULT 'Comunidad verificada' CHECK (char_length(source) <= 60),
  created_by  UUID REFERENCES auth.users(id) ON DELETE SET NULL,
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.verified_barcodes ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public read verified barcodes" ON public.verified_barcodes;
CREATE POLICY "Public read verified barcodes"
  ON public.verified_barcodes
  FOR SELECT
  TO anon, authenticated
  USING (true);

DROP POLICY IF EXISTS "Authenticated insert own verified barcodes" ON public.verified_barcodes;
CREATE POLICY "Authenticated insert own verified barcodes"
  ON public.verified_barcodes
  FOR INSERT
  TO authenticated
  WITH CHECK (auth.uid() = created_by);

DROP POLICY IF EXISTS "Authenticated update own verified barcodes" ON public.verified_barcodes;
CREATE POLICY "Authenticated update own verified barcodes"
  ON public.verified_barcodes
  FOR UPDATE
  TO authenticated
  USING (auth.uid() = created_by)
  WITH CHECK (auth.uid() = created_by);

REVOKE ALL ON public.verified_barcodes FROM PUBLIC, anon, authenticated;
GRANT SELECT ON public.verified_barcodes TO anon, authenticated;
GRANT INSERT, UPDATE ON public.verified_barcodes TO authenticated;
