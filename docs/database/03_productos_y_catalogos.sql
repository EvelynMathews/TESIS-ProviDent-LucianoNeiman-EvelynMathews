-- 03_productos_y_catalogos.sql
-- Productos por tipo, imágenes y catálogos
-- Estado real de la base (generado con pg_dump). El motivo de cada cambio está en patches/.

CREATE TABLE IF NOT EXISTS public.materials (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL
);

CREATE TABLE IF NOT EXISTS public.work_types (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL
);

CREATE TABLE IF NOT EXISTS public.tooth_groups (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL
);

CREATE TABLE IF NOT EXISTS public.teeth (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    fdi_code integer NOT NULL,
    tooth_group_id uuid NOT NULL
);

CREATE TABLE IF NOT EXISTS public.work_type_tooth_group_combinations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    work_type_id uuid NOT NULL,
    tooth_group_id uuid NOT NULL
);

CREATE TABLE IF NOT EXISTS public.products (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    owner_user_id uuid NOT NULL,
    name text NOT NULL,
    description text,
    product_type public.product_type NOT NULL,
    is_active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    weight_kg numeric(12,3),
    length_cm numeric(12,2),
    width_cm numeric(12,2),
    height_cm numeric(12,2),
    deleted_at timestamp with time zone
);

CREATE TABLE IF NOT EXISTS public.product_images (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    product_id uuid NOT NULL,
    path text NOT NULL,
    alt_text text,
    "position" integer DEFAULT 1 NOT NULL,
    is_primary boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.supply_products (
    product_id uuid NOT NULL,
    sku text,
    unit_price numeric(12,2) NOT NULL,
    unit_label text NOT NULL,
    stock_qty numeric(12,3)
);

CREATE TABLE IF NOT EXISTS public.simple_material_products (
    product_id uuid NOT NULL,
    sku text,
    unit_price numeric(12,2) NOT NULL,
    unit_label text NOT NULL,
    stock_qty numeric(12,3)
);

CREATE TABLE IF NOT EXISTS public.prosthesis_products (
    product_id uuid NOT NULL,
    material_id uuid,
    manufacturing_days integer
);

CREATE TABLE IF NOT EXISTS public.product_prices (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    product_id uuid NOT NULL,
    work_type_id uuid NOT NULL,
    tooth_group_id uuid NOT NULL,
    unit_price numeric(12,2) NOT NULL
);

CREATE TABLE IF NOT EXISTS public.plaster_service_products (
    product_id uuid NOT NULL,
    base_price numeric(12,2) NOT NULL,
    notes text,
    manufacturing_days integer
);

CREATE TABLE IF NOT EXISTS public.rental_products (
    product_id uuid NOT NULL,
    stock_qty integer,
    policy_document_url text,
    refundable_deposit_amount numeric(12,2)
);

CREATE TABLE IF NOT EXISTS public.rental_pricing (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    product_id uuid NOT NULL,
    period interval NOT NULL,
    price numeric(12,2) NOT NULL
);

DO $do$ BEGIN
ALTER TABLE ONLY public.materials
    ADD CONSTRAINT materials_name_key UNIQUE (name);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.materials
    ADD CONSTRAINT materials_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.plaster_service_products
    ADD CONSTRAINT plaster_service_products_pkey PRIMARY KEY (product_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.product_images
    ADD CONSTRAINT product_images_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.product_images
    ADD CONSTRAINT product_images_product_id_position_key UNIQUE (product_id, "position");
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.product_prices
    ADD CONSTRAINT product_prices_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.product_prices
    ADD CONSTRAINT product_prices_product_id_work_type_id_tooth_group_id_key UNIQUE (product_id, work_type_id, tooth_group_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.prosthesis_products
    ADD CONSTRAINT prosthesis_products_pkey PRIMARY KEY (product_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.rental_pricing
    ADD CONSTRAINT rental_pricing_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.rental_pricing
    ADD CONSTRAINT rental_pricing_product_id_period_key UNIQUE (product_id, period);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.rental_products
    ADD CONSTRAINT rental_products_pkey PRIMARY KEY (product_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.simple_material_products
    ADD CONSTRAINT simple_material_products_pkey PRIMARY KEY (product_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.simple_material_products
    ADD CONSTRAINT simple_material_products_sku_key UNIQUE (sku);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.supply_products
    ADD CONSTRAINT supply_products_pkey PRIMARY KEY (product_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.supply_products
    ADD CONSTRAINT supply_products_sku_key UNIQUE (sku);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.teeth
    ADD CONSTRAINT teeth_fdi_code_key UNIQUE (fdi_code);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.teeth
    ADD CONSTRAINT teeth_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.tooth_groups
    ADD CONSTRAINT tooth_groups_name_key UNIQUE (name);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.tooth_groups
    ADD CONSTRAINT tooth_groups_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.work_type_tooth_group_combinations
    ADD CONSTRAINT work_type_tooth_group_combinati_work_type_id_tooth_group_id_key UNIQUE (work_type_id, tooth_group_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.work_type_tooth_group_combinations
    ADD CONSTRAINT work_type_tooth_group_combinations_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.work_types
    ADD CONSTRAINT work_types_name_key UNIQUE (name);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.work_types
    ADD CONSTRAINT work_types_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

CREATE INDEX IF NOT EXISTS product_prices_product_id_idx ON public.product_prices USING btree (product_id);

CREATE INDEX IF NOT EXISTS products_is_active_idx ON public.products USING btree (is_active);

CREATE INDEX IF NOT EXISTS products_owner_user_id_idx ON public.products USING btree (owner_user_id);

CREATE INDEX IF NOT EXISTS products_product_type_idx ON public.products USING btree (product_type);

DO $do$ BEGIN
ALTER TABLE ONLY public.plaster_service_products
    ADD CONSTRAINT plaster_service_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.product_images
    ADD CONSTRAINT product_images_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.product_prices
    ADD CONSTRAINT product_prices_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.prosthesis_products(product_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.product_prices
    ADD CONSTRAINT product_prices_tooth_group_id_fkey FOREIGN KEY (tooth_group_id) REFERENCES public.tooth_groups(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.product_prices
    ADD CONSTRAINT product_prices_work_type_id_fkey FOREIGN KEY (work_type_id) REFERENCES public.work_types(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_owner_user_id_fkey FOREIGN KEY (owner_user_id) REFERENCES public.user_sellers(user_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.prosthesis_products
    ADD CONSTRAINT prosthesis_products_material_id_fkey FOREIGN KEY (material_id) REFERENCES public.materials(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.prosthesis_products
    ADD CONSTRAINT prosthesis_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.rental_pricing
    ADD CONSTRAINT rental_pricing_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.rental_products(product_id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.rental_products
    ADD CONSTRAINT rental_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.simple_material_products
    ADD CONSTRAINT simple_material_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.supply_products
    ADD CONSTRAINT supply_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.teeth
    ADD CONSTRAINT teeth_tooth_group_id_fkey FOREIGN KEY (tooth_group_id) REFERENCES public.tooth_groups(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.work_type_tooth_group_combinations
    ADD CONSTRAINT work_type_tooth_group_combinations_tooth_group_id_fkey FOREIGN KEY (tooth_group_id) REFERENCES public.tooth_groups(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.work_type_tooth_group_combinations
    ADD CONSTRAINT work_type_tooth_group_combinations_work_type_id_fkey FOREIGN KEY (work_type_id) REFERENCES public.work_types(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

ALTER TABLE public.materials ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.plaster_service_products ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.product_images ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.product_prices ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.prosthesis_products ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.rental_pricing ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.rental_products ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.simple_material_products ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.supply_products ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.teeth ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.tooth_groups ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.work_type_tooth_group_combinations ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.work_types ENABLE ROW LEVEL SECURITY;
