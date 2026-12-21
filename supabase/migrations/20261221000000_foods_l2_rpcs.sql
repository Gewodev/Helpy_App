-- Helpy: Trigram search & L2 barcode resolution RPCs backed by public.verified_barcodes

CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE INDEX IF NOT EXISTS verified_barcodes_name_brand_trgm_idx
  ON public.verified_barcodes
  USING gin (lower(name || ' ' || coalesce(brand, '')) gin_trgm_ops);

CREATE OR REPLACE FUNCTION public.resolve_barcode_l2(p_gtin13 TEXT)
RETURNS JSONB
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
  SELECT jsonb_build_object(
    'gtin13', vb.gtin13,
    'canonical_name', vb.name,
    'brand_name', vb.brand,
    'base_unit', CASE WHEN vb.serving ~* '\bml\b' THEN 'ml' ELSE 'g' END,
    'servings', jsonb_build_array(jsonb_build_object('description', vb.serving)),
    'per_100g', jsonb_build_object(
      'energy_kcal', vb.calories,
      'protein_g', vb.protein,
      'carbs_g', vb.carbs,
      'fat_g', vb.fat
    ),
    'source_system', vb.source,
    'trust_tier', 'COMMUNITY_VERIFIED'
  )
  FROM public.verified_barcodes vb
  WHERE vb.gtin13 = p_gtin13
     OR vb.gtin13 = lpad(p_gtin13, 13, '0')
  LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.search_foods_l2(
  p_query TEXT,
  p_region TEXT DEFAULT 'PE',
  p_limit INTEGER DEFAULT 20
)
RETURNS TABLE (
  food_id TEXT,
  canonical_name TEXT,
  brand_name TEXT,
  base_unit TEXT,
  source_system TEXT,
  trust_tier TEXT,
  energy_kcal DOUBLE PRECISION,
  protein_g DOUBLE PRECISION,
  carbs_total_g DOUBLE PRECISION,
  fat_total_g DOUBLE PRECISION
)
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
  WITH q AS (
    SELECT
      trim(lower(coalesce(p_query, ''))) AS raw_q,
      least(greatest(coalesce(p_limit, 20), 1), 50) AS lim
  )
  SELECT
    vb.gtin13 AS food_id,
    vb.name AS canonical_name,
    vb.brand AS brand_name,
    CASE WHEN vb.serving ~* '\bml\b' THEN 'ml' ELSE 'g' END AS base_unit,
    vb.source AS source_system,
    'COMMUNITY_VERIFIED'::TEXT AS trust_tier,
    vb.calories AS energy_kcal,
    vb.protein AS protein_g,
    vb.carbs AS carbs_total_g,
    vb.fat AS fat_total_g
  FROM public.verified_barcodes vb, q
  WHERE char_length(q.raw_q) >= 2
    AND (
      lower(vb.name || ' ' || coalesce(vb.brand, '')) LIKE '%' || q.raw_q || '%'
      OR lower(coalesce(vb.brand, '') || ' ' || vb.name) LIKE '%' || q.raw_q || '%'
      OR similarity(lower(vb.name || ' ' || coalesce(vb.brand, '')), q.raw_q) > 0.18
      OR vb.gtin13 = q.raw_q
      OR NOT EXISTS (
        SELECT 1
        FROM regexp_split_to_table(q.raw_q, '\s+') AS tok
        WHERE char_length(tok) >= 2
          AND position(tok IN lower(vb.name || ' ' || coalesce(vb.brand, ''))) = 0
      )
    )
  ORDER BY
    CASE
      WHEN vb.gtin13 = q.raw_q THEN 100
      WHEN lower(vb.name) = q.raw_q THEN 90
      WHEN lower(coalesce(vb.brand, '') || ' ' || vb.name) LIKE q.raw_q || '%' THEN 75
      WHEN lower(vb.name || ' ' || coalesce(vb.brand, '')) LIKE '%' || q.raw_q || '%' THEN 60
      WHEN NOT EXISTS (
        SELECT 1
        FROM regexp_split_to_table(q.raw_q, '\s+') AS tok
        WHERE char_length(tok) >= 2
          AND position(tok IN lower(vb.name || ' ' || coalesce(vb.brand, ''))) = 0
      ) THEN 50
      ELSE 0
    END
    + (similarity(lower(vb.name || ' ' || coalesce(vb.brand, '')), q.raw_q) * 40) DESC,
    char_length(vb.name) ASC
  LIMIT (SELECT lim FROM q);
$$;

REVOKE ALL ON FUNCTION public.resolve_barcode_l2(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.resolve_barcode_l2(TEXT) TO anon, authenticated;

REVOKE ALL ON FUNCTION public.search_foods_l2(TEXT, TEXT, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.search_foods_l2(TEXT, TEXT, INTEGER) TO anon, authenticated;
