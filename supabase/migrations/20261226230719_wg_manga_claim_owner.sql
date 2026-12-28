-- First confirmed user may claim the single initial site-owner record.
CREATE OR REPLACE FUNCTION public.claim_site_owner()
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $$
DECLARE
  uid uuid := auth.uid();
  confirmed timestamptz;
BEGIN
  IF uid IS NULL THEN
    RAISE EXCEPTION 'not authenticated' USING errcode = '42501';
  END IF;

  SELECT u.email_confirmed_at INTO confirmed
  FROM auth.users u
  WHERE u.id = uid;

  IF confirmed IS NULL THEN
    RAISE EXCEPTION 'email not confirmed' USING errcode = '42501';
  END IF;

  PERFORM pg_advisory_xact_lock(hashtext('wg_manga_claim_owner'));

  IF EXISTS (SELECT 1 FROM public.admins) THEN
    RETURN false;
  END IF;

  INSERT INTO public.admins (user_id) VALUES (uid);
  RETURN true;
END;
$$;

REVOKE ALL ON FUNCTION public.claim_site_owner() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.claim_site_owner() TO authenticated;
