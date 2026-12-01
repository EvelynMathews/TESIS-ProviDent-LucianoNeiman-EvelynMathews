-- 06_envios_envios.sql
-- Envíos de los pedidos
-- Estado real de la base (generado con pg_dump). El motivo de cada cambio está en patches/.

CREATE TABLE IF NOT EXISTS public.shipments (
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

DO $do$ BEGIN
ALTER TABLE ONLY public.shipments
    ADD CONSTRAINT shipments_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

CREATE INDEX IF NOT EXISTS shipments_order_item_id_idx ON public.shipments USING btree (order_item_id);

DO $do$ BEGIN
ALTER TABLE ONLY public.shipments
    ADD CONSTRAINT shipments_order_item_id_fkey FOREIGN KEY (order_item_id) REFERENCES public.order_items(id) ON DELETE CASCADE;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

ALTER TABLE public.shipments ENABLE ROW LEVEL SECURITY;
