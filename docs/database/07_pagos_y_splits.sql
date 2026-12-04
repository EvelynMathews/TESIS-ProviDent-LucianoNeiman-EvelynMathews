-- 07_pagos_y_splits.sql
-- Pagos, reparto a vendedores y calificaciones
-- Estado real de la base (generado con pg_dump). El motivo de cada cambio está en patches/.

CREATE TABLE IF NOT EXISTS public.payment_accounts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    provider text NOT NULL,
    config_json jsonb NOT NULL,
    is_primary boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT payment_accounts_provider_check CHECK ((provider = ANY (ARRAY['MERCADOPAGO'::text, 'MOBBEX'::text])))
);

CREATE TABLE IF NOT EXISTS public.payments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    order_id uuid NOT NULL,
    provider text NOT NULL,
    provider_pref_id text,
    provider_pay_id text,
    status public.payment_status NOT NULL,
    amount numeric(12,2) NOT NULL,
    payer_user_id uuid NOT NULL,
    received_at timestamp with time zone,
    updated_at timestamp with time zone DEFAULT now(),
    raw_payload jsonb,
    CONSTRAINT payments_provider_check CHECK ((provider = ANY (ARRAY['MERCADOPAGO'::text, 'MOBBEX'::text])))
);

CREATE TABLE IF NOT EXISTS public.payment_splits (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    payment_id uuid NOT NULL,
    order_item_id uuid NOT NULL,
    seller_account_id uuid NOT NULL,
    gross_amount numeric(12,2) NOT NULL,
    app_fee_amount numeric(12,2) DEFAULT 0,
    net_amount numeric(12,2) NOT NULL,
    escrow_status public.escrow_status DEFAULT 'HELD'::public.escrow_status NOT NULL,
    provider_split_id text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    shipping_amount numeric(12,2) DEFAULT 0 NOT NULL
);

CREATE TABLE IF NOT EXISTS public.payouts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    split_id uuid NOT NULL,
    status public.payout_status NOT NULL,
    amount numeric(12,2) NOT NULL,
    paid_at timestamp with time zone,
    raw_payload jsonb,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.refunds (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    payment_id uuid,
    split_id uuid,
    amount numeric(12,2) NOT NULL,
    status public.refund_status NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    raw_payload jsonb
);

CREATE TABLE IF NOT EXISTS public.app_fee_receipts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    split_id uuid NOT NULL,
    status public.payout_status NOT NULL,
    amount numeric(12,2) NOT NULL,
    received_at timestamp with time zone,
    raw_payload jsonb,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.seller_ratings (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    order_item_id uuid,
    seller_user_id uuid NOT NULL,
    buyer_user_id uuid,
    stars smallint NOT NULL,
    is_demo boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT seller_ratings_check CHECK ((is_demo OR ((order_item_id IS NOT NULL) AND (buyer_user_id IS NOT NULL)))),
    CONSTRAINT seller_ratings_stars_check CHECK (((stars >= 1) AND (stars <= 5)))
);

DO $do$ BEGIN
ALTER TABLE ONLY public.app_fee_receipts
    ADD CONSTRAINT app_fee_receipts_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.payment_accounts
    ADD CONSTRAINT payment_accounts_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.payment_splits
    ADD CONSTRAINT payment_splits_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.payouts
    ADD CONSTRAINT payouts_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.refunds
    ADD CONSTRAINT refunds_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.seller_ratings
    ADD CONSTRAINT seller_ratings_order_item_id_key UNIQUE (order_item_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.seller_ratings
    ADD CONSTRAINT seller_ratings_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

CREATE INDEX IF NOT EXISTS payment_accounts_user_id_idx ON public.payment_accounts USING btree (user_id);

CREATE INDEX IF NOT EXISTS payment_splits_order_item_id_idx ON public.payment_splits USING btree (order_item_id);

CREATE INDEX IF NOT EXISTS payment_splits_payment_id_idx ON public.payment_splits USING btree (payment_id);

CREATE INDEX IF NOT EXISTS payments_order_id_idx ON public.payments USING btree (order_id);

CREATE INDEX IF NOT EXISTS seller_ratings_seller_idx ON public.seller_ratings USING btree (seller_user_id);

DO $do$ BEGIN
ALTER TABLE ONLY public.app_fee_receipts
    ADD CONSTRAINT app_fee_receipts_split_id_fkey FOREIGN KEY (split_id) REFERENCES public.payment_splits(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.payment_accounts
    ADD CONSTRAINT payment_accounts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_sellers(user_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.payment_splits
    ADD CONSTRAINT payment_splits_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES public.order_items(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.payment_splits
    ADD CONSTRAINT payment_splits_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES public.payments(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.payment_splits
    ADD CONSTRAINT payment_splits_seller_account_id_fkey FOREIGN KEY (seller_account_id) REFERENCES public.payment_accounts(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_payer_user_id_fkey FOREIGN KEY (payer_user_id) REFERENCES public.user_buyers(user_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.payouts
    ADD CONSTRAINT payouts_split_id_fkey FOREIGN KEY (split_id) REFERENCES public.payment_splits(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.refunds
    ADD CONSTRAINT refunds_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES public.payments(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.refunds
    ADD CONSTRAINT refunds_split_id_fkey FOREIGN KEY (split_id) REFERENCES public.payment_splits(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.seller_ratings
    ADD CONSTRAINT seller_ratings_buyer_user_id_fkey FOREIGN KEY (buyer_user_id) REFERENCES public.users(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.seller_ratings
    ADD CONSTRAINT seller_ratings_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES public.order_items(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.seller_ratings
    ADD CONSTRAINT seller_ratings_seller_user_id_fkey FOREIGN KEY (seller_user_id) REFERENCES public.users(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

ALTER TABLE public.app_fee_receipts ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.payment_accounts ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.payment_splits ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.payouts ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.refunds ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.seller_ratings ENABLE ROW LEVEL SECURITY;
