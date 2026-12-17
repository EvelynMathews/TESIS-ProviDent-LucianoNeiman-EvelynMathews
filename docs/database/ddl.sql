-- Tablas tal como están en la base (pg_dump). Para crearla usar 01 a 13 en orden.

CREATE DOMAIN public.cp_text AS text
	CONSTRAINT cp_text_check CHECK ((VALUE ~ '^[0-9A-Za-z]{4,8}$'::text));

CREATE TYPE public.escrow_status AS ENUM (
    'HELD',
    'RELEASED',
    'REFUNDED',
    'PARTIAL_REFUNDED'
);

CREATE TYPE public.order_status AS ENUM (
    'CREATED',
    'PAID',
    'FULFILLING',
    'SHIPPED',
    'DELIVERED',
    'COMPLETED',
    'CANCELED'
);

CREATE TYPE public.payment_status AS ENUM (
    'PENDING',
    'APPROVED',
    'REJECTED',
    'REFUNDED',
    'CHARGED_BACK'
);

CREATE TYPE public.payout_status AS ENUM (
    'PENDING',
    'PAID',
    'FAILED'
);

CREATE TYPE public.product_type AS ENUM (
    'PROSTHESIS',
    'SUPPLY',
    'PLASTER_SERVICE',
    'RENTAL'
);

CREATE TYPE public.refund_status AS ENUM (
    'REQUESTED',
    'APPROVED',
    'REJECTED',
    'PROCESSED'
);

CREATE TYPE public.rental_period AS ENUM (
    'DAY',
    'WEEK',
    'MONTH'
);

CREATE TYPE public.role_code AS ENUM (
    'ADMIN',
    'BUYER',
    'SELLER'
);

CREATE TYPE public.shipment_status AS ENUM (
    'READY',
    'IN_TRANSIT',
    'DELIVERED',
    'FAILED',
    'CANCELED'
);

CREATE TABLE public.addresses (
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

CREATE TABLE public.app_fee_receipts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    split_id uuid NOT NULL,
    status public.payout_status NOT NULL,
    amount numeric(12,2) NOT NULL,
    received_at timestamp with time zone,
    raw_payload jsonb,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.cart_items (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    cart_id uuid NOT NULL,
    product_id uuid NOT NULL,
    quantity integer DEFAULT 1 NOT NULL,
    unit_price_snapshot numeric(12,2) NOT NULL,
    options_json jsonb
);

CREATE TABLE public.carts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    buyer_user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.classifieds (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    title text NOT NULL,
    company text NOT NULL,
    location text,
    job_type text,
    summary text,
    description text,
    requirements text,
    contact_email text,
    is_active boolean DEFAULT true,
    published_at timestamp with time zone DEFAULT now(),
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.materials (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL
);

CREATE TABLE public.news (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    admin_user_id uuid,
    title text NOT NULL,
    slug text,
    preview text,
    content text,
    cover_image_url text,
    is_published boolean DEFAULT false,
    published_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.news_images (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    news_id uuid NOT NULL,
    path text NOT NULL,
    alt_text text,
    "position" integer DEFAULT 1 NOT NULL,
    is_primary boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.newsletter_campaigns (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    subject text NOT NULL,
    body text NOT NULL,
    news_id uuid,
    sent_by uuid,
    recipients_count integer DEFAULT 0 NOT NULL,
    sent_count integer DEFAULT 0 NOT NULL,
    failed_count integer DEFAULT 0 NOT NULL,
    sent_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.newsletter_subscribers (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    email text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    unsubscribe_token uuid DEFAULT gen_random_uuid() NOT NULL,
    CONSTRAINT newsletter_subscribers_email_check CHECK (((email = lower(btrim(email))) AND (length(email) <= 254) AND (email ~ '^[^@[:space:]]+@[^@[:space:]]+\.[^@[:space:]]+$'::text)))
);

CREATE TABLE public.order_items (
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

CREATE TABLE public.order_shipping (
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

CREATE TABLE public.orders (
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

CREATE TABLE public.payment_accounts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    user_id uuid NOT NULL,
    provider text NOT NULL,
    config_json jsonb NOT NULL,
    is_primary boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now(),
    CONSTRAINT payment_accounts_provider_check CHECK ((provider = ANY (ARRAY['MERCADOPAGO'::text, 'MOBBEX'::text])))
);

CREATE TABLE public.payment_splits (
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

CREATE TABLE public.payments (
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

CREATE TABLE public.payouts (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    split_id uuid NOT NULL,
    status public.payout_status NOT NULL,
    amount numeric(12,2) NOT NULL,
    paid_at timestamp with time zone,
    raw_payload jsonb,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.plaster_service_cart_items (
    cart_item_id uuid NOT NULL,
    custom_description text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT description_not_empty CHECK ((length(TRIM(BOTH FROM custom_description)) > 0))
);

CREATE TABLE public.plaster_service_order_items (
    order_item_id uuid NOT NULL,
    custom_description text NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    CONSTRAINT description_not_empty CHECK ((length(TRIM(BOTH FROM custom_description)) > 0))
);

CREATE TABLE public.plaster_service_products (
    product_id uuid NOT NULL,
    base_price numeric(12,2) NOT NULL,
    notes text,
    manufacturing_days integer
);

CREATE TABLE public.product_images (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    product_id uuid NOT NULL,
    path text NOT NULL,
    alt_text text,
    "position" integer DEFAULT 1 NOT NULL,
    is_primary boolean DEFAULT false,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.product_prices (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    product_id uuid NOT NULL,
    work_type_id uuid NOT NULL,
    tooth_group_id uuid NOT NULL,
    unit_price numeric(12,2) NOT NULL
);

CREATE TABLE public.product_shipping_methods (
    product_id uuid NOT NULL,
    method_id uuid NOT NULL
);

CREATE TABLE public.products (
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

CREATE TABLE public.prosthesis_products (
    product_id uuid NOT NULL,
    material_id uuid,
    manufacturing_days integer
);

CREATE TABLE public.provinces (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    code text,
    enabled boolean DEFAULT false
);

CREATE TABLE public.refunds (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    payment_id uuid,
    split_id uuid,
    amount numeric(12,2) NOT NULL,
    status public.refund_status NOT NULL,
    created_at timestamp with time zone DEFAULT now(),
    raw_payload jsonb
);

CREATE TABLE public.rental_cart_items (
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

CREATE TABLE public.rental_order_items (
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

CREATE TABLE public.rental_pricing (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    product_id uuid NOT NULL,
    period interval NOT NULL,
    price numeric(12,2) NOT NULL
);

CREATE TABLE public.rental_products (
    product_id uuid NOT NULL,
    stock_qty integer,
    policy_document_url text,
    refundable_deposit_amount numeric(12,2)
);

CREATE TABLE public.seller_ratings (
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

CREATE TABLE public.shipments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    order_item_id uuid NOT NULL,
    carrier text,
    service text,
    tracking_code text,
    label_url text,
    shipping_price_charged numeric(12,2),
    shipping_cost_estimated numeric(12,2),
    status public.shipment_status DEFAULT 'READY'::public.shipment_status NOT NULL,
    delivered_at timestamp with time zone,
    proof_of_delivery_url text,
    created_at timestamp with time zone DEFAULT now(),
    updated_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.shipping_methods (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    seller_user_id uuid NOT NULL,
    name text NOT NULL,
    active boolean DEFAULT true,
    created_at timestamp with time zone DEFAULT now(),
    volume_min_cm3 numeric(12,2),
    volume_max_cm3 numeric(12,2)
);

CREATE TABLE public.shipping_rates (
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

CREATE TABLE public.shipping_zones (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    method_id uuid NOT NULL,
    province_id uuid NOT NULL,
    zone_name text NOT NULL,
    postal_code_min text NOT NULL,
    postal_code_max text NOT NULL
);

CREATE TABLE public.simple_material_products (
    product_id uuid NOT NULL,
    sku text,
    unit_price numeric(12,2) NOT NULL,
    unit_label text NOT NULL,
    stock_qty numeric(12,3)
);

CREATE TABLE public.supply_products (
    product_id uuid NOT NULL,
    sku text,
    unit_price numeric(12,2) NOT NULL,
    unit_label text NOT NULL,
    stock_qty numeric(12,3)
);

CREATE TABLE public.teeth (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    fdi_code integer NOT NULL,
    tooth_group_id uuid NOT NULL
);

CREATE TABLE public.tooth_groups (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL
);

CREATE TABLE public.user_admins (
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.user_buyers (
    user_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE public.user_profiles (
    user_id uuid NOT NULL,
    avatar text,
    bio text,
    location text,
    is_public boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.user_roles (
    user_id uuid NOT NULL,
    role public.role_code NOT NULL
);

CREATE TABLE public.user_sellers (
    user_id uuid NOT NULL,
    display_name text,
    rating_avg numeric(3,2),
    created_at timestamp with time zone DEFAULT now(),
    enabled boolean DEFAULT false,
    plan text DEFAULT 'BASIC'::text NOT NULL,
    CONSTRAINT user_sellers_plan_check CHECK ((plan = ANY (ARRAY['BASIC'::text, 'PRO'::text, 'PREMIUM'::text])))
);

CREATE TABLE public.users (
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

CREATE TABLE public.work_type_tooth_group_combinations (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    work_type_id uuid NOT NULL,
    tooth_group_id uuid NOT NULL
);

CREATE TABLE public.work_types (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL
);

ALTER TABLE ONLY public.addresses
    ADD CONSTRAINT addresses_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.app_fee_receipts
    ADD CONSTRAINT app_fee_receipts_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT cart_items_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.carts
    ADD CONSTRAINT carts_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.classifieds
    ADD CONSTRAINT classifieds_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.materials
    ADD CONSTRAINT materials_name_key UNIQUE (name);

ALTER TABLE ONLY public.materials
    ADD CONSTRAINT materials_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.news_images
    ADD CONSTRAINT news_images_news_id_position_key UNIQUE (news_id, "position");

ALTER TABLE ONLY public.news_images
    ADD CONSTRAINT news_images_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.newsletter_campaigns
    ADD CONSTRAINT newsletter_campaigns_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.newsletter_subscribers
    ADD CONSTRAINT newsletter_subscribers_email_key UNIQUE (email);

ALTER TABLE ONLY public.newsletter_subscribers
    ADD CONSTRAINT newsletter_subscribers_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.newsletter_subscribers
    ADD CONSTRAINT newsletter_subscribers_unsubscribe_token_key UNIQUE (unsubscribe_token);

ALTER TABLE ONLY public.news
    ADD CONSTRAINT news_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.news
    ADD CONSTRAINT news_slug_key UNIQUE (slug);

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT order_items_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.order_shipping
    ADD CONSTRAINT order_shipping_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.payment_accounts
    ADD CONSTRAINT payment_accounts_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.payment_splits
    ADD CONSTRAINT payment_splits_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.payouts
    ADD CONSTRAINT payouts_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.plaster_service_cart_items
    ADD CONSTRAINT plaster_service_cart_items_pkey PRIMARY KEY (cart_item_id);

ALTER TABLE ONLY public.plaster_service_order_items
    ADD CONSTRAINT plaster_service_order_items_pkey PRIMARY KEY (order_item_id);

ALTER TABLE ONLY public.plaster_service_products
    ADD CONSTRAINT plaster_service_products_pkey PRIMARY KEY (product_id);

ALTER TABLE ONLY public.product_images
    ADD CONSTRAINT product_images_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.product_images
    ADD CONSTRAINT product_images_product_id_position_key UNIQUE (product_id, "position");

ALTER TABLE ONLY public.product_prices
    ADD CONSTRAINT product_prices_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.product_prices
    ADD CONSTRAINT product_prices_product_id_work_type_id_tooth_group_id_key UNIQUE (product_id, work_type_id, tooth_group_id);

ALTER TABLE ONLY public.product_shipping_methods
    ADD CONSTRAINT product_shipping_profiles_pkey PRIMARY KEY (product_id, method_id);

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.prosthesis_products
    ADD CONSTRAINT prosthesis_products_pkey PRIMARY KEY (product_id);

ALTER TABLE ONLY public.provinces
    ADD CONSTRAINT provinces_code_key UNIQUE (code);

ALTER TABLE ONLY public.provinces
    ADD CONSTRAINT provinces_name_key UNIQUE (name);

ALTER TABLE ONLY public.provinces
    ADD CONSTRAINT provinces_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.refunds
    ADD CONSTRAINT refunds_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.rental_cart_items
    ADD CONSTRAINT rental_cart_items_pkey PRIMARY KEY (cart_item_id);

ALTER TABLE ONLY public.rental_order_items
    ADD CONSTRAINT rental_order_items_pkey PRIMARY KEY (order_item_id);

ALTER TABLE ONLY public.rental_pricing
    ADD CONSTRAINT rental_pricing_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.rental_pricing
    ADD CONSTRAINT rental_pricing_product_id_period_key UNIQUE (product_id, period);

ALTER TABLE ONLY public.rental_products
    ADD CONSTRAINT rental_products_pkey PRIMARY KEY (product_id);

ALTER TABLE ONLY public.seller_ratings
    ADD CONSTRAINT seller_ratings_order_item_id_key UNIQUE (order_item_id);

ALTER TABLE ONLY public.seller_ratings
    ADD CONSTRAINT seller_ratings_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.shipments
    ADD CONSTRAINT shipments_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.shipping_methods
    ADD CONSTRAINT shipping_profiles_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.shipping_rates
    ADD CONSTRAINT shipping_rates_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.shipping_zones
    ADD CONSTRAINT shipping_zones_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.simple_material_products
    ADD CONSTRAINT simple_material_products_pkey PRIMARY KEY (product_id);

ALTER TABLE ONLY public.simple_material_products
    ADD CONSTRAINT simple_material_products_sku_key UNIQUE (sku);

ALTER TABLE ONLY public.supply_products
    ADD CONSTRAINT supply_products_pkey PRIMARY KEY (product_id);

ALTER TABLE ONLY public.supply_products
    ADD CONSTRAINT supply_products_sku_key UNIQUE (sku);

ALTER TABLE ONLY public.teeth
    ADD CONSTRAINT teeth_fdi_code_key UNIQUE (fdi_code);

ALTER TABLE ONLY public.teeth
    ADD CONSTRAINT teeth_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.tooth_groups
    ADD CONSTRAINT tooth_groups_name_key UNIQUE (name);

ALTER TABLE ONLY public.tooth_groups
    ADD CONSTRAINT tooth_groups_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.user_admins
    ADD CONSTRAINT user_admins_pkey PRIMARY KEY (user_id);

ALTER TABLE ONLY public.user_buyers
    ADD CONSTRAINT user_buyers_pkey PRIMARY KEY (user_id);

ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_pkey PRIMARY KEY (user_id);

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_pkey PRIMARY KEY (user_id, role);

ALTER TABLE ONLY public.user_sellers
    ADD CONSTRAINT user_sellers_pkey PRIMARY KEY (user_id);

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_email_key UNIQUE (email);

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.work_type_tooth_group_combinations
    ADD CONSTRAINT work_type_tooth_group_combinati_work_type_id_tooth_group_id_key UNIQUE (work_type_id, tooth_group_id);

ALTER TABLE ONLY public.work_type_tooth_group_combinations
    ADD CONSTRAINT work_type_tooth_group_combinations_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.work_types
    ADD CONSTRAINT work_types_name_key UNIQUE (name);

ALTER TABLE ONLY public.work_types
    ADD CONSTRAINT work_types_pkey PRIMARY KEY (id);

ALTER TABLE ONLY public.addresses
    ADD CONSTRAINT addresses_province_id_fkey FOREIGN KEY (province_id) REFERENCES public.provinces(id);

ALTER TABLE ONLY public.addresses
    ADD CONSTRAINT addresses_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_buyers(user_id);

ALTER TABLE ONLY public.app_fee_receipts
    ADD CONSTRAINT app_fee_receipts_split_id_fkey FOREIGN KEY (split_id) REFERENCES public.payment_splits(id);

ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT cart_items_cart_id_fkey FOREIGN KEY (cart_id) REFERENCES public.carts(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.cart_items
    ADD CONSTRAINT cart_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);

ALTER TABLE ONLY public.carts
    ADD CONSTRAINT carts_buyer_user_id_fkey FOREIGN KEY (buyer_user_id) REFERENCES public.user_buyers(user_id);

ALTER TABLE ONLY public.news
    ADD CONSTRAINT news_admin_user_id_fkey FOREIGN KEY (admin_user_id) REFERENCES public.user_admins(user_id);

ALTER TABLE ONLY public.news_images
    ADD CONSTRAINT news_images_news_id_fkey FOREIGN KEY (news_id) REFERENCES public.news(id);

ALTER TABLE ONLY public.newsletter_campaigns
    ADD CONSTRAINT newsletter_campaigns_news_id_fkey FOREIGN KEY (news_id) REFERENCES public.news(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.newsletter_campaigns
    ADD CONSTRAINT newsletter_campaigns_sent_by_fkey FOREIGN KEY (sent_by) REFERENCES public.users(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT order_items_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.order_items
    ADD CONSTRAINT order_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);

ALTER TABLE ONLY public.order_shipping
    ADD CONSTRAINT order_shipping_method_id_fkey FOREIGN KEY (method_id) REFERENCES public.shipping_methods(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.order_shipping
    ADD CONSTRAINT order_shipping_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.order_shipping
    ADD CONSTRAINT order_shipping_seller_user_id_fkey FOREIGN KEY (seller_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_billing_address_id_fkey FOREIGN KEY (billing_address_id) REFERENCES public.addresses(id);

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_buyer_user_id_fkey FOREIGN KEY (buyer_user_id) REFERENCES public.user_buyers(user_id);

ALTER TABLE ONLY public.orders
    ADD CONSTRAINT orders_shipping_address_id_fkey FOREIGN KEY (shipping_address_id) REFERENCES public.addresses(id);

ALTER TABLE ONLY public.payment_accounts
    ADD CONSTRAINT payment_accounts_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.user_sellers(user_id);

ALTER TABLE ONLY public.payment_splits
    ADD CONSTRAINT payment_splits_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES public.order_items(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.payment_splits
    ADD CONSTRAINT payment_splits_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES public.payments(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.payment_splits
    ADD CONSTRAINT payment_splits_seller_account_id_fkey FOREIGN KEY (seller_account_id) REFERENCES public.payment_accounts(id);

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_order_id_fkey FOREIGN KEY (order_id) REFERENCES public.orders(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.payments
    ADD CONSTRAINT payments_payer_user_id_fkey FOREIGN KEY (payer_user_id) REFERENCES public.user_buyers(user_id);

ALTER TABLE ONLY public.payouts
    ADD CONSTRAINT payouts_split_id_fkey FOREIGN KEY (split_id) REFERENCES public.payment_splits(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.plaster_service_cart_items
    ADD CONSTRAINT plaster_service_cart_items_cart_item_id_fkey FOREIGN KEY (cart_item_id) REFERENCES public.cart_items(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.plaster_service_order_items
    ADD CONSTRAINT plaster_service_order_items_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES public.order_items(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.plaster_service_products
    ADD CONSTRAINT plaster_service_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.product_images
    ADD CONSTRAINT product_images_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);

ALTER TABLE ONLY public.product_prices
    ADD CONSTRAINT product_prices_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.prosthesis_products(product_id);

ALTER TABLE ONLY public.product_prices
    ADD CONSTRAINT product_prices_tooth_group_id_fkey FOREIGN KEY (tooth_group_id) REFERENCES public.tooth_groups(id);

ALTER TABLE ONLY public.product_prices
    ADD CONSTRAINT product_prices_work_type_id_fkey FOREIGN KEY (work_type_id) REFERENCES public.work_types(id);

ALTER TABLE ONLY public.product_shipping_methods
    ADD CONSTRAINT product_shipping_profiles_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.product_shipping_methods
    ADD CONSTRAINT product_shipping_profiles_profile_id_fkey FOREIGN KEY (method_id) REFERENCES public.shipping_methods(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_owner_user_id_fkey FOREIGN KEY (owner_user_id) REFERENCES public.user_sellers(user_id);

ALTER TABLE ONLY public.prosthesis_products
    ADD CONSTRAINT prosthesis_products_material_id_fkey FOREIGN KEY (material_id) REFERENCES public.materials(id);

ALTER TABLE ONLY public.prosthesis_products
    ADD CONSTRAINT prosthesis_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.refunds
    ADD CONSTRAINT refunds_payment_id_fkey FOREIGN KEY (payment_id) REFERENCES public.payments(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.refunds
    ADD CONSTRAINT refunds_split_id_fkey FOREIGN KEY (split_id) REFERENCES public.payment_splits(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.rental_cart_items
    ADD CONSTRAINT rental_cart_items_cart_item_id_fkey FOREIGN KEY (cart_item_id) REFERENCES public.cart_items(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.rental_order_items
    ADD CONSTRAINT rental_order_items_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES public.order_items(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.rental_pricing
    ADD CONSTRAINT rental_pricing_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.rental_products(product_id) ON DELETE CASCADE;

ALTER TABLE ONLY public.rental_products
    ADD CONSTRAINT rental_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.seller_ratings
    ADD CONSTRAINT seller_ratings_buyer_user_id_fkey FOREIGN KEY (buyer_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.seller_ratings
    ADD CONSTRAINT seller_ratings_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES public.order_items(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.seller_ratings
    ADD CONSTRAINT seller_ratings_seller_user_id_fkey FOREIGN KEY (seller_user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.shipments
    ADD CONSTRAINT shipments_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES public.order_items(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.shipping_methods
    ADD CONSTRAINT shipping_profiles_seller_user_id_fkey FOREIGN KEY (seller_user_id) REFERENCES public.user_sellers(user_id);

ALTER TABLE ONLY public.shipping_rates
    ADD CONSTRAINT shipping_rates_profile_id_fkey FOREIGN KEY (method_id) REFERENCES public.shipping_methods(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.shipping_rates
    ADD CONSTRAINT shipping_rates_zone_id_fkey FOREIGN KEY (zone_id) REFERENCES public.shipping_zones(id) ON DELETE SET NULL;

ALTER TABLE ONLY public.shipping_zones
    ADD CONSTRAINT shipping_zones_profile_id_fkey FOREIGN KEY (method_id) REFERENCES public.shipping_methods(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.shipping_zones
    ADD CONSTRAINT shipping_zones_province_id_fkey FOREIGN KEY (province_id) REFERENCES public.provinces(id);

ALTER TABLE ONLY public.simple_material_products
    ADD CONSTRAINT simple_material_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.supply_products
    ADD CONSTRAINT supply_products_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(id);

ALTER TABLE ONLY public.teeth
    ADD CONSTRAINT teeth_tooth_group_id_fkey FOREIGN KEY (tooth_group_id) REFERENCES public.tooth_groups(id);

ALTER TABLE ONLY public.user_admins
    ADD CONSTRAINT user_admins_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.user_buyers
    ADD CONSTRAINT user_buyers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.user_profiles
    ADD CONSTRAINT user_profiles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.user_roles
    ADD CONSTRAINT user_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.user_sellers
    ADD CONSTRAINT user_sellers_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(id);

ALTER TABLE ONLY public.users
    ADD CONSTRAINT users_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.work_type_tooth_group_combinations
    ADD CONSTRAINT work_type_tooth_group_combinations_tooth_group_id_fkey FOREIGN KEY (tooth_group_id) REFERENCES public.tooth_groups(id) ON DELETE CASCADE;

ALTER TABLE ONLY public.work_type_tooth_group_combinations
    ADD CONSTRAINT work_type_tooth_group_combinations_work_type_id_fkey FOREIGN KEY (work_type_id) REFERENCES public.work_types(id) ON DELETE CASCADE;
