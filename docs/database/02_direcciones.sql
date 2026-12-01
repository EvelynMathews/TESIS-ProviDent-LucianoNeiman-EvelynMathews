-- 02_direcciones.sql
-- Provincias y domicilios
-- Estado real de la base (generado con pg_dump). El motivo de cada cambio está en patches/.

CREATE TABLE IF NOT EXISTS public.provinces (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    code text,
    enabled boolean DEFAULT false
);

CREATE TABLE IF NOT EXISTS public.addresses (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    street text,
    city text NOT NULL,
    postal_code text,
    is_primary boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    province_id uuid NOT NULL,
    recipient_name text,
    tax_id text
);

DO $do$ BEGIN
ALTER TABLE ONLY public.addresses
    ADD CONSTRAINT addresses_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.provinces
    ADD CONSTRAINT provinces_code_key UNIQUE (code);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.provinces
    ADD CONSTRAINT provinces_name_key UNIQUE (name);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.provinces
    ADD CONSTRAINT provinces_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

CREATE INDEX IF NOT EXISTS idx_addresses_is_primary ON public.addresses USING btree (is_primary) WHERE (is_primary = true);

CREATE INDEX IF NOT EXISTS idx_addresses_user_id ON public.addresses USING btree (user_id);

DO $do$ BEGIN
ALTER TABLE ONLY public.addresses
    ADD CONSTRAINT addresses_province_id_fkey FOREIGN KEY (province_id) REFERENCES public.provinces(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.addresses
    ADD CONSTRAINT addresses_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_buyers(user_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

ALTER TABLE public.addresses ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.provinces ENABLE ROW LEVEL SECURITY;
