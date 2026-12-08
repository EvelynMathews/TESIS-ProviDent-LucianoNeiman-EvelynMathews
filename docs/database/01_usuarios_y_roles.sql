-- 01_usuarios_y_roles.sql
-- Usuarios, perfiles y roles
-- Estado real de la base (generado con pg_dump). El motivo de cada cambio está en patches/.

CREATE SCHEMA IF NOT EXISTS private;

-- Tipos
DO $do$ BEGIN
CREATE DOMAIN public.cp_text AS text
	CONSTRAINT cp_text_check CHECK ((VALUE ~ '^[0-9A-Za-z]{4,8}$'::text));
EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

DO $do$ BEGIN
CREATE TYPE public.escrow_status AS ENUM (
    'HELD',
    'RELEASED',
    'REFUNDED',
    'PARTIAL_REFUNDED'
);
EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

DO $do$ BEGIN
CREATE TYPE public.order_status AS ENUM (
    'CREATED',
    'PAID',
    'FULFILLING',
    'SHIPPED',
    'DELIVERED',
    'COMPLETED',
    'CANCELED'
);
EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

DO $do$ BEGIN
CREATE TYPE public.payment_status AS ENUM (
    'PENDING',
    'APPROVED',
    'REJECTED',
    'REFUNDED',
    'CHARGED_BACK'
);
EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

DO $do$ BEGIN
CREATE TYPE public.payout_status AS ENUM (
    'PENDING',
    'PAID',
    'FAILED'
);
EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

DO $do$ BEGIN
CREATE TYPE public.product_type AS ENUM (
    'PROSTHESIS',
    'SUPPLY',
    'PLASTER_SERVICE',
    'RENTAL'
);
EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

DO $do$ BEGIN
CREATE TYPE public.refund_status AS ENUM (
    'REQUESTED',
    'APPROVED',
    'REJECTED',
    'PROCESSED'
);
EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

DO $do$ BEGIN
CREATE TYPE public.rental_period AS ENUM (
    'DAY',
    'WEEK',
    'MONTH'
);
EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

DO $do$ BEGIN
CREATE TYPE public.role_code AS ENUM (
    'ADMIN',
    'BUYER',
    'SELLER'
);
EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

DO $do$ BEGIN
CREATE TYPE public.shipment_status AS ENUM (
    'READY',
    'IN_TRANSIT',
    'DELIVERED',
    'FAILED',
    'CANCELED'
);
EXCEPTION WHEN duplicate_object THEN NULL; END $do$;

CREATE TABLE IF NOT EXISTS public.users (
    id uuid NOT NULL,
    first_name text NOT NULL,
    last_name text NOT NULL,
    email text,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    phone text,
    CONSTRAINT users_names_not_empty CHECK (((length(TRIM(BOTH FROM first_name)) > 0) AND (length(TRIM(BOTH FROM last_name)) > 0))),
    CONSTRAINT users_phone_e164_check CHECK (((phone IS NULL) OR (phone ~ '^\+[1-9]\d{6,14}$'::text)))
);

CREATE TABLE IF NOT EXISTS public.user_profiles (
    user_id uuid NOT NULL,
    avatar text,
    bio text,
    location text,
    is_public boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.user_roles (
    user_id uuid NOT NULL,
    role public.role_code NOT NULL
);

CREATE TABLE IF NOT EXISTS public.user_buyers (
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.user_sellers (
    user_id uuid NOT NULL,
    display_name text,
    rating_avg numeric(3,2),
    created_at timestamp with time zone DEFAULT now(),
    enabled boolean DEFAULT false,
    plan text DEFAULT 'BASIC'::text NOT NULL,
    CONSTRAINT user_sellers_plan_check CHECK ((plan = ANY (ARRAY['BASIC'::text, 'PRO'::text, 'PREMIUM'::text])))
);

CREATE TABLE IF NOT EXISTS public.user_admins (
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

DO $do$ BEGIN
ALTER TABLE ONLY public.user_admins
    ADD CONSTRAINT user_admins_pkey PRIMARY KEY (user_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.user_buyers
    ADD CONSTRAINT user_buyers_pkey PRIMARY KEY (user_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_pkey PRIMARY KEY (user_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_pkey PRIMARY KEY (user_id, role);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.user_sellers
    ADD CONSTRAINT user_sellers_pkey PRIMARY KEY (user_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.user_admins
    ADD CONSTRAINT user_admins_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.user_buyers
    ADD CONSTRAINT user_buyers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.user_sellers
    ADD CONSTRAINT user_sellers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

ALTER TABLE public.user_admins ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.user_buyers ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.user_profiles ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.user_sellers ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
