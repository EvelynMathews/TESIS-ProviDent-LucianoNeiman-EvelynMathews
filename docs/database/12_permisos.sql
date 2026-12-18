-- 12_permisos.sql
-- Permisos por rol
-- Estado real de la base (generado con pg_dump). El motivo de cada cambio está en patches/.

-- Supabase otorga todo por defecto: se parte de cero y se da solo lo necesario
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon, authenticated, service_role;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM anon, authenticated, service_role;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA private FROM anon, authenticated, service_role;

GRANT USAGE ON SCHEMA private TO anon;
GRANT USAGE ON SCHEMA private TO authenticated;
GRANT USAGE ON SCHEMA private TO service_role;

REVOKE ALL ON FUNCTION private.admin_get_settlements() FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_get_settlements() TO authenticated;
GRANT ALL ON FUNCTION private.admin_get_settlements() TO service_role;

REVOKE ALL ON FUNCTION private.admin_mark_payouts(p_split_ids uuid[], p_reference text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_mark_payouts(p_split_ids uuid[], p_reference text) TO authenticated;
GRANT ALL ON FUNCTION private.admin_mark_payouts(p_split_ids uuid[], p_reference text) TO service_role;

REVOKE ALL ON FUNCTION private.buyer_confirm_received(p_order_item_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.buyer_confirm_received(p_order_item_id uuid) TO authenticated;
GRANT ALL ON FUNCTION private.buyer_confirm_received(p_order_item_id uuid) TO service_role;

REVOKE ALL ON FUNCTION private.cart_shipping(p_buyer uuid, p_address_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.cart_shipping(p_buyer uuid, p_address_id uuid) TO authenticated;
GRANT ALL ON FUNCTION private.cart_shipping(p_buyer uuid, p_address_id uuid) TO service_role;

REVOKE ALL ON FUNCTION private.delete_my_product(p_product_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.delete_my_product(p_product_id uuid) TO authenticated;

REVOKE ALL ON FUNCTION private.delete_own_account() FROM PUBLIC;
GRANT ALL ON FUNCTION private.delete_own_account() TO authenticated;
GRANT ALL ON FUNCTION private.delete_own_account() TO service_role;

REVOKE ALL ON FUNCTION private.deliver_overdue_items() FROM PUBLIC;
GRANT ALL ON FUNCTION private.deliver_overdue_items() TO authenticated;
GRANT ALL ON FUNCTION private.deliver_overdue_items() TO service_role;

REVOKE ALL ON FUNCTION private.get_my_order(p_order_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.get_my_order(p_order_id uuid) TO authenticated;
GRANT ALL ON FUNCTION private.get_my_order(p_order_id uuid) TO service_role;

REVOKE ALL ON FUNCTION private.get_seller_sales() FROM PUBLIC;
GRANT ALL ON FUNCTION private.get_seller_sales() TO authenticated;
GRANT ALL ON FUNCTION private.get_seller_sales() TO service_role;

REVOKE ALL ON FUNCTION private.grant_seller_self() FROM PUBLIC;
GRANT ALL ON FUNCTION private.grant_seller_self() TO authenticated;
GRANT ALL ON FUNCTION private.grant_seller_self() TO service_role;

GRANT ALL ON FUNCTION private.is_admin(_uid uuid) TO anon;
GRANT ALL ON FUNCTION private.is_admin(_uid uuid) TO authenticated;
GRANT ALL ON FUNCTION private.is_admin(_uid uuid) TO service_role;

GRANT ALL ON FUNCTION private.is_order_buyer(_order_id uuid) TO anon;
GRANT ALL ON FUNCTION private.is_order_buyer(_order_id uuid) TO authenticated;
GRANT ALL ON FUNCTION private.is_order_buyer(_order_id uuid) TO service_role;

GRANT ALL ON FUNCTION private.is_order_seller(_order_id uuid) TO anon;
GRANT ALL ON FUNCTION private.is_order_seller(_order_id uuid) TO authenticated;
GRANT ALL ON FUNCTION private.is_order_seller(_order_id uuid) TO service_role;

GRANT ALL ON FUNCTION private.is_user_active(_uid uuid) TO anon;
GRANT ALL ON FUNCTION private.is_user_active(_uid uuid) TO authenticated;
GRANT ALL ON FUNCTION private.is_user_active(_uid uuid) TO service_role;

REVOKE ALL ON FUNCTION private.method_rate(p_method_id uuid, p_province_id uuid) FROM PUBLIC;

REVOKE ALL ON FUNCTION private.order_shipping_quote(p_order_id uuid) FROM PUBLIC;

REVOKE ALL ON FUNCTION private.product_ratings(p_product_ids uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION private.product_ratings(p_product_ids uuid[]) TO anon;
GRANT ALL ON FUNCTION private.product_ratings(p_product_ids uuid[]) TO authenticated;

REVOKE ALL ON FUNCTION private.product_shipping(p_product_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.product_shipping(p_product_id uuid) TO anon;
GRANT ALL ON FUNCTION private.product_shipping(p_product_id uuid) TO authenticated;
GRANT ALL ON FUNCTION private.product_shipping(p_product_id uuid) TO service_role;

REVOKE ALL ON FUNCTION private.public_user_profiles() FROM PUBLIC;
GRANT ALL ON FUNCTION private.public_user_profiles() TO anon;
GRANT ALL ON FUNCTION private.public_user_profiles() TO authenticated;

REVOKE ALL ON FUNCTION private.revoke_seller_self() FROM PUBLIC;
GRANT ALL ON FUNCTION private.revoke_seller_self() TO authenticated;
GRANT ALL ON FUNCTION private.revoke_seller_self() TO service_role;

REVOKE ALL ON FUNCTION private.seller_update_fulfillment(p_order_item_id uuid, p_status text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.seller_update_fulfillment(p_order_item_id uuid, p_status text) TO authenticated;
GRANT ALL ON FUNCTION private.seller_update_fulfillment(p_order_item_id uuid, p_status text) TO service_role;

REVOKE ALL ON FUNCTION private.set_item_fulfillment(p_order_item_id uuid, p_status text) FROM PUBLIC;

REVOKE ALL ON FUNCTION private.newsletter_unsubscribe(p_token uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.newsletter_unsubscribe(p_token uuid) TO anon;
GRANT ALL ON FUNCTION private.newsletter_unsubscribe(p_token uuid) TO authenticated;

REVOKE ALL ON FUNCTION private.set_my_seller_plan(p_plan text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.set_my_seller_plan(p_plan text) TO authenticated;

REVOKE ALL ON FUNCTION private.shipping_groups(p_items jsonb, p_province_id uuid) FROM PUBLIC;

REVOKE ALL ON FUNCTION private.unavailable_products(p_ids uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION private.unavailable_products(p_ids uuid[]) TO anon;
GRANT ALL ON FUNCTION private.unavailable_products(p_ids uuid[]) TO authenticated;

REVOKE ALL ON FUNCTION public.admin_get_settlements() FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_settlements() TO service_role;
GRANT ALL ON FUNCTION public.admin_get_settlements() TO authenticated;

REVOKE ALL ON FUNCTION public.admin_mark_payouts(p_split_ids uuid[], p_reference text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_mark_payouts(p_split_ids uuid[], p_reference text) TO service_role;
GRANT ALL ON FUNCTION public.admin_mark_payouts(p_split_ids uuid[], p_reference text) TO authenticated;

REVOKE ALL ON FUNCTION public.buyer_confirm_received(p_order_item_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.buyer_confirm_received(p_order_item_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.buyer_confirm_received(p_order_item_id uuid) TO service_role;

REVOKE ALL ON FUNCTION public.cart_shipping_for(p_buyer uuid, p_address_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.cart_shipping_for(p_buyer uuid, p_address_id uuid) TO service_role;

REVOKE ALL ON FUNCTION private.check_order_before_payment() FROM PUBLIC;
GRANT ALL ON FUNCTION private.check_order_before_payment() TO service_role;

REVOKE ALL ON FUNCTION private.check_order_payment() FROM PUBLIC;
GRANT ALL ON FUNCTION private.check_order_payment() TO service_role;

REVOKE ALL ON FUNCTION private.check_product_activation() FROM PUBLIC;
GRANT ALL ON FUNCTION private.check_product_activation() TO service_role;

REVOKE ALL ON FUNCTION private.check_rental_cart_item() FROM PUBLIC;
GRANT ALL ON FUNCTION private.check_rental_cart_item() TO service_role;

REVOKE ALL ON FUNCTION public.cleanup_user(p_user uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.cleanup_user(p_user uuid) TO service_role;

REVOKE ALL ON FUNCTION public.delete_my_product(p_product_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.delete_my_product(p_product_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.delete_my_product(p_product_id uuid) TO service_role;

REVOKE ALL ON FUNCTION public.delete_own_account() FROM PUBLIC;
GRANT ALL ON FUNCTION public.delete_own_account() TO service_role;
GRANT ALL ON FUNCTION public.delete_own_account() TO authenticated;

REVOKE ALL ON FUNCTION public.get_my_order(p_order_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_my_order(p_order_id uuid) TO service_role;
GRANT ALL ON FUNCTION public.get_my_order(p_order_id uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.get_product_ratings(p_product_ids uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_product_ratings(p_product_ids uuid[]) TO anon;
GRANT ALL ON FUNCTION public.get_product_ratings(p_product_ids uuid[]) TO authenticated;
GRANT ALL ON FUNCTION public.get_product_ratings(p_product_ids uuid[]) TO service_role;

GRANT ALL ON FUNCTION public.get_product_shipping(p_product_id uuid) TO anon;
GRANT ALL ON FUNCTION public.get_product_shipping(p_product_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.get_product_shipping(p_product_id uuid) TO service_role;

REVOKE ALL ON FUNCTION public.get_seller_sales() FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_seller_sales() TO service_role;
GRANT ALL ON FUNCTION public.get_seller_sales() TO authenticated;

REVOKE ALL ON FUNCTION private.get_seller_stats(p_seller_ids uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION private.get_seller_stats(p_seller_ids uuid[]) TO anon;
GRANT ALL ON FUNCTION private.get_seller_stats(p_seller_ids uuid[]) TO authenticated;
GRANT ALL ON FUNCTION private.get_seller_stats(p_seller_ids uuid[]) TO service_role;

REVOKE ALL ON FUNCTION public.get_seller_stats(p_seller_ids uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_seller_stats(p_seller_ids uuid[]) TO anon;
GRANT ALL ON FUNCTION public.get_seller_stats(p_seller_ids uuid[]) TO authenticated;
GRANT ALL ON FUNCTION public.get_seller_stats(p_seller_ids uuid[]) TO service_role;

REVOKE ALL ON FUNCTION public.get_unavailable_products(p_ids uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_unavailable_products(p_ids uuid[]) TO anon;
GRANT ALL ON FUNCTION public.get_unavailable_products(p_ids uuid[]) TO authenticated;
GRANT ALL ON FUNCTION public.get_unavailable_products(p_ids uuid[]) TO service_role;

REVOKE ALL ON FUNCTION public.grant_seller(p_user uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.grant_seller(p_user uuid) TO service_role;

REVOKE ALL ON FUNCTION public.grant_seller_self() FROM PUBLIC;
GRANT ALL ON FUNCTION public.grant_seller_self() TO service_role;
GRANT ALL ON FUNCTION public.grant_seller_self() TO authenticated;

REVOKE ALL ON FUNCTION private.handle_auth_user_deleted() FROM PUBLIC;
GRANT ALL ON FUNCTION private.handle_auth_user_deleted() TO service_role;

GRANT ALL ON FUNCTION public.handle_new_product() TO anon;
GRANT ALL ON FUNCTION public.handle_new_product() TO authenticated;
GRANT ALL ON FUNCTION public.handle_new_product() TO service_role;

REVOKE ALL ON FUNCTION private.handle_new_user() FROM PUBLIC;
GRANT ALL ON FUNCTION private.handle_new_user() TO service_role;

REVOKE ALL ON FUNCTION private.handle_product_deleted() FROM PUBLIC;
GRANT ALL ON FUNCTION private.handle_product_deleted() TO service_role;

GRANT ALL ON FUNCTION public.handle_product_type_change() TO anon;
GRANT ALL ON FUNCTION public.handle_product_type_change() TO authenticated;
GRANT ALL ON FUNCTION public.handle_product_type_change() TO service_role;

REVOKE ALL ON FUNCTION private.handle_user_deleted() FROM PUBLIC;
GRANT ALL ON FUNCTION private.handle_user_deleted() TO service_role;

REVOKE ALL ON FUNCTION public.is_admin(_uid uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_admin(_uid uuid) TO service_role;
GRANT ALL ON FUNCTION public.is_admin(_uid uuid) TO anon;
GRANT ALL ON FUNCTION public.is_admin(_uid uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.is_order_buyer(_order_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_order_buyer(_order_id uuid) TO service_role;
GRANT ALL ON FUNCTION public.is_order_buyer(_order_id uuid) TO anon;
GRANT ALL ON FUNCTION public.is_order_buyer(_order_id uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.is_order_seller(_order_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_order_seller(_order_id uuid) TO service_role;
GRANT ALL ON FUNCTION public.is_order_seller(_order_id uuid) TO anon;
GRANT ALL ON FUNCTION public.is_order_seller(_order_id uuid) TO authenticated;

GRANT ALL ON FUNCTION private.is_own_address(_address_id uuid) TO anon;
GRANT ALL ON FUNCTION private.is_own_address(_address_id uuid) TO authenticated;
GRANT ALL ON FUNCTION private.is_own_address(_address_id uuid) TO service_role;

REVOKE ALL ON FUNCTION public.is_own_address(_address_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_own_address(_address_id uuid) TO anon;
GRANT ALL ON FUNCTION public.is_own_address(_address_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.is_own_address(_address_id uuid) TO service_role;

REVOKE ALL ON FUNCTION public.is_user_active(_uid uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.is_user_active(_uid uuid) TO service_role;
GRANT ALL ON FUNCTION public.is_user_active(_uid uuid) TO anon;
GRANT ALL ON FUNCTION public.is_user_active(_uid uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.item_price(p_product_id uuid, p_options jsonb, p_start date, p_end date) FROM PUBLIC;
GRANT ALL ON FUNCTION public.item_price(p_product_id uuid, p_options jsonb, p_start date, p_end date) TO service_role;

REVOKE ALL ON FUNCTION public.keep_approved_payment() FROM PUBLIC;
GRANT ALL ON FUNCTION public.keep_approved_payment() TO service_role;

REVOKE ALL ON FUNCTION private.prepare_my_cart() FROM PUBLIC;
GRANT ALL ON FUNCTION private.prepare_my_cart() TO authenticated;
GRANT ALL ON FUNCTION private.prepare_my_cart() TO service_role;

REVOKE ALL ON FUNCTION public.prepare_my_cart() FROM PUBLIC;
GRANT ALL ON FUNCTION public.prepare_my_cart() TO authenticated;
GRANT ALL ON FUNCTION public.prepare_my_cart() TO service_role;

REVOKE ALL ON FUNCTION private.protect_user_update() FROM PUBLIC;
GRANT ALL ON FUNCTION private.protect_user_update() TO service_role;

REVOKE ALL ON FUNCTION public.quote_my_shipping(p_address_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.quote_my_shipping(p_address_id uuid) TO authenticated;
GRANT ALL ON FUNCTION public.quote_my_shipping(p_address_id uuid) TO service_role;

GRANT ALL ON FUNCTION private.quote_rental(p_product_id uuid, p_start date, p_end date) TO anon;
GRANT ALL ON FUNCTION private.quote_rental(p_product_id uuid, p_start date, p_end date) TO authenticated;
GRANT ALL ON FUNCTION private.quote_rental(p_product_id uuid, p_start date, p_end date) TO service_role;

REVOKE ALL ON FUNCTION public.quote_rental(p_product_id uuid, p_start date, p_end date) FROM PUBLIC;
GRANT ALL ON FUNCTION public.quote_rental(p_product_id uuid, p_start date, p_end date) TO anon;
GRANT ALL ON FUNCTION public.quote_rental(p_product_id uuid, p_start date, p_end date) TO authenticated;
GRANT ALL ON FUNCTION public.quote_rental(p_product_id uuid, p_start date, p_end date) TO service_role;

REVOKE ALL ON FUNCTION private.rate_order_item(p_order_item_id uuid, p_stars integer) FROM PUBLIC;
GRANT ALL ON FUNCTION private.rate_order_item(p_order_item_id uuid, p_stars integer) TO authenticated;
GRANT ALL ON FUNCTION private.rate_order_item(p_order_item_id uuid, p_stars integer) TO service_role;

REVOKE ALL ON FUNCTION public.rate_order_item(p_order_item_id uuid, p_stars integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.rate_order_item(p_order_item_id uuid, p_stars integer) TO authenticated;
GRANT ALL ON FUNCTION public.rate_order_item(p_order_item_id uuid, p_stars integer) TO service_role;

REVOKE ALL ON FUNCTION private.reactivate_paid_order() FROM PUBLIC;
GRANT ALL ON FUNCTION private.reactivate_paid_order() TO service_role;

REVOKE ALL ON FUNCTION private.refresh_rental_cart_price() FROM PUBLIC;
GRANT ALL ON FUNCTION private.refresh_rental_cart_price() TO service_role;

REVOKE ALL ON FUNCTION public.rental_available(p_product_id uuid, p_start date, p_end date, p_skip_order uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.rental_available(p_product_id uuid, p_start date, p_end date, p_skip_order uuid) TO service_role;

REVOKE ALL ON FUNCTION public.rental_price(p_product_id uuid, p_days integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.rental_price(p_product_id uuid, p_days integer) TO service_role;

REVOKE ALL ON FUNCTION public.revoke_seller(p_user uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.revoke_seller(p_user uuid) TO service_role;

REVOKE ALL ON FUNCTION public.revoke_seller_self() FROM PUBLIC;
GRANT ALL ON FUNCTION public.revoke_seller_self() TO authenticated;
GRANT ALL ON FUNCTION public.revoke_seller_self() TO service_role;

REVOKE ALL ON FUNCTION public.seller_update_fulfillment(p_order_item_id uuid, p_status text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.seller_update_fulfillment(p_order_item_id uuid, p_status text) TO service_role;
GRANT ALL ON FUNCTION public.seller_update_fulfillment(p_order_item_id uuid, p_status text) TO authenticated;

REVOKE ALL ON FUNCTION private.set_cart_item_price() FROM PUBLIC;
GRANT ALL ON FUNCTION private.set_cart_item_price() TO service_role;

REVOKE ALL ON FUNCTION public.newsletter_unsubscribe(p_token uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.newsletter_unsubscribe(p_token uuid) TO anon;
GRANT ALL ON FUNCTION public.newsletter_unsubscribe(p_token uuid) TO authenticated;
GRANT ALL ON FUNCTION public.newsletter_unsubscribe(p_token uuid) TO service_role;

REVOKE ALL ON FUNCTION public.set_my_seller_plan(p_plan text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.set_my_seller_plan(p_plan text) TO authenticated;
GRANT ALL ON FUNCTION public.set_my_seller_plan(p_plan text) TO service_role;

REVOKE ALL ON FUNCTION private.set_seller_enabled_on_payment_account() FROM PUBLIC;
GRANT ALL ON FUNCTION private.set_seller_enabled_on_payment_account() TO service_role;

GRANT ALL ON FUNCTION public.touch_user_profile() TO anon;
GRANT ALL ON FUNCTION public.touch_user_profile() TO authenticated;
GRANT ALL ON FUNCTION public.touch_user_profile() TO service_role;

GRANT ALL ON TABLE public.addresses TO anon;
GRANT ALL ON TABLE public.addresses TO authenticated;
GRANT ALL ON TABLE public.addresses TO service_role;

GRANT ALL ON TABLE public.app_fee_receipts TO anon;
GRANT ALL ON TABLE public.app_fee_receipts TO authenticated;
GRANT ALL ON TABLE public.app_fee_receipts TO service_role;

GRANT ALL ON TABLE public.cart_items TO anon;
GRANT ALL ON TABLE public.cart_items TO authenticated;
GRANT ALL ON TABLE public.cart_items TO service_role;

GRANT ALL ON TABLE public.carts TO anon;
GRANT ALL ON TABLE public.carts TO authenticated;
GRANT ALL ON TABLE public.carts TO service_role;

GRANT ALL ON TABLE public.classifieds TO anon;
GRANT ALL ON TABLE public.classifieds TO authenticated;
GRANT ALL ON TABLE public.classifieds TO service_role;

GRANT ALL ON TABLE public.materials TO anon;
GRANT ALL ON TABLE public.materials TO authenticated;
GRANT ALL ON TABLE public.materials TO service_role;

GRANT ALL ON TABLE public.news TO anon;
GRANT ALL ON TABLE public.news TO authenticated;
GRANT ALL ON TABLE public.news TO service_role;

GRANT ALL ON TABLE public.news_images TO anon;
GRANT ALL ON TABLE public.news_images TO authenticated;
GRANT ALL ON TABLE public.news_images TO service_role;

GRANT SELECT ON TABLE public.newsletter_campaigns TO authenticated;
GRANT ALL ON TABLE public.newsletter_campaigns TO service_role;

GRANT INSERT ON TABLE public.newsletter_subscribers TO anon;
GRANT SELECT,INSERT,DELETE ON TABLE public.newsletter_subscribers TO authenticated;
GRANT ALL ON TABLE public.newsletter_subscribers TO service_role;

GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.order_items TO anon;
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.order_items TO authenticated;
GRANT ALL ON TABLE public.order_items TO service_role;

GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.order_shipping TO anon;
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.order_shipping TO authenticated;
GRANT ALL ON TABLE public.order_shipping TO service_role;

GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.orders TO anon;
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.orders TO authenticated;
GRANT ALL ON TABLE public.orders TO service_role;

GRANT UPDATE(shipping_address_id) ON TABLE public.orders TO authenticated;

GRANT UPDATE(billing_address_id) ON TABLE public.orders TO authenticated;

GRANT ALL ON TABLE public.payment_accounts TO anon;
GRANT ALL ON TABLE public.payment_accounts TO authenticated;
GRANT ALL ON TABLE public.payment_accounts TO service_role;

GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.payment_splits TO anon;
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.payment_splits TO authenticated;
GRANT ALL ON TABLE public.payment_splits TO service_role;

GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.payments TO anon;
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.payments TO authenticated;
GRANT ALL ON TABLE public.payments TO service_role;

GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.payouts TO anon;
GRANT SELECT,REFERENCES,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.payouts TO authenticated;
GRANT ALL ON TABLE public.payouts TO service_role;

GRANT ALL ON TABLE public.plaster_service_cart_items TO anon;
GRANT ALL ON TABLE public.plaster_service_cart_items TO authenticated;
GRANT ALL ON TABLE public.plaster_service_cart_items TO service_role;

GRANT ALL ON TABLE public.plaster_service_order_items TO anon;
GRANT ALL ON TABLE public.plaster_service_order_items TO authenticated;
GRANT ALL ON TABLE public.plaster_service_order_items TO service_role;

GRANT ALL ON TABLE public.plaster_service_products TO anon;
GRANT ALL ON TABLE public.plaster_service_products TO authenticated;
GRANT ALL ON TABLE public.plaster_service_products TO service_role;

GRANT ALL ON TABLE public.product_images TO anon;
GRANT ALL ON TABLE public.product_images TO authenticated;
GRANT ALL ON TABLE public.product_images TO service_role;

GRANT ALL ON TABLE public.product_prices TO anon;
GRANT ALL ON TABLE public.product_prices TO authenticated;
GRANT ALL ON TABLE public.product_prices TO service_role;

GRANT ALL ON TABLE public.product_shipping_methods TO anon;
GRANT ALL ON TABLE public.product_shipping_methods TO authenticated;
GRANT ALL ON TABLE public.product_shipping_methods TO service_role;

GRANT ALL ON TABLE public.products TO anon;
GRANT ALL ON TABLE public.products TO authenticated;
GRANT ALL ON TABLE public.products TO service_role;

GRANT ALL ON TABLE public.prosthesis_products TO anon;
GRANT ALL ON TABLE public.prosthesis_products TO authenticated;
GRANT ALL ON TABLE public.prosthesis_products TO service_role;

GRANT ALL ON TABLE public.provinces TO anon;
GRANT ALL ON TABLE public.provinces TO authenticated;
GRANT ALL ON TABLE public.provinces TO service_role;

GRANT ALL ON TABLE public.public_user_profiles TO service_role;
GRANT SELECT ON TABLE public.public_user_profiles TO anon;
GRANT SELECT ON TABLE public.public_user_profiles TO authenticated;

GRANT ALL ON TABLE public.refunds TO anon;
GRANT ALL ON TABLE public.refunds TO authenticated;
GRANT ALL ON TABLE public.refunds TO service_role;

GRANT ALL ON TABLE public.rental_cart_items TO anon;
GRANT ALL ON TABLE public.rental_cart_items TO authenticated;
GRANT ALL ON TABLE public.rental_cart_items TO service_role;

GRANT ALL ON TABLE public.rental_order_items TO anon;
GRANT ALL ON TABLE public.rental_order_items TO authenticated;
GRANT ALL ON TABLE public.rental_order_items TO service_role;

GRANT ALL ON TABLE public.rental_pricing TO anon;
GRANT ALL ON TABLE public.rental_pricing TO authenticated;
GRANT ALL ON TABLE public.rental_pricing TO service_role;

GRANT ALL ON TABLE public.rental_products TO anon;
GRANT ALL ON TABLE public.rental_products TO authenticated;
GRANT ALL ON TABLE public.rental_products TO service_role;

GRANT ALL ON TABLE public.seller_ratings TO anon;
GRANT ALL ON TABLE public.seller_ratings TO authenticated;
GRANT ALL ON TABLE public.seller_ratings TO service_role;

GRANT ALL ON TABLE public.shipments TO anon;
GRANT ALL ON TABLE public.shipments TO authenticated;
GRANT ALL ON TABLE public.shipments TO service_role;

GRANT ALL ON TABLE public.shipping_methods TO anon;
GRANT ALL ON TABLE public.shipping_methods TO authenticated;
GRANT ALL ON TABLE public.shipping_methods TO service_role;

GRANT ALL ON TABLE public.shipping_rates TO anon;
GRANT ALL ON TABLE public.shipping_rates TO authenticated;
GRANT ALL ON TABLE public.shipping_rates TO service_role;

GRANT ALL ON TABLE public.shipping_zones TO anon;
GRANT ALL ON TABLE public.shipping_zones TO authenticated;
GRANT ALL ON TABLE public.shipping_zones TO service_role;

GRANT ALL ON TABLE public.simple_material_products TO anon;
GRANT ALL ON TABLE public.simple_material_products TO authenticated;
GRANT ALL ON TABLE public.simple_material_products TO service_role;

GRANT ALL ON TABLE public.supply_products TO anon;
GRANT ALL ON TABLE public.supply_products TO authenticated;
GRANT ALL ON TABLE public.supply_products TO service_role;

GRANT ALL ON TABLE public.teeth TO anon;
GRANT ALL ON TABLE public.teeth TO authenticated;
GRANT ALL ON TABLE public.teeth TO service_role;

GRANT ALL ON TABLE public.tooth_groups TO anon;
GRANT ALL ON TABLE public.tooth_groups TO authenticated;
GRANT ALL ON TABLE public.tooth_groups TO service_role;

GRANT ALL ON TABLE public.user_admins TO anon;
GRANT ALL ON TABLE public.user_admins TO authenticated;
GRANT ALL ON TABLE public.user_admins TO service_role;

GRANT ALL ON TABLE public.user_buyers TO anon;
GRANT ALL ON TABLE public.user_buyers TO authenticated;
GRANT ALL ON TABLE public.user_buyers TO service_role;

GRANT ALL ON TABLE public.user_profiles TO anon;
GRANT ALL ON TABLE public.user_profiles TO authenticated;
GRANT ALL ON TABLE public.user_profiles TO service_role;

GRANT ALL ON TABLE public.user_roles TO anon;
GRANT ALL ON TABLE public.user_roles TO authenticated;
GRANT ALL ON TABLE public.user_roles TO service_role;

GRANT ALL ON TABLE public.user_sellers TO anon;
GRANT ALL ON TABLE public.user_sellers TO authenticated;
GRANT ALL ON TABLE public.user_sellers TO service_role;

GRANT SELECT,INSERT,REFERENCES,DELETE,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.users TO anon;
GRANT SELECT,INSERT,REFERENCES,DELETE,TRIGGER,TRUNCATE,MAINTAIN ON TABLE public.users TO authenticated;
GRANT ALL ON TABLE public.users TO service_role;

GRANT UPDATE(first_name) ON TABLE public.users TO authenticated;

GRANT UPDATE(last_name) ON TABLE public.users TO authenticated;

GRANT UPDATE(is_active) ON TABLE public.users TO authenticated;

GRANT UPDATE(phone) ON TABLE public.users TO authenticated;

GRANT ALL ON TABLE public.work_type_tooth_group_combinations TO anon;
GRANT ALL ON TABLE public.work_type_tooth_group_combinations TO authenticated;
GRANT ALL ON TABLE public.work_type_tooth_group_combinations TO service_role;

GRANT ALL ON TABLE public.work_types TO anon;
GRANT ALL ON TABLE public.work_types TO authenticated;
GRANT ALL ON TABLE public.work_types TO service_role;
