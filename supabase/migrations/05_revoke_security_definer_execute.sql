-- Revoke EXECUTE on service-only SECURITY DEFINER RPCs from PUBLIC, anon and authenticated.
-- Postgres grants EXECUTE to PUBLIC on every new function, so the GRANT ... TO service_role
-- statements in 02/03/04 never removed access for anon/authenticated.
-- Reported privately on 27 Dec 2026 (14 functions).
--
-- Every caller of these RPCs uses the service role:
--   * checkout, order-confirmation, contact-confirmation edge functions
--   * /api/lomi webhook
--   * /api/admin (admin panel, moved off the browser anon client in the same change)
-- so revoking anon/authenticated does not break checkout, webhooks, emails or the admin panel.
--
-- Apply AFTER the app deploy that ships /api/admin, otherwise the old admin page
-- (which called these RPCs from the browser with the anon key) stops loading orders.

REVOKE EXECUTE ON FUNCTION public.get_admin_orders() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.search_admin_orders(TEXT) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_customer_for_resend(UUID, TEXT, TEXT, TEXT) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.export_admin_orders_csv() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.verify_staff_pin(TEXT) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.record_order_payment(TEXT, TEXT, NUMERIC, TEXT, JSONB) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_order_lomi_session(UUID, TEXT, TEXT, JSONB) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.create_order(UUID, NUMERIC, TEXT, NUMERIC, NUMERIC, NUMERIC, JSONB) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.create_order_item(UUID, TEXT, TEXT, INTEGER, NUMERIC, NUMERIC, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.upsert_customer(TEXT, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.get_order_for_email_dispatch(UUID) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_email_dispatch_status(UUID, TEXT, TEXT, INTEGER) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.reset_email_dispatch_status(UUID) FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.update_contact_inquiry_email_dispatch_status(UUID, TEXT, TEXT, INTEGER) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.get_admin_orders() TO service_role;
GRANT EXECUTE ON FUNCTION public.search_admin_orders(TEXT) TO service_role;
GRANT EXECUTE ON FUNCTION public.update_customer_for_resend(UUID, TEXT, TEXT, TEXT) TO service_role;
GRANT EXECUTE ON FUNCTION public.export_admin_orders_csv() TO service_role;
GRANT EXECUTE ON FUNCTION public.verify_staff_pin(TEXT) TO service_role;
GRANT EXECUTE ON FUNCTION public.record_order_payment(TEXT, TEXT, NUMERIC, TEXT, JSONB) TO service_role;
GRANT EXECUTE ON FUNCTION public.update_order_lomi_session(UUID, TEXT, TEXT, JSONB) TO service_role;
GRANT EXECUTE ON FUNCTION public.create_order(UUID, NUMERIC, TEXT, NUMERIC, NUMERIC, NUMERIC, JSONB) TO service_role;
GRANT EXECUTE ON FUNCTION public.create_order_item(UUID, TEXT, TEXT, INTEGER, NUMERIC, NUMERIC, TEXT, TEXT, TEXT, TEXT) TO service_role;
GRANT EXECUTE ON FUNCTION public.upsert_customer(TEXT, TEXT, TEXT, TEXT, TEXT) TO service_role;
GRANT EXECUTE ON FUNCTION public.get_order_for_email_dispatch(UUID) TO service_role;
GRANT EXECUTE ON FUNCTION public.update_email_dispatch_status(UUID, TEXT, TEXT, INTEGER) TO service_role;
GRANT EXECUTE ON FUNCTION public.reset_email_dispatch_status(UUID) TO service_role;
GRANT EXECUTE ON FUNCTION public.update_contact_inquiry_email_dispatch_status(UUID, TEXT, TEXT, INTEGER) TO service_role;

-- Pin search_path on every SECURITY DEFINER function (already '' in the repo; idempotent).
ALTER FUNCTION public.get_admin_orders() SET search_path = '';
ALTER FUNCTION public.search_admin_orders(TEXT) SET search_path = '';
ALTER FUNCTION public.update_customer_for_resend(UUID, TEXT, TEXT, TEXT) SET search_path = '';
ALTER FUNCTION public.export_admin_orders_csv() SET search_path = '';
ALTER FUNCTION public.verify_staff_pin(TEXT) SET search_path = '';
ALTER FUNCTION public.record_order_payment(TEXT, TEXT, NUMERIC, TEXT, JSONB) SET search_path = '';
ALTER FUNCTION public.update_order_lomi_session(UUID, TEXT, TEXT, JSONB) SET search_path = '';
ALTER FUNCTION public.create_order(UUID, NUMERIC, TEXT, NUMERIC, NUMERIC, NUMERIC, JSONB) SET search_path = '';
ALTER FUNCTION public.create_order_item(UUID, TEXT, TEXT, INTEGER, NUMERIC, NUMERIC, TEXT, TEXT, TEXT, TEXT) SET search_path = '';
ALTER FUNCTION public.upsert_customer(TEXT, TEXT, TEXT, TEXT, TEXT) SET search_path = '';
ALTER FUNCTION public.get_order_for_email_dispatch(UUID) SET search_path = '';
ALTER FUNCTION public.update_email_dispatch_status(UUID, TEXT, TEXT, INTEGER) SET search_path = '';
ALTER FUNCTION public.reset_email_dispatch_status(UUID) SET search_path = '';
ALTER FUNCTION public.update_contact_inquiry_email_dispatch_status(UUID, TEXT, TEXT, INTEGER) SET search_path = '';

-- Stop future functions in public from being executable by PUBLIC/anon/authenticated by default.
-- Global (not IN SCHEMA): a schema-scoped default cannot remove the built-in PUBLIC grant.
ALTER DEFAULT PRIVILEGES FOR ROLE postgres REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT EXECUTE ON FUNCTIONS TO service_role;
