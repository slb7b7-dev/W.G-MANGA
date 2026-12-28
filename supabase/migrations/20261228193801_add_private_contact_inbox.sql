-- Private contact inbox. Messages can be submitted by visitors but only admins can read them.
CREATE TABLE IF NOT EXISTS public.contact_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  email text NOT NULL,
  message text NOT NULL,
  status text NOT NULL DEFAULT 'open',
  created_at timestamptz NOT NULL DEFAULT now(),
  handled_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  resolved_at timestamptz,
  CONSTRAINT contact_name_check CHECK (char_length(name) BETWEEN 2 AND 80),
  CONSTRAINT contact_email_check CHECK (char_length(email) <= 254 AND email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'),
  CONSTRAINT contact_message_check CHECK (char_length(message) BETWEEN 10 AND 4000),
  CONSTRAINT contact_status_check CHECK (status IN ('open','reviewing','resolved','spam'))
);
CREATE INDEX IF NOT EXISTS contact_messages_status_created_idx ON public.contact_messages (status, created_at DESC);
CREATE INDEX IF NOT EXISTS contact_messages_email_created_idx ON public.contact_messages (lower(email), created_at DESC);
ALTER TABLE public.contact_messages ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS contact_messages_public_insert ON public.contact_messages;
CREATE POLICY contact_messages_public_insert ON public.contact_messages FOR INSERT TO anon, authenticated
WITH CHECK (status = 'open' AND handled_by IS NULL AND resolved_at IS NULL);
DROP POLICY IF EXISTS contact_messages_admin_read ON public.contact_messages;
CREATE POLICY contact_messages_admin_read ON public.contact_messages FOR SELECT TO authenticated
USING ((select public.is_admin()));
DROP POLICY IF EXISTS contact_messages_admin_update ON public.contact_messages;
CREATE POLICY contact_messages_admin_update ON public.contact_messages FOR UPDATE TO authenticated
USING ((select public.is_admin())) WITH CHECK ((select public.is_admin()));
GRANT INSERT ON public.contact_messages TO anon, authenticated;
GRANT SELECT, UPDATE ON public.contact_messages TO authenticated;

CREATE OR REPLACE FUNCTION private.enforce_contact_rate_limit()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $$
DECLARE recent_count integer;
BEGIN
  SELECT count(*) INTO recent_count FROM public.contact_messages
  WHERE lower(email) = lower(new.email) AND created_at > now() - interval '1 hour';
  IF recent_count >= 3 THEN
    RAISE EXCEPTION 'contact rate limit exceeded; try again later' USING errcode = '42900';
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION private.enforce_contact_rate_limit() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.enforce_contact_rate_limit() TO anon, authenticated;
DROP TRIGGER IF EXISTS contact_messages_rate_limit ON public.contact_messages;
CREATE TRIGGER contact_messages_rate_limit BEFORE INSERT ON public.contact_messages
FOR EACH ROW EXECUTE FUNCTION private.enforce_contact_rate_limit();
