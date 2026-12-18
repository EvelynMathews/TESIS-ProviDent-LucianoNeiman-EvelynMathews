-- 10_politicas_rls.sql
-- Políticas de acceso por fila (RLS)
-- Estado real de la base (generado con pg_dump). El motivo de cada cambio está en patches/.

DROP POLICY IF EXISTS "Admins can delete all products" ON public.products;
CREATE POLICY "Admins can delete all products" ON public.products FOR DELETE USING (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage admin subtypes" ON public.user_admins;
CREATE POLICY "Admins can manage admin subtypes" ON public.user_admins USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage classifieds" ON public.classifieds;
CREATE POLICY "Admins can manage classifieds" ON public.classifieds USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage materials catalog" ON public.materials;
CREATE POLICY "Admins can manage materials catalog" ON public.materials USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage news" ON public.news;
CREATE POLICY "Admins can manage news" ON public.news USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can manage news images" ON public.news_images;
CREATE POLICY "Admins can manage news images" ON public.news_images USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can manage newsletter subscribers" ON public.newsletter_subscribers;
CREATE POLICY "Admins can manage newsletter subscribers" ON public.newsletter_subscribers USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can read newsletter campaigns" ON public.newsletter_campaigns;
CREATE POLICY "Admins can read newsletter campaigns" ON public.newsletter_campaigns FOR SELECT TO authenticated USING (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage plaster service products" ON public.plaster_service_products;
CREATE POLICY "Admins can manage plaster service products" ON public.plaster_service_products USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage product images" ON public.product_images;
CREATE POLICY "Admins can manage product images" ON public.product_images USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage product prices" ON public.product_prices;
CREATE POLICY "Admins can manage product prices" ON public.product_prices USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage prosthesis products" ON public.prosthesis_products;
CREATE POLICY "Admins can manage prosthesis products" ON public.prosthesis_products USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage provinces catalog" ON public.provinces;
CREATE POLICY "Admins can manage provinces catalog" ON public.provinces USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can manage rental pricing" ON public.rental_pricing;
CREATE POLICY "Admins can manage rental pricing" ON public.rental_pricing USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage rental products" ON public.rental_products;
CREATE POLICY "Admins can manage rental products" ON public.rental_products USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage supply products" ON public.supply_products;
CREATE POLICY "Admins can manage supply products" ON public.supply_products USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage teeth catalog" ON public.teeth;
CREATE POLICY "Admins can manage teeth catalog" ON public.teeth USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can manage tooth groups catalog" ON public.tooth_groups;
CREATE POLICY "Admins can manage tooth groups catalog" ON public.tooth_groups USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can manage valid combinations" ON public.work_type_tooth_group_combinations;
CREATE POLICY "Admins can manage valid combinations" ON public.work_type_tooth_group_combinations USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can manage work types catalog" ON public.work_types;
CREATE POLICY "Admins can manage work types catalog" ON public.work_types USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can read all addresses" ON public.addresses;
CREATE POLICY "Admins can read all addresses" ON public.addresses FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all admins" ON public.user_admins;
CREATE POLICY "Admins can read all admins" ON public.user_admins FOR SELECT USING (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can read all app fee receipts" ON public.app_fee_receipts;
CREATE POLICY "Admins can read all app fee receipts" ON public.app_fee_receipts FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all buyers" ON public.user_buyers;
CREATE POLICY "Admins can read all buyers" ON public.user_buyers FOR SELECT USING (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can read all cart items" ON public.cart_items;
CREATE POLICY "Admins can read all cart items" ON public.cart_items FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all carts" ON public.carts;
CREATE POLICY "Admins can read all carts" ON public.carts FOR SELECT USING (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can read all order items" ON public.order_items;
CREATE POLICY "Admins can read all order items" ON public.order_items FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all order shipping" ON public.order_shipping;
CREATE POLICY "Admins can read all order shipping" ON public.order_shipping FOR SELECT USING (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can read all orders" ON public.orders;
CREATE POLICY "Admins can read all orders" ON public.orders FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all payment accounts" ON public.payment_accounts;
CREATE POLICY "Admins can read all payment accounts" ON public.payment_accounts FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all payment splits" ON public.payment_splits;
CREATE POLICY "Admins can read all payment splits" ON public.payment_splits FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all payments" ON public.payments;
CREATE POLICY "Admins can read all payments" ON public.payments FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all payouts" ON public.payouts;
CREATE POLICY "Admins can read all payouts" ON public.payouts FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all plaster service order items" ON public.plaster_service_order_items;
CREATE POLICY "Admins can read all plaster service order items" ON public.plaster_service_order_items FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all product images" ON public.product_images;
CREATE POLICY "Admins can read all product images" ON public.product_images FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all products" ON public.products;
CREATE POLICY "Admins can read all products" ON public.products FOR SELECT USING (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can read all profiles" ON public.user_profiles;
CREATE POLICY "Admins can read all profiles" ON public.user_profiles FOR SELECT USING (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can read all refunds" ON public.refunds;
CREATE POLICY "Admins can read all refunds" ON public.refunds FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all rental order items" ON public.rental_order_items;
CREATE POLICY "Admins can read all rental order items" ON public.rental_order_items FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all roles" ON public.user_roles;
CREATE POLICY "Admins can read all roles" ON public.user_roles FOR SELECT USING (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can read all sellers" ON public.user_sellers;
CREATE POLICY "Admins can read all sellers" ON public.user_sellers FOR SELECT USING (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can read all shipments" ON public.shipments;
CREATE POLICY "Admins can read all shipments" ON public.shipments FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all shipping methods" ON public.shipping_methods;
CREATE POLICY "Admins can read all shipping methods" ON public.shipping_methods FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all shipping rates" ON public.shipping_rates;
CREATE POLICY "Admins can read all shipping rates" ON public.shipping_rates FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all shipping zones" ON public.shipping_zones;
CREATE POLICY "Admins can read all shipping zones" ON public.shipping_zones FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'ADMIN'::public.role_code)))));

DROP POLICY IF EXISTS "Admins can read all users" ON public.users;
CREATE POLICY "Admins can read all users" ON public.users FOR SELECT USING (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can update all products" ON public.products;
CREATE POLICY "Admins can update all products" ON public.products FOR UPDATE USING (private.is_admin(auth.uid())) WITH CHECK (private.is_admin(auth.uid()));

DROP POLICY IF EXISTS "Admins can update all profiles" ON public.user_profiles;
CREATE POLICY "Admins can update all profiles" ON public.user_profiles FOR UPDATE USING ((private.is_admin(auth.uid()) AND (NOT private.is_admin(user_id)))) WITH CHECK ((private.is_admin(auth.uid()) AND (NOT private.is_admin(user_id))));

DROP POLICY IF EXISTS "Anyone can subscribe to the newsletter" ON public.newsletter_subscribers;
CREATE POLICY "Anyone can subscribe to the newsletter" ON public.newsletter_subscribers FOR INSERT TO anon, authenticated WITH CHECK (true);

DROP POLICY IF EXISTS "Anyone can read plaster service products" ON public.plaster_service_products;
CREATE POLICY "Anyone can read plaster service products" ON public.plaster_service_products FOR SELECT USING (true);

DROP POLICY IF EXISTS "Anyone can read product prices" ON public.product_prices;
CREATE POLICY "Anyone can read product prices" ON public.product_prices FOR SELECT USING (true);

DROP POLICY IF EXISTS "Anyone can read product shipping methods" ON public.product_shipping_methods;
CREATE POLICY "Anyone can read product shipping methods" ON public.product_shipping_methods FOR SELECT USING (true);

DROP POLICY IF EXISTS "Anyone can read prosthesis products" ON public.prosthesis_products;
CREATE POLICY "Anyone can read prosthesis products" ON public.prosthesis_products FOR SELECT USING (true);

DROP POLICY IF EXISTS "Anyone can read public profiles or own" ON public.user_profiles;
CREATE POLICY "Anyone can read public profiles or own" ON public.user_profiles FOR SELECT USING ((is_public OR (user_id = auth.uid())));

DROP POLICY IF EXISTS "Anyone can read rental pricing" ON public.rental_pricing;
CREATE POLICY "Anyone can read rental pricing" ON public.rental_pricing FOR SELECT USING (true);

DROP POLICY IF EXISTS "Anyone can read rental products" ON public.rental_products;
CREATE POLICY "Anyone can read rental products" ON public.rental_products FOR SELECT USING (true);

DROP POLICY IF EXISTS "Anyone can read simple material products" ON public.simple_material_products;
CREATE POLICY "Anyone can read simple material products" ON public.simple_material_products FOR SELECT USING (true);

DROP POLICY IF EXISTS "Anyone can read supply products" ON public.supply_products;
CREATE POLICY "Anyone can read supply products" ON public.supply_products FOR SELECT USING (true);

DROP POLICY IF EXISTS "Authenticated users can read materials catalog" ON public.materials;
CREATE POLICY "Authenticated users can read materials catalog" ON public.materials FOR SELECT USING ((auth.uid() IS NOT NULL));

DROP POLICY IF EXISTS "Authenticated users can read provinces catalog" ON public.provinces;
CREATE POLICY "Authenticated users can read provinces catalog" ON public.provinces FOR SELECT USING ((auth.uid() IS NOT NULL));

DROP POLICY IF EXISTS "Authenticated users can read teeth catalog" ON public.teeth;
CREATE POLICY "Authenticated users can read teeth catalog" ON public.teeth FOR SELECT USING ((auth.uid() IS NOT NULL));

DROP POLICY IF EXISTS "Authenticated users can read tooth groups catalog" ON public.tooth_groups;
CREATE POLICY "Authenticated users can read tooth groups catalog" ON public.tooth_groups FOR SELECT USING ((auth.uid() IS NOT NULL));

DROP POLICY IF EXISTS "Authenticated users can read work types catalog" ON public.work_types;
CREATE POLICY "Authenticated users can read work types catalog" ON public.work_types FOR SELECT USING ((auth.uid() IS NOT NULL));

DROP POLICY IF EXISTS "Buyers can manage items of own carts" ON public.cart_items;
CREATE POLICY "Buyers can manage items of own carts" ON public.cart_items USING ((EXISTS ( SELECT 1
   FROM public.carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.buyer_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.carts c
  WHERE ((c.id = cart_items.cart_id) AND (c.buyer_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Buyers can manage own carts" ON public.carts;
CREATE POLICY "Buyers can manage own carts" ON public.carts USING ((buyer_user_id = auth.uid())) WITH CHECK ((buyer_user_id = auth.uid()));

DROP POLICY IF EXISTS "Buyers can manage plaster service cart items of own carts" ON public.plaster_service_cart_items;
CREATE POLICY "Buyers can manage plaster service cart items of own carts" ON public.plaster_service_cart_items USING ((EXISTS ( SELECT 1
   FROM (public.cart_items ci
     JOIN public.carts c ON ((c.id = ci.cart_id)))
  WHERE ((ci.id = plaster_service_cart_items.cart_item_id) AND (c.buyer_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM (public.cart_items ci
     JOIN public.carts c ON ((c.id = ci.cart_id)))
  WHERE ((ci.id = plaster_service_cart_items.cart_item_id) AND (c.buyer_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Buyers can manage rental cart items of own carts" ON public.rental_cart_items;
CREATE POLICY "Buyers can manage rental cart items of own carts" ON public.rental_cart_items USING ((EXISTS ( SELECT 1
   FROM (public.cart_items ci
     JOIN public.carts c ON ((c.id = ci.cart_id)))
  WHERE ((ci.id = rental_cart_items.cart_item_id) AND (c.buyer_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM (public.cart_items ci
     JOIN public.carts c ON ((c.id = ci.cart_id)))
  WHERE ((ci.id = rental_cart_items.cart_item_id) AND (c.buyer_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Buyers can read items of own orders" ON public.order_items;
CREATE POLICY "Buyers can read items of own orders" ON public.order_items FOR SELECT USING (private.is_order_buyer(order_id));

DROP POLICY IF EXISTS "Buyers can read own orders" ON public.orders;
CREATE POLICY "Buyers can read own orders" ON public.orders FOR SELECT USING ((buyer_user_id = auth.uid()));

DROP POLICY IF EXISTS "Buyers can read own payments" ON public.payments;
CREATE POLICY "Buyers can read own payments" ON public.payments FOR SELECT USING ((payer_user_id = auth.uid()));

DROP POLICY IF EXISTS "Buyers can read own ratings" ON public.seller_ratings;
CREATE POLICY "Buyers can read own ratings" ON public.seller_ratings FOR SELECT USING (((buyer_user_id = auth.uid()) AND (NOT is_demo)));

DROP POLICY IF EXISTS "Buyers can read plaster service order items of own orders" ON public.plaster_service_order_items;
CREATE POLICY "Buyers can read plaster service order items of own orders" ON public.plaster_service_order_items FOR SELECT USING ((EXISTS ( SELECT 1
   FROM (public.order_items oi
     JOIN public.orders o ON ((o.id = oi.order_id)))
  WHERE ((oi.id = plaster_service_order_items.order_item_id) AND (o.buyer_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Buyers can read refunds of their payments" ON public.refunds;
CREATE POLICY "Buyers can read refunds of their payments" ON public.refunds FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.payments p
  WHERE ((p.id = refunds.payment_id) AND (p.payer_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Buyers can read rental order items of own orders" ON public.rental_order_items;
CREATE POLICY "Buyers can read rental order items of own orders" ON public.rental_order_items FOR SELECT USING ((EXISTS ( SELECT 1
   FROM (public.order_items oi
     JOIN public.orders o ON ((o.id = oi.order_id)))
  WHERE ((oi.id = rental_order_items.order_item_id) AND (o.buyer_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Buyers can read shipments of own orders" ON public.shipments;
CREATE POLICY "Buyers can read shipments of own orders" ON public.shipments FOR SELECT USING ((EXISTS ( SELECT 1
   FROM (public.order_items oi
     JOIN public.orders o ON ((o.id = oi.order_id)))
  WHERE ((oi.id = shipments.order_item_id) AND (o.buyer_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Buyers can read shipping of own orders" ON public.order_shipping;
CREATE POLICY "Buyers can read shipping of own orders" ON public.order_shipping FOR SELECT USING (private.is_order_buyer(order_id));

DROP POLICY IF EXISTS "Buyers can update address of own orders" ON public.orders;
CREATE POLICY "Buyers can update address of own orders" ON public.orders FOR UPDATE TO authenticated USING (((buyer_user_id = auth.uid()) AND ((status)::text = ANY (ARRAY['CREATED'::text, 'PAID'::text])))) WITH CHECK (((buyer_user_id = auth.uid()) AND private.is_own_address(shipping_address_id) AND private.is_own_address(billing_address_id)));

DROP POLICY IF EXISTS "Only active users can add cart items" ON public.cart_items;
CREATE POLICY "Only active users can add cart items" ON public.cart_items AS RESTRICTIVE FOR INSERT WITH CHECK (private.is_user_active(auth.uid()));

DROP POLICY IF EXISTS "Only active users can create orders" ON public.orders;
CREATE POLICY "Only active users can create orders" ON public.orders AS RESTRICTIVE FOR INSERT WITH CHECK (private.is_user_active(auth.uid()));

DROP POLICY IF EXISTS "Only active users can create products" ON public.products;
CREATE POLICY "Only active users can create products" ON public.products AS RESTRICTIVE FOR INSERT WITH CHECK (private.is_user_active(auth.uid()));

DROP POLICY IF EXISTS "Only sellers can create products" ON public.products;
CREATE POLICY "Only sellers can create products" ON public.products AS RESTRICTIVE FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM public.user_roles r
  WHERE ((r.user_id = auth.uid()) AND (r.role = 'SELLER'::public.role_code)))));

DROP POLICY IF EXISTS "Owners can create product images" ON public.product_images;
CREATE POLICY "Owners can create product images" ON public.product_images FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = product_images.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Owners can delete own payment accounts" ON public.payment_accounts;
CREATE POLICY "Owners can delete own payment accounts" ON public.payment_accounts FOR DELETE USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Owners can delete own products" ON public.products;
CREATE POLICY "Owners can delete own products" ON public.products FOR DELETE USING ((owner_user_id = auth.uid()));

DROP POLICY IF EXISTS "Owners can delete own shipping methods" ON public.shipping_methods;
CREATE POLICY "Owners can delete own shipping methods" ON public.shipping_methods FOR DELETE USING ((seller_user_id = auth.uid()));

DROP POLICY IF EXISTS "Owners can delete product images" ON public.product_images;
CREATE POLICY "Owners can delete product images" ON public.product_images FOR DELETE USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = product_images.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Owners can manage plaster service products" ON public.plaster_service_products;
CREATE POLICY "Owners can manage plaster service products" ON public.plaster_service_products USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = plaster_service_products.product_id) AND (p.owner_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = plaster_service_products.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Owners can manage product prices" ON public.product_prices;
CREATE POLICY "Owners can manage product prices" ON public.product_prices USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = product_prices.product_id) AND (p.owner_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = product_prices.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Owners can manage product shipping methods" ON public.product_shipping_methods;
CREATE POLICY "Owners can manage product shipping methods" ON public.product_shipping_methods USING (((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = product_shipping_methods.product_id) AND (p.owner_user_id = auth.uid())))) AND (EXISTS ( SELECT 1
   FROM public.shipping_methods sm
  WHERE ((sm.id = product_shipping_methods.method_id) AND (sm.seller_user_id = auth.uid())))))) WITH CHECK (((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = product_shipping_methods.product_id) AND (p.owner_user_id = auth.uid())))) AND (EXISTS ( SELECT 1
   FROM public.shipping_methods sm
  WHERE ((sm.id = product_shipping_methods.method_id) AND (sm.seller_user_id = auth.uid()))))));

DROP POLICY IF EXISTS "Owners can manage prosthesis products" ON public.prosthesis_products;
CREATE POLICY "Owners can manage prosthesis products" ON public.prosthesis_products USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = prosthesis_products.product_id) AND (p.owner_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = prosthesis_products.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Owners can manage rental pricing" ON public.rental_pricing;
CREATE POLICY "Owners can manage rental pricing" ON public.rental_pricing USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = rental_pricing.product_id) AND (p.owner_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = rental_pricing.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Owners can manage rental products" ON public.rental_products;
CREATE POLICY "Owners can manage rental products" ON public.rental_products USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = rental_products.product_id) AND (p.owner_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = rental_products.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Owners can manage simple material products" ON public.simple_material_products;
CREATE POLICY "Owners can manage simple material products" ON public.simple_material_products USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = simple_material_products.product_id) AND (p.owner_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = simple_material_products.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Owners can manage supply products" ON public.supply_products;
CREATE POLICY "Owners can manage supply products" ON public.supply_products USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = supply_products.product_id) AND (p.owner_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = supply_products.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Owners can read own payment accounts" ON public.payment_accounts;
CREATE POLICY "Owners can read own payment accounts" ON public.payment_accounts FOR SELECT USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Owners can read own shipping methods" ON public.shipping_methods;
CREATE POLICY "Owners can read own shipping methods" ON public.shipping_methods FOR SELECT USING ((seller_user_id = auth.uid()));

DROP POLICY IF EXISTS "Owners can read product images" ON public.product_images;
CREATE POLICY "Owners can read product images" ON public.product_images FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = product_images.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Owners can update own payment accounts" ON public.payment_accounts;
CREATE POLICY "Owners can update own payment accounts" ON public.payment_accounts FOR UPDATE USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Owners can update own products" ON public.products;
CREATE POLICY "Owners can update own products" ON public.products FOR UPDATE USING ((owner_user_id = auth.uid()));

DROP POLICY IF EXISTS "Owners can update own shipping methods" ON public.shipping_methods;
CREATE POLICY "Owners can update own shipping methods" ON public.shipping_methods FOR UPDATE USING ((seller_user_id = auth.uid()));

DROP POLICY IF EXISTS "Owners can update product images" ON public.product_images;
CREATE POLICY "Owners can update product images" ON public.product_images FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = product_images.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Public can read active classifieds" ON public.classifieds;
CREATE POLICY "Public can read active classifieds" ON public.classifieds FOR SELECT USING ((is_active = true));

DROP POLICY IF EXISTS "Public can read active or owner sees own products" ON public.products;
CREATE POLICY "Public can read active or owner sees own products" ON public.products FOR SELECT USING (((deleted_at IS NULL) AND ((is_active AND private.is_user_active(owner_user_id)) OR (owner_user_id = auth.uid()))));

DROP POLICY IF EXISTS "Public can read materials catalog" ON public.materials;
CREATE POLICY "Public can read materials catalog" ON public.materials FOR SELECT USING (true);

DROP POLICY IF EXISTS "Public can read news images" ON public.news_images;
CREATE POLICY "Public can read news images" ON public.news_images FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.news n
  WHERE ((n.id = news_images.news_id) AND (n.is_published = true)))));

DROP POLICY IF EXISTS "Public can read product images" ON public.product_images;
CREATE POLICY "Public can read product images" ON public.product_images FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = product_images.product_id) AND (p.is_active = true)))));

DROP POLICY IF EXISTS "Public can read published news" ON public.news;
CREATE POLICY "Public can read published news" ON public.news FOR SELECT USING ((is_published = true));

DROP POLICY IF EXISTS "Public can read teeth catalog" ON public.teeth;
CREATE POLICY "Public can read teeth catalog" ON public.teeth FOR SELECT USING (true);

DROP POLICY IF EXISTS "Public can read tooth groups catalog" ON public.tooth_groups;
CREATE POLICY "Public can read tooth groups catalog" ON public.tooth_groups FOR SELECT USING (true);

DROP POLICY IF EXISTS "Public can read valid combinations" ON public.work_type_tooth_group_combinations;
CREATE POLICY "Public can read valid combinations" ON public.work_type_tooth_group_combinations FOR SELECT USING (true);

DROP POLICY IF EXISTS "Public can read work types catalog" ON public.work_types;
CREATE POLICY "Public can read work types catalog" ON public.work_types FOR SELECT USING (true);

DROP POLICY IF EXISTS "Sellers can create own payment accounts" ON public.payment_accounts;
CREATE POLICY "Sellers can create own payment accounts" ON public.payment_accounts FOR INSERT WITH CHECK (((user_id = auth.uid()) AND (EXISTS ( SELECT 1
   FROM public.user_sellers s
  WHERE (s.user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can create own products" ON public.products;
CREATE POLICY "Sellers can create own products" ON public.products FOR INSERT WITH CHECK (((owner_user_id = auth.uid()) AND (EXISTS ( SELECT 1
   FROM public.user_sellers s
  WHERE (s.user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can create own shipping methods" ON public.shipping_methods;
CREATE POLICY "Sellers can create own shipping methods" ON public.shipping_methods FOR INSERT WITH CHECK ((seller_user_id = auth.uid()));

DROP POLICY IF EXISTS "Sellers can create shipments of own products" ON public.shipments;
CREATE POLICY "Sellers can create shipments of own products" ON public.shipments FOR INSERT WITH CHECK ((EXISTS ( SELECT 1
   FROM (public.order_items oi
     JOIN public.products p ON ((p.id = oi.product_id)))
  WHERE ((oi.id = shipments.order_item_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can delete shipments of own products" ON public.shipments;
CREATE POLICY "Sellers can delete shipments of own products" ON public.shipments FOR DELETE USING ((EXISTS ( SELECT 1
   FROM (public.order_items oi
     JOIN public.products p ON ((p.id = oi.product_id)))
  WHERE ((oi.id = shipments.order_item_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can manage rates of own methods" ON public.shipping_rates;
CREATE POLICY "Sellers can manage rates of own methods" ON public.shipping_rates USING ((EXISTS ( SELECT 1
   FROM public.shipping_methods sm
  WHERE ((sm.id = shipping_rates.method_id) AND (sm.seller_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.shipping_methods sm
  WHERE ((sm.id = shipping_rates.method_id) AND (sm.seller_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can manage zones of own methods" ON public.shipping_zones;
CREATE POLICY "Sellers can manage zones of own methods" ON public.shipping_zones USING ((EXISTS ( SELECT 1
   FROM public.shipping_methods sm
  WHERE ((sm.id = shipping_zones.method_id) AND (sm.seller_user_id = auth.uid()))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.shipping_methods sm
  WHERE ((sm.id = shipping_zones.method_id) AND (sm.seller_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can read addresses of their orders" ON public.addresses;
CREATE POLICY "Sellers can read addresses of their orders" ON public.addresses FOR SELECT USING ((EXISTS ( SELECT 1
   FROM ((public.orders o
     JOIN public.order_items oi ON ((oi.order_id = o.id)))
     JOIN public.products p ON ((p.id = oi.product_id)))
  WHERE (((o.shipping_address_id = addresses.id) OR (o.billing_address_id = addresses.id)) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can read items of own products" ON public.order_items;
CREATE POLICY "Sellers can read items of own products" ON public.order_items FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.products p
  WHERE ((p.id = order_items.product_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can read orders with own products" ON public.orders;
CREATE POLICY "Sellers can read orders with own products" ON public.orders FOR SELECT USING (private.is_order_seller(id));

DROP POLICY IF EXISTS "Sellers can read own app fee receipts" ON public.app_fee_receipts;
CREATE POLICY "Sellers can read own app fee receipts" ON public.app_fee_receipts FOR SELECT USING ((EXISTS ( SELECT 1
   FROM (public.payment_splits ps
     JOIN public.payment_accounts pa ON ((pa.id = ps.seller_account_id)))
  WHERE ((ps.id = app_fee_receipts.split_id) AND (pa.user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can read own payment splits" ON public.payment_splits;
CREATE POLICY "Sellers can read own payment splits" ON public.payment_splits FOR SELECT USING ((EXISTS ( SELECT 1
   FROM public.payment_accounts pa
  WHERE ((pa.id = payment_splits.seller_account_id) AND (pa.user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can read own payouts" ON public.payouts;
CREATE POLICY "Sellers can read own payouts" ON public.payouts FOR SELECT USING ((EXISTS ( SELECT 1
   FROM (public.payment_splits ps
     JOIN public.payment_accounts pa ON ((pa.id = ps.seller_account_id)))
  WHERE ((ps.id = payouts.split_id) AND (pa.user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can read own refunds" ON public.refunds;
CREATE POLICY "Sellers can read own refunds" ON public.refunds FOR SELECT USING ((EXISTS ( SELECT 1
   FROM (public.payment_splits ps
     JOIN public.payment_accounts pa ON ((pa.id = ps.seller_account_id)))
  WHERE ((ps.id = refunds.split_id) AND (pa.user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can read own shipping" ON public.order_shipping;
CREATE POLICY "Sellers can read own shipping" ON public.order_shipping FOR SELECT USING ((seller_user_id = auth.uid()));

DROP POLICY IF EXISTS "Sellers can read plaster service order items of own products" ON public.plaster_service_order_items;
CREATE POLICY "Sellers can read plaster service order items of own products" ON public.plaster_service_order_items FOR SELECT USING ((EXISTS ( SELECT 1
   FROM (public.order_items oi
     JOIN public.products p ON ((p.id = oi.product_id)))
  WHERE ((oi.id = plaster_service_order_items.order_item_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can read rental order items of own products" ON public.rental_order_items;
CREATE POLICY "Sellers can read rental order items of own products" ON public.rental_order_items FOR SELECT USING ((EXISTS ( SELECT 1
   FROM (public.order_items oi
     JOIN public.products p ON ((p.id = oi.product_id)))
  WHERE ((oi.id = rental_order_items.order_item_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can read shipments of own products" ON public.shipments;
CREATE POLICY "Sellers can read shipments of own products" ON public.shipments FOR SELECT USING ((EXISTS ( SELECT 1
   FROM (public.order_items oi
     JOIN public.products p ON ((p.id = oi.product_id)))
  WHERE ((oi.id = shipments.order_item_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Sellers can update shipments of own products" ON public.shipments;
CREATE POLICY "Sellers can update shipments of own products" ON public.shipments FOR UPDATE USING ((EXISTS ( SELECT 1
   FROM (public.order_items oi
     JOIN public.products p ON ((p.id = oi.product_id)))
  WHERE ((oi.id = shipments.order_item_id) AND (p.owner_user_id = auth.uid())))));

DROP POLICY IF EXISTS "Users can create own addresses" ON public.addresses;
CREATE POLICY "Users can create own addresses" ON public.addresses FOR INSERT WITH CHECK ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Users can create own profile" ON public.user_profiles;
CREATE POLICY "Users can create own profile" ON public.user_profiles FOR INSERT WITH CHECK ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Users can delete own addresses" ON public.addresses;
CREATE POLICY "Users can delete own addresses" ON public.addresses FOR DELETE USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Users can insert own addresses" ON public.addresses;
CREATE POLICY "Users can insert own addresses" ON public.addresses FOR INSERT WITH CHECK ((auth.uid() = user_id));

DROP POLICY IF EXISTS "Users can read own addresses" ON public.addresses;
CREATE POLICY "Users can read own addresses" ON public.addresses FOR SELECT USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Users can read own admin subtype" ON public.user_admins;
CREATE POLICY "Users can read own admin subtype" ON public.user_admins FOR SELECT USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Users can read own buyer subtype" ON public.user_buyers;
CREATE POLICY "Users can read own buyer subtype" ON public.user_buyers FOR SELECT USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Users can read own roles" ON public.user_roles;
CREATE POLICY "Users can read own roles" ON public.user_roles FOR SELECT USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Users can read own seller subtype" ON public.user_sellers;
CREATE POLICY "Users can read own seller subtype" ON public.user_sellers FOR SELECT USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Users can read own user" ON public.users;
CREATE POLICY "Users can read own user" ON public.users FOR SELECT USING ((id = auth.uid()));

DROP POLICY IF EXISTS "Users can update own addresses" ON public.addresses;
CREATE POLICY "Users can update own addresses" ON public.addresses FOR UPDATE USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Users can update own admin subtype" ON public.user_admins;
CREATE POLICY "Users can update own admin subtype" ON public.user_admins FOR UPDATE USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Users can update own profile" ON public.user_profiles;
CREATE POLICY "Users can update own profile" ON public.user_profiles FOR UPDATE USING ((user_id = auth.uid()));

DROP POLICY IF EXISTS "Users can update own user" ON public.users;
CREATE POLICY "Users can update own user" ON public.users FOR UPDATE USING ((id = auth.uid())) WITH CHECK ((id = auth.uid()));

DROP POLICY IF EXISTS "Users can view own addresses" ON public.addresses;
CREATE POLICY "Users can view own addresses" ON public.addresses FOR SELECT USING ((auth.uid() = user_id));

DROP POLICY IF EXISTS users_owner_update ON public.users;
CREATE POLICY users_owner_update ON public.users FOR UPDATE USING (((auth.uid() = id) OR private.is_admin(auth.uid())));
