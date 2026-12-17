-- Newsletter sending.
-- 1) newsletter_subscribers.unsubscribe_token: secret per subscriber, used in the "unsubscribe" link of every email,
--    so nobody can remove someone else's email.
-- 2) newsletter_campaigns: history of what was sent, when and to how many people. Written only by the
--    send-newsletter Edge Function (service role); admins can read it.
-- 3) newsletter_unsubscribe(token): public, because people click the link without being logged in.

ALTER TABLE public.newsletter_subscribers ADD COLUMN IF NOT EXISTS unsubscribe_token uuid DEFAULT gen_random_uuid() NOT NULL;

DO $do$ BEGIN
ALTER TABLE ONLY public.newsletter_subscribers
    ADD CONSTRAINT newsletter_subscribers_unsubscribe_token_key UNIQUE (unsubscribe_token);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

CREATE TABLE IF NOT EXISTS public.newsletter_campaigns (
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

DO $do$ BEGIN
ALTER TABLE ONLY public.newsletter_campaigns
    ADD CONSTRAINT newsletter_campaigns_pkey PRIMARY KEY (id);
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.newsletter_campaigns
    ADD CONSTRAINT newsletter_campaigns_news_id_fkey FOREIGN KEY (news_id) REFERENCES public.news(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

DO $do$ BEGIN
ALTER TABLE ONLY public.newsletter_campaigns
    ADD CONSTRAINT newsletter_campaigns_sent_by_fkey FOREIGN KEY (sent_by) REFERENCES public.users(id) ON DELETE SET NULL;
EXCEPTION WHEN duplicate_object OR duplicate_table OR invalid_table_definition THEN NULL; END $do$;

ALTER TABLE public.newsletter_campaigns ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Admins can read newsletter campaigns" ON public.newsletter_campaigns;
CREATE POLICY "Admins can read newsletter campaigns" ON public.newsletter_campaigns FOR SELECT TO authenticated USING (private.is_admin(auth.uid()));

REVOKE ALL ON TABLE public.newsletter_campaigns FROM anon, authenticated;
GRANT SELECT ON TABLE public.newsletter_campaigns TO authenticated;
GRANT ALL ON TABLE public.newsletter_campaigns TO service_role;

CREATE OR REPLACE FUNCTION private.newsletter_unsubscribe(p_token uuid) RETURNS boolean
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'public'
    AS $$
BEGIN
  IF p_token IS NULL THEN
    RETURN false;
  END IF;

  DELETE FROM public.newsletter_subscribers WHERE unsubscribe_token = p_token;
  RETURN FOUND;
END $$;

CREATE OR REPLACE FUNCTION public.newsletter_unsubscribe(p_token uuid) RETURNS boolean
    LANGUAGE sql
    SECURITY INVOKER
    SET search_path TO ''
    AS $$ select private.newsletter_unsubscribe(p_token) $$;

REVOKE ALL ON FUNCTION private.newsletter_unsubscribe(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION private.newsletter_unsubscribe(uuid) TO anon, authenticated;
REVOKE ALL ON FUNCTION public.newsletter_unsubscribe(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.newsletter_unsubscribe(uuid) TO anon, authenticated;
