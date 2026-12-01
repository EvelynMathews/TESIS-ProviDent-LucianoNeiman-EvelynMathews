-- 04_envios_metodos.sql
-- Métodos, zonas y tarifas de envío
-- Estado real de la base (generado con pg_dump). El motivo de cada cambio está en patches/.

CREATE TABLE IF NOT EXISTS public.shipping_methods (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    seller_user_id uuid NOT NULL,
    name text NOT NULL,
    active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    volume_min_cm3 numeric(12,2),
    volume_max_cm3 numeric(12,2)
);

CREATE TABLE IF NOT EXISTS public.shipping_zones (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    method_id uuid NOT NULL,
    province_id uuid NOT NULL,
    zone_name text NOT NULL,
    postal_code_min text NOT NULL,
    postal_code_max text NOT NULL
);

CREATE TABLE IF NOT EXISTS public.shipping_rates (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    method_id uuid NOT NULL,
    zone_id uuid,
    price numeric(12,2) NOT NULL,
    weight_min numeric(12,3),
    weight_max numeric(12,3),
    eta_days integer,
    active boolean DEFAULT true,
    volume_min_cm3 numeric(12,2),
    volume_max_cm3 numeric(12,2)
);

CREATE TABLE IF NOT EXISTS public.product_shipping_methods (
    product_id uuid NOT NULL,
    method_id uuid NOT NULL
);

DO $do$ BEGIN
ALTER TABLE ONLY public.product_shipping_methods
    ADD CONSTRAINT product_shipping_profiles_pkey PRIMARY KEY (product_id, method_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.shipping_methods
    ADD CONSTRAINT shipping_profiles_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.shipping_rates
    ADD CONSTRAINT shipping_rates_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.shipping_zones
    ADD CONSTRAINT shipping_zones_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

CREATE INDEX IF NOT EXISTS shipping_profiles_seller_user_id_idx ON public.shipping_methods USING btree (seller_user_id);

CREATE INDEX IF NOT EXISTS shipping_rates_profile_id_idx ON public.shipping_rates USING btree (method_id);

CREATE INDEX IF NOT EXISTS shipping_rates_zone_id_idx ON public.shipping_rates USING btree (zone_id);

CREATE INDEX IF NOT EXISTS shipping_zones_profile_id_idx ON public.shipping_zones USING btree (method_id);

CREATE INDEX IF NOT EXISTS shipping_zones_province_id_idx ON public.shipping_zones USING btree (province_id);

DO $do$ BEGIN
ALTER TABLE ONLY public.product_shipping_methods
    ADD CONSTRAINT product_shipping_profiles_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.product_shipping_methods
    ADD CONSTRAINT product_shipping_profiles_profile_id_fkey FOREIGN KEY (method_id) REFERENCES public.shipping_methods(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.shipping_methods
    ADD CONSTRAINT shipping_profiles_seller_user_id_fkey FOREIGN KEY (seller_user_id) REFERENCES public.user_sellers(user_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.shipping_rates
    ADD CONSTRAINT shipping_rates_profile_id_fkey FOREIGN KEY (method_id) REFERENCES public.shipping_methods(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.shipping_rates
    ADD CONSTRAINT shipping_rates_zone_id_fkey FOREIGN KEY (zone_id) REFERENCES public.shipping_zones(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.shipping_zones
    ADD CONSTRAINT shipping_zones_profile_id_fkey FOREIGN KEY (method_id) REFERENCES public.shipping_methods(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.shipping_zones
    ADD CONSTRAINT shipping_zones_province_id_fkey FOREIGN KEY (province_id) REFERENCES public.provinces(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

ALTER TABLE public.product_shipping_methods ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.shipping_methods ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.shipping_rates ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.shipping_zones ENABLE ROW LEVEL SECURITY;
