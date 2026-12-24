-- Helpy Nutrition Mirror, Barcode Cascade (L2) & Scan-to-Add Flywheel Schema
-- Compatible with standard Supabase PostgreSQL (pg_trgm). All nutrients normalized strictly per 100 g / 100 ml.

create extension if not exists pg_trgm;

do $$ begin
  create type public.food_type_enum as enum ('GENERIC', 'BRAND', 'RESTAURANT', 'COMPOSITE_RECIPE');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.food_form_enum as enum ('SOLID', 'LIQUID', 'BEVERAGE');
exception when duplicate_object then null; end $$;

do $$ begin
  create type public.trust_tier_enum as enum (
    'OFFICIAL_TABLE',
    'CURATED_RECIPE',
    'BRAND_VERIFIED',
    'COMMUNITY_VERIFIED',
    'UNVERIFIED_USER'
  );
exception when duplicate_object then null; end $$;

-- 1. Master foods catalog (strictly per 100 g or 100 ml; NULL = missing, never 0)
create table if not exists public.foods (
  food_id uuid primary key default gen_random_uuid(),
  canonical_name text not null,
  brand_name text,
  food_type public.food_type_enum not null default 'GENERIC',
  food_form public.food_form_enum not null default 'SOLID',
  density_g_per_ml numeric(6,4) not null default 1.0000 check (density_g_per_ml > 0),
  base_unit varchar(4) not null default 'g' check (base_unit in ('g', 'ml')),
  edible_portion_pct numeric(5,2) not null default 100.00 check (edible_portion_pct > 0 and edible_portion_pct <= 100),
  source_system varchar(32) not null, -- 'TPCA_2023', 'USDA_FDC', 'OFF_PE', 'FATSECRET', 'USER_OCR'
  source_external_id text,
  country_code char(2) not null default 'PE',
  trust_tier public.trust_tier_enum not null default 'UNVERIFIED_USER',
  -- Nutrients per 100 g / 100 ml
  energy_kcal numeric(8,2) not null check (energy_kcal >= 0 and energy_kcal <= 950),
  protein_g numeric(8,3) not null check (protein_g >= 0 and protein_g <= 100),
  carbs_total_g numeric(8,3) not null check (carbs_total_g >= 0 and carbs_total_g <= 100),
  fiber_g numeric(8,3) check (fiber_g is null or (fiber_g >= 0 and fiber_g <= 100)),
  sugar_g numeric(8,3) check (sugar_g is null or (sugar_g >= 0 and sugar_g <= 100)),
  added_sugar_g numeric(8,3) check (added_sugar_g is null or (added_sugar_g >= 0 and added_sugar_g <= 100)),
  fat_total_g numeric(8,3) not null check (fat_total_g >= 0 and fat_total_g <= 100),
  fat_saturated_g numeric(8,3) check (fat_saturated_g is null or (fat_saturated_g >= 0 and fat_saturated_g <= 100)),
  fat_trans_g numeric(8,3) check (fat_trans_g is null or (fat_trans_g >= 0 and fat_trans_g <= 100)),
  sodium_mg numeric(9,2) check (sodium_mg is null or sodium_mg >= 0),
  potassium_mg numeric(9,2) check (potassium_mg is null or potassium_mg >= 0),
  calcium_mg numeric(9,2) check (calcium_mg is null or calcium_mg >= 0),
  iron_mg numeric(8,3) check (iron_mg is null or iron_mg >= 0),
  vitamin_a_mcg numeric(9,2) check (vitamin_a_mcg is null or vitamin_a_mcg >= 0),
  vitamin_c_mg numeric(8,2) check (vitamin_c_mg is null or vitamin_c_mg >= 0),
  vitamin_d_mcg numeric(8,3) check (vitamin_d_mcg is null or vitamin_d_mcg >= 0),
  allergens_json jsonb not null default '{}'::jsonb,
  popularity_score integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create unique index if not exists idx_foods_source_external
  on public.foods (source_system, source_external_id)
  where source_external_id is not null;

create index if not exists idx_foods_name_trgm
  on public.foods using gin (canonical_name gin_trgm_ops);

create index if not exists idx_foods_country_trust
  on public.foods (country_code, trust_tier, popularity_score desc);

-- 2. Regional aliases & culinary synonyms (palta/aguacate, choclo/elote, kion/jengibre)
create table if not exists public.food_aliases (
  alias_id bigserial primary key,
  food_id uuid not null references public.foods(food_id) on delete cascade,
  alias_text text not null,
  locale varchar(10) not null default 'es-PE',
  is_primary boolean not null default false
);

create index if not exists idx_food_aliases_food_id
  on public.food_aliases (food_id);

create index if not exists idx_food_aliases_trgm
  on public.food_aliases using gin (alias_text gin_trgm_ops);

-- 3. Cultural & label servings (INS/CENAN household measures + commercial portions)
create table if not exists public.food_servings (
  serving_id uuid primary key default gen_random_uuid(),
  food_id uuid not null references public.foods(food_id) on delete cascade,
  serving_description text not null,
  measurement_unit text not null,
  number_of_units numeric(8,3) not null default 1.000 check (number_of_units > 0),
  metric_serving_amount numeric(9,3) not null check (metric_serving_amount > 0),
  metric_serving_unit varchar(4) not null default 'g' check (metric_serving_unit in ('g', 'ml')),
  is_default boolean not null default false
);

create index if not exists idx_food_servings_food_id
  on public.food_servings (food_id);

-- 4. Normalized GTIN-13 barcodes (GS1 Mod-10 validated at write time)
create table if not exists public.food_barcodes (
  gtin13 char(13) primary key check (gtin13 ~ '^\d{13}$'),
  raw_symbology varchar(16) not null default 'EAN13',
  gs1_prefix char(3) not null check (gs1_prefix ~ '^\d{3}$'),
  food_id uuid not null references public.foods(food_id) on delete cascade,
  source_provider varchar(32) not null, -- 'INTERNAL_PE', 'OFF_PARQUET', 'OFF_LIVE', 'USDA_BRANDED', 'FATSECRET', 'USER_OCR'
  verified_count integer not null default 1,
  last_verified_at timestamptz not null default now()
);

create index if not exists idx_food_barcodes_food_id
  on public.food_barcodes (food_id);

create index if not exists idx_food_barcodes_gs1_prefix
  on public.food_barcodes (gs1_prefix);

-- 5. Composite recipes with FAO/Bognár yield factors & USDA R6 retention codes
create table if not exists public.recipe_components (
  recipe_food_id uuid not null references public.foods(food_id) on delete cascade,
  ingredient_food_id uuid not null references public.foods(food_id) on delete restrict,
  raw_weight_g numeric(9,2) not null check (raw_weight_g > 0),
  cooking_method varchar(32) not null default 'BOILED',
  yield_factor numeric(5,3) not null default 1.000 check (yield_factor > 0 and yield_factor <= 5.0),
  retention_profile varchar(32),
  is_occluded boolean not null default false,
  primary key (recipe_food_id, ingredient_food_id)
);

-- 6. Scan-to-Add Flywheel moderation queue & distinct voter tracking
create table if not exists public.submission_moderation_queue (
  submission_id uuid primary key default gen_random_uuid(),
  submitted_by uuid not null references auth.users(id) on delete cascade,
  gtin13 char(13) not null check (gtin13 ~ '^\d{13}$'),
  canonical_name text not null,
  brand_name text,
  serving_size text,
  base_unit varchar(4) not null default 'g' check (base_unit in ('g', 'ml')),
  energy_kcal numeric(8,2) not null check (energy_kcal >= 0 and energy_kcal <= 950),
  protein_g numeric(8,3) not null check (protein_g >= 0 and protein_g <= 100),
  carbs_total_g numeric(8,3) not null check (carbs_total_g >= 0 and carbs_total_g <= 100),
  fiber_g numeric(8,3) default 0 check (fiber_g >= 0 and fiber_g <= 100),
  fat_total_g numeric(8,3) not null check (fat_total_g >= 0 and fat_total_g <= 100),
  sodium_mg numeric(9,2) check (sodium_mg is null or sodium_mg >= 0),
  payload_json jsonb not null default '{}'::jsonb,
  atwater_delta_pct numeric(6,2) not null,
  atwater_ok boolean not null default false,
  consensus_votes integer not null default 1,
  status varchar(16) not null default 'PENDING' check (status in ('PENDING', 'APPROVED', 'REJECTED')),
  promoted_food_id uuid references public.foods(food_id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_submission_queue_gtin_status
  on public.submission_moderation_queue (gtin13, status);

create table if not exists public.submission_votes (
  submission_id uuid not null references public.submission_moderation_queue(submission_id) on delete cascade,
  voter_id uuid not null references auth.users(id) on delete cascade,
  voted_at timestamptz not null default now(),
  primary key (submission_id, voter_id)
);

-- Utility: GS1 Mod-10 check digit validation
create or replace function public.gs1_mod10_valid(p_code text)
returns boolean
language plpgsql
immutable
as $$
declare
  len int;
  total int := 0;
  i int;
  d int;
  weight int;
  check_digit int;
begin
  if p_code is null or p_code !~ '^(?:\d{8}|\d{12}|\d{13}|\d{14})$' then
    return false;
  end if;
  len := length(p_code);
  for i in 1..(len - 1) loop
    d := substring(p_code from i for 1)::int;
    weight := case when ((len - 1 - i) % 2) = 0 then 3 else 1 end;
    total := total + d * weight;
  end loop;
  check_digit := (10 - (total % 10)) % 10;
  return check_digit = substring(p_code from len for 1)::int;
end;
$$;

-- Utility: Atwater energy delta % (accounts for 2 kcal/g dietary fiber)
create or replace function public.atwater_delta_pct(
  p_kcal numeric,
  p_protein numeric,
  p_carbs numeric,
  p_fat numeric,
  p_fiber numeric default 0
)
returns numeric
language plpgsql
immutable
as $$
declare
  net_carbs numeric;
  est numeric;
begin
  net_carbs := greatest(0, coalesce(p_carbs, 0) - coalesce(p_fiber, 0));
  est := 4.0 * coalesce(p_protein, 0)
       + 4.0 * net_carbs
       + 2.0 * coalesce(p_fiber, 0)
       + 9.0 * coalesce(p_fat, 0);
  if coalesce(p_kcal, 0) < 25 and est < 35 then
    return 0;
  end if;
  return round(abs(coalesce(p_kcal, 0) - est) / greatest(coalesce(p_kcal, 0), 1) * 100.0, 2);
end;
$$;

-- RPC L2 Barcode lookup (single roundtrip returning food + servings + provider)
create or replace function public.resolve_barcode_l2(p_gtin13 text)
returns jsonb
language sql
stable
security invoker
as $$
  select jsonb_build_object(
    'gtin13', fb.gtin13,
    'gs1_prefix', fb.gs1_prefix,
    'source_provider', fb.source_provider,
    'verified_count', fb.verified_count,
    'food_id', f.food_id,
    'canonical_name', f.canonical_name,
    'brand_name', f.brand_name,
    'food_type', f.food_type,
    'food_form', f.food_form,
    'base_unit', f.base_unit,
    'country_code', f.country_code,
    'trust_tier', f.trust_tier,
    'source_system', f.source_system,
    'per_100g', jsonb_build_object(
      'energy_kcal', f.energy_kcal,
      'protein_g', f.protein_g,
      'carbs_g', f.carbs_total_g,
      'fiber_g', f.fiber_g,
      'sugar_g', f.sugar_g,
      'fat_g', f.fat_total_g,
      'fat_saturated_g', f.fat_saturated_g,
      'sodium_mg', f.sodium_mg
    ),
    'servings', coalesce((
      select jsonb_agg(jsonb_build_object(
        'serving_id', fs.serving_id,
        'description', fs.serving_description,
        'unit', fs.measurement_unit,
        'metric_amount', fs.metric_serving_amount,
        'metric_unit', fs.metric_serving_unit,
        'is_default', fs.is_default
      ))
      from public.food_servings fs
      where fs.food_id = f.food_id
    ), '[]'::jsonb)
  )
  from public.food_barcodes fb
  join public.foods f on f.food_id = fb.food_id
  where fb.gtin13 = p_gtin13
  limit 1;
$$;

-- RPC L2 Hybrid food search (trigram + aliases + trust tier + region boost)
create or replace function public.search_foods_l2(
  p_query text,
  p_region text default 'PE',
  p_limit integer default 20
)
returns table (
  food_id uuid,
  canonical_name text,
  brand_name text,
  base_unit varchar(4),
  country_code char(2),
  trust_tier public.trust_tier_enum,
  source_system varchar(32),
  energy_kcal numeric(8,2),
  protein_g numeric(8,3),
  carbs_total_g numeric(8,3),
  fat_total_g numeric(8,3),
  rank_score double precision
)
language sql
stable
security invoker
as $$
  with q as (
    select lower(trim(coalesce(p_query, ''))) as term
  ),
  scored as (
    select
      f.food_id,
      f.canonical_name,
      f.brand_name,
      f.base_unit,
      f.country_code,
      f.trust_tier,
      f.source_system,
      f.energy_kcal,
      f.protein_g,
      f.carbs_total_g,
      f.fat_total_g,
      greatest(
        similarity(lower(f.canonical_name), q.term),
        coalesce((select max(similarity(lower(a.alias_text), q.term)) from public.food_aliases a where a.food_id = f.food_id), 0)
      )
      * case f.trust_tier
          when 'OFFICIAL_TABLE' then 1.35
          when 'CURATED_RECIPE' then 1.25
          when 'BRAND_VERIFIED' then 1.15
          when 'COMMUNITY_VERIFIED' then 1.00
          else 0.70
        end
      + case when f.country_code = upper(coalesce(p_region, 'PE')) then 0.15 else 0 end
      + least(f.popularity_score::double precision / 1000.0, 0.20) as rank_score
    from public.foods f, q
    where q.term <> ''
      and (
        lower(f.canonical_name) % q.term
        or lower(f.canonical_name) like '%' || q.term || '%'
        or exists (
          select 1 from public.food_aliases a
          where a.food_id = f.food_id
            and (lower(a.alias_text) % q.term or lower(a.alias_text) like '%' || q.term || '%')
        )
      )
  )
  select
    s.food_id, s.canonical_name, s.brand_name, s.base_unit, s.country_code,
    s.trust_tier, s.source_system, s.energy_kcal, s.protein_g, s.carbs_total_g,
    s.fat_total_g, s.rank_score
  from scored s
  order by s.rank_score desc
  limit least(greatest(coalesce(p_limit, 20), 1), 50);
$$;

-- RPC Scan-to-Add Flywheel: validates Mod-10 + Atwater, tracks distinct consensus votes,
-- and auto-promotes to public.foods + public.food_barcodes at 2+ agreeing submissions (±5%).
create or replace function public.submit_scan_to_add(
  p_gtin13 text,
  p_canonical_name text,
  p_brand_name text default null,
  p_serving_size text default null,
  p_base_unit text default 'g',
  p_energy_kcal numeric default 0,
  p_protein_g numeric default 0,
  p_carbs_g numeric default 0,
  p_fiber_g numeric default 0,
  p_fat_g numeric default 0,
  p_sodium_mg numeric default null,
  p_payload_json jsonb default '{}'::jsonb
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_clean_gtin text := regexp_replace(coalesce(p_gtin13, ''), '\D', '', 'g');
  v_delta numeric;
  v_ok boolean;
  v_existing public.submission_moderation_queue%rowtype;
  v_sub_id uuid;
  v_votes int;
  v_food_id uuid;
  v_unit varchar(4) := case when lower(coalesce(p_base_unit, 'g')) = 'ml' then 'ml' else 'g' end;
  v_prefix char(3);
  v_country char(2);
begin
  if v_uid is null then
    raise exception 'Authentication required';
  end if;
  if length(v_clean_gtin) = 12 then
    v_clean_gtin := '0' || v_clean_gtin;
  end if;
  if length(v_clean_gtin) <> 13 or not public.gs1_mod10_valid(v_clean_gtin) then
    raise exception 'Invalid GTIN-13 check digit';
  end if;
  if coalesce(trim(p_canonical_name), '') = '' then
    raise exception 'Product name required';
  end if;

  v_delta := public.atwater_delta_pct(p_energy_kcal, p_protein_g, p_carbs_g, p_fat_g, coalesce(p_fiber_g, 0));
  v_ok := v_delta <= 25.0 and p_energy_kcal >= 0 and p_energy_kcal <= 950;
  v_prefix := substring(v_clean_gtin from 1 for 3);
  v_country := case v_prefix
    when '775' then 'PE'
    when '780' then 'CL'
    when '786' then 'EC'
    when '777' then 'BO'
    when '784' then 'PY'
    when '778' then 'AR'
    when '779' then 'AR'
    else 'PE'
  end;

  -- Check if an agreeing PENDING submission already exists (±5% energy & protein)
  select * into v_existing
  from public.submission_moderation_queue
  where gtin13 = v_clean_gtin
    and status = 'PENDING'
    and abs(energy_kcal - p_energy_kcal) <= greatest(energy_kcal * 0.05, 5)
    and abs(protein_g - p_protein_g) <= greatest(protein_g * 0.05, 1)
  order by consensus_votes desc, created_at asc
  limit 1;

  if found and v_ok then
    insert into public.submission_votes (submission_id, voter_id)
    values (v_existing.submission_id, v_uid)
    on conflict do nothing;

    select count(*)::int into v_votes
    from public.submission_votes
    where submission_id = v_existing.submission_id;

    update public.submission_moderation_queue
    set consensus_votes = v_votes, updated_at = now()
    where submission_id = v_existing.submission_id;

    if v_votes >= 2 and v_existing.promoted_food_id is null then
      insert into public.foods (
        canonical_name, brand_name, food_type, base_unit,
        source_system, source_external_id, country_code, trust_tier,
        energy_kcal, protein_g, carbs_total_g, fiber_g, fat_total_g, sodium_mg
      ) values (
        v_existing.canonical_name, v_existing.brand_name, 'BRAND', v_existing.base_unit,
        'USER_OCR', v_clean_gtin, v_country, 'COMMUNITY_VERIFIED',
        v_existing.energy_kcal, v_existing.protein_g, v_existing.carbs_total_g,
        v_existing.fiber_g, v_existing.fat_total_g, v_existing.sodium_mg
      )
      on conflict (source_system, source_external_id) where source_external_id is not null
      do update set
        energy_kcal = excluded.energy_kcal,
        protein_g = excluded.protein_g,
        carbs_total_g = excluded.carbs_total_g,
        fat_total_g = excluded.fat_total_g,
        updated_at = now()
      returning food_id into v_food_id;

      insert into public.food_barcodes (
        gtin13, raw_symbology, gs1_prefix, food_id, source_provider, verified_count
      ) values (
        v_clean_gtin, 'EAN13', v_prefix, v_food_id, 'USER_OCR', v_votes
      )
      on conflict (gtin13) do update set
        verified_count = public.food_barcodes.verified_count + 1,
        last_verified_at = now();

      update public.submission_moderation_queue
      set status = 'APPROVED', promoted_food_id = v_food_id, updated_at = now()
      where submission_id = v_existing.submission_id;

      return jsonb_build_object(
        'submission_id', v_existing.submission_id,
        'status', 'APPROVED',
        'consensus_votes', v_votes,
        'atwater_ok', v_ok,
        'atwater_delta_pct', v_delta,
        'food_id', v_food_id
      );
    end if;

    return jsonb_build_object(
      'submission_id', v_existing.submission_id,
      'status', 'PENDING',
      'consensus_votes', v_votes,
      'atwater_ok', v_ok,
      'atwater_delta_pct', v_delta
    );
  end if;

  insert into public.submission_moderation_queue (
    submitted_by, gtin13, canonical_name, brand_name, serving_size, base_unit,
    energy_kcal, protein_g, carbs_total_g, fiber_g, fat_total_g, sodium_mg,
    payload_json, atwater_delta_pct, atwater_ok, consensus_votes, status
  ) values (
    v_uid, v_clean_gtin, trim(p_canonical_name), nullif(trim(coalesce(p_brand_name, '')), ''),
    nullif(trim(coalesce(p_serving_size, '')), ''), v_unit,
    p_energy_kcal, p_protein_g, p_carbs_g, coalesce(p_fiber_g, 0), p_fat_g, p_sodium_mg,
    coalesce(p_payload_json, '{}'::jsonb), v_delta, v_ok, 1,
    case when v_ok then 'PENDING' else 'REJECTED' end
  )
  returning submission_id into v_sub_id;

  insert into public.submission_votes (submission_id, voter_id)
  values (v_sub_id, v_uid)
  on conflict do nothing;

  return jsonb_build_object(
    'submission_id', v_sub_id,
    'status', case when v_ok then 'PENDING' else 'REJECTED' end,
    'consensus_votes', 1,
    'atwater_ok', v_ok,
    'atwater_delta_pct', v_delta
  );
end;
$$;

-- RLS policies: public read on master catalog, authenticated-own writes via queue/RPC
do $$
declare
  tbl text;
  catalog_tables text[] := array[
    'foods',
    'food_aliases',
    'food_servings',
    'food_barcodes',
    'recipe_components'
  ];
begin
  foreach tbl in array catalog_tables loop
    execute format('alter table public.%I enable row level security', tbl);
    execute format('revoke all on public.%I from anon, authenticated', tbl);
    execute format('grant select on public.%I to anon, authenticated', tbl);
    execute format('drop policy if exists "catalog_public_read" on public.%I', tbl);
    execute format('create policy "catalog_public_read" on public.%I for select to anon, authenticated using (true)', tbl);
  end loop;
end $$;

alter table public.submission_moderation_queue enable row level security;
revoke all on public.submission_moderation_queue from anon;
grant select, insert on public.submission_moderation_queue to authenticated;
drop policy if exists "queue_owner_read" on public.submission_moderation_queue;
create policy "queue_owner_read"
  on public.submission_moderation_queue for select to authenticated
  using ((select auth.uid()) = submitted_by);
drop policy if exists "queue_owner_insert" on public.submission_moderation_queue;
create policy "queue_owner_insert"
  on public.submission_moderation_queue for insert to authenticated
  with check ((select auth.uid()) = submitted_by);

alter table public.submission_votes enable row level security;
revoke all on public.submission_votes from anon;
grant select on public.submission_votes to authenticated;
drop policy if exists "votes_owner_read" on public.submission_votes;
create policy "votes_owner_read"
  on public.submission_votes for select to authenticated
  using ((select auth.uid()) = voter_id);

grant execute on function public.resolve_barcode_l2(text) to anon, authenticated;
grant execute on function public.search_foods_l2(text, text, integer) to anon, authenticated;
grant execute on function public.submit_scan_to_add(
  text, text, text, text, text, numeric, numeric, numeric, numeric, numeric, numeric, jsonb
) to authenticated;
