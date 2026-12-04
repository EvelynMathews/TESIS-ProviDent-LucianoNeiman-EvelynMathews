-- 05_carrito_y_ordenes.sql
-- Carrito y pedidos
-- Estado real de la base (generado con pg_dump). El motivo de cada cambio está en patches/.

CREATE TABLE IF NOT EXISTS public.carts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    buyer_user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.cart_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    cart_id uuid NOT NULL,
    product_id uuid NOT NULL,
    quantity integer DEFAULT 1 NOT NULL,
    unit_price_snapshot numeric(12,2) NOT NULL,
    options_json jsonb
);

CREATE TABLE IF NOT EXISTS public.rental_cart_items (
    cart_item_id uuid NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    total_days integer NOT NULL,
    calculated_price numeric(12,2) NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT positive_days CHECK ((total_days > 0)),
    CONSTRAINT positive_price CHECK ((calculated_price >= (0)::numeric)),
    CONSTRAINT valid_date_range CHECK ((end_date >= start_date))
);

CREATE TABLE IF NOT EXISTS public.plaster_service_cart_items (
    cart_item_id uuid NOT NULL,
    custom_description text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT description_not_empty CHECK ((length(TRIM(BOTH FROM custom_description)) > 0))
);

CREATE TABLE IF NOT EXISTS public.orders (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    buyer_user_id uuid NOT NULL,
    status public.order_status DEFAULT 'CREATED'::public.order_status NOT NULL,
    total_amount numeric(12,2) NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    shipping_address_id uuid NOT NULL,
    billing_address_id uuid NOT NULL,
    buyer_phone_snapshot text,
    shipping_total numeric(12,2) DEFAULT 0 NOT NULL
);

CREATE TABLE IF NOT EXISTS public.order_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    order_id uuid NOT NULL,
    product_id uuid NOT NULL,
    quantity integer DEFAULT 1 NOT NULL,
    unit_price numeric(12,2) NOT NULL,
    subtotal numeric(12,2) NOT NULL,
    snapshot_json jsonb,
    fulfillment_status text DEFAULT 'PENDING'::text NOT NULL,
    shipped_at timestamp with time zone,
    delivered_at timestamp with time zone,
    seller_phone_snapshot text,
    CONSTRAINT order_items_fulfillment_status_check CHECK ((fulfillment_status = ANY (ARRAY['PENDING'::text, 'SHIPPED'::text, 'DELIVERED'::text])))
);

CREATE TABLE IF NOT EXISTS public.rental_order_items (
    order_item_id uuid NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    total_days integer NOT NULL,
    calculated_price numeric(12,2) NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT positive_days CHECK ((total_days > 0)),
    CONSTRAINT positive_price CHECK ((calculated_price >= (0)::numeric)),
    CONSTRAINT valid_date_range CHECK ((end_date >= start_date))
);

CREATE TABLE IF NOT EXISTS public.plaster_service_order_items (
    order_item_id uuid NOT NULL,
    custom_description text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT description_not_empty CHECK ((length(TRIM(BOTH FROM custom_description)) > 0))
);

CREATE TABLE IF NOT EXISTS public.order_shipping (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    order_id uuid NOT NULL,
    seller_user_id uuid NOT NULL,
    method_id uuid,
    method_name text NOT NULL,
    price numeric(12,2) DEFAULT 0 NOT NULL,
    eta_days integer,
    product_ids uuid[] NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT order_shipping_price_check CHECK ((price >= (0)::numeric))
);

DO $do$ BEGIN
ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT cart_items_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.carts
    ADD CONSTRAINT carts_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT order_items_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.order_shipping
    ADD CONSTRAINT order_shipping_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.plaster_service_cart_items
    ADD CONSTRAINT plaster_service_cart_items_pkey PRIMARY KEY (cart_item_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.plaster_service_order_items
    ADD CONSTRAINT plaster_service_order_items_pkey PRIMARY KEY (order_item_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.rental_cart_items
    ADD CONSTRAINT rental_cart_items_pkey PRIMARY KEY (cart_item_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.rental_order_items
    ADD CONSTRAINT rental_order_items_pkey PRIMARY KEY (order_item_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

CREATE INDEX IF NOT EXISTS cart_items_cart_id_idx ON public.cart_items USING btree (cart_id);

CREATE UNIQUE INDEX IF NOT EXISTS carts_buyer_user_id_key ON public.carts USING btree (buyer_user_id);

CREATE INDEX IF NOT EXISTS idx_rental_cart_items_dates ON public.rental_cart_items USING btree (start_date, end_date);

CREATE INDEX IF NOT EXISTS idx_rental_order_items_dates ON public.rental_order_items USING btree (start_date, end_date);

CREATE INDEX IF NOT EXISTS order_items_order_id_idx ON public.order_items USING btree (order_id);

CREATE INDEX IF NOT EXISTS order_shipping_order_idx ON public.order_shipping USING btree (order_id);

DO $do$ BEGIN
ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT cart_items_cart_id_fkey FOREIGN KEY (cart_id) REFERENCES public.carts(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT cart_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.carts
    ADD CONSTRAINT carts_buyer_user_id_fkey FOREIGN KEY (buyer_user_id) REFERENCES public.user_buyers(user_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT order_items_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT order_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.order_shipping
    ADD CONSTRAINT order_shipping_method_id_fkey FOREIGN KEY (method_id) REFERENCES public.shipping_methods(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.order_shipping
    ADD CONSTRAINT order_shipping_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.order_shipping
    ADD CONSTRAINT order_shipping_seller_user_id_fkey FOREIGN KEY (seller_user_id) REFERENCES public.users(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_billing_address_id_fkey FOREIGN KEY (billing_address_id) REFERENCES public.addresses(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_buyer_user_id_fkey FOREIGN KEY (buyer_user_id) REFERENCES public.user_buyers(user_id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_shipping_address_id_fkey FOREIGN KEY (shipping_address_id) REFERENCES public.addresses(id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.plaster_service_cart_items
    ADD CONSTRAINT plaster_service_cart_items_cart_item_id_fkey FOREIGN KEY (cart_item_id) REFERENCES public.cart_items(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.plaster_service_order_items
    ADD CONSTRAINT plaster_service_order_items_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES public.order_items(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.rental_cart_items
    ADD CONSTRAINT rental_cart_items_cart_item_id_fkey FOREIGN KEY (cart_item_id) REFERENCES public.cart_items(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.rental_order_items
    ADD CONSTRAINT rental_order_items_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES public.order_items(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

ALTER TABLE public.cart_items ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.carts ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.order_items ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.order_shipping ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.orders ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.plaster_service_cart_items ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.plaster_service_order_items ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.rental_cart_items ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.rental_order_items ENABLE ROW LEVEL SECURITY;
