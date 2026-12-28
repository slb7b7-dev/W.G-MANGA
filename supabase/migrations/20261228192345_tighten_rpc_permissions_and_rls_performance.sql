-- Restrict sensitive RPC entry points to their intended roles.
REVOKE ALL ON FUNCTION public.claim_site_owner() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.claim_site_owner() TO authenticated;
REVOKE ALL ON FUNCTION public.get_admin_stats(integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_admin_stats(integer) TO authenticated;
REVOKE ALL ON FUNCTION public.is_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin() TO anon, authenticated;
REVOKE ALL ON FUNCTION public.popular_manga(integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.popular_manga(integer) TO anon, authenticated;
REVOKE ALL ON FUNCTION public.site_has_owner() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.site_has_owner() TO anon, authenticated;
