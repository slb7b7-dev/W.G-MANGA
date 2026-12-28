-- W.G MANGA: secure helper functions and optimize RLS policy execution.

CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC;
GRANT USAGE ON SCHEMA private TO anon, authenticated;

CREATE OR REPLACE FUNCTION private.is_admin()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $$ SELECT EXISTS (SELECT 1 FROM public.admins a WHERE a.user_id = auth.uid()); $$;

CREATE OR REPLACE FUNCTION private.site_has_owner()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $$ SELECT EXISTS (SELECT 1 FROM public.admins); $$;

CREATE OR REPLACE FUNCTION private.popular_manga(lim integer DEFAULT 10)
RETURNS TABLE(manga_id uuid, reads bigint)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $$
  SELECT e.manga_id, count(*)::bigint AS reads
  FROM public.events e JOIN public.manga m ON m.id = e.manga_id
  WHERE e.event_type = 'read' AND m.published AND e.created_at > now() - interval '30 days'
  GROUP BY e.manga_id ORDER BY reads DESC
  LIMIT least(greatest(lim, 1), 50);
$$;

CREATE OR REPLACE FUNCTION private.get_admin_stats(days integer DEFAULT 30)
RETURNS json LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $$
DECLARE d int := least(greatest(days, 1), 365); result json;
BEGIN
  IF NOT private.is_admin() THEN RAISE EXCEPTION 'forbidden' USING errcode = '42501'; END IF;
  SELECT json_build_object(
    'total_visits', (SELECT count(*) FROM public.events WHERE event_type = 'visit'),
    'total_reads', (SELECT count(*) FROM public.events WHERE event_type = 'read'),
    'period_visits', (SELECT count(*) FROM public.events WHERE event_type = 'visit' AND created_at > now() - make_interval(days => d)),
    'period_reads', (SELECT count(*) FROM public.events WHERE event_type = 'read' AND created_at > now() - make_interval(days => d)),
    'manga_count', (SELECT count(*) FROM public.manga),
    'chapter_count', (SELECT count(*) FROM public.chapters),
    'daily', coalesce((SELECT json_agg(x ORDER BY x.day) FROM (
      SELECT gs::date AS day,
        (SELECT count(*) FROM public.events e WHERE e.event_type = 'visit' AND e.created_at >= gs AND e.created_at < gs + interval '1 day') AS visits,
        (SELECT count(*) FROM public.events e WHERE e.event_type = 'read' AND e.created_at >= gs AND e.created_at < gs + interval '1 day') AS reads
      FROM generate_series(date_trunc('day', now()) - make_interval(days => d - 1), date_trunc('day', now()), interval '1 day') gs
    ) x), '[]'::json),
    'top_manga', coalesce((SELECT json_agg(t) FROM (
      SELECT m.id, m.title_ar, m.title_en, count(e.id) AS reads
      FROM public.events e JOIN public.manga m ON m.id = e.manga_id
      WHERE e.event_type = 'read' AND e.created_at > now() - make_interval(days => d)
      GROUP BY m.id ORDER BY reads DESC LIMIT 10
    ) t), '[]'::json)
  ) INTO result;
  RETURN result;
END;
$$;

CREATE OR REPLACE FUNCTION private.claim_site_owner()
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $$
DECLARE uid uuid := auth.uid(); confirmed timestamptz;
BEGIN
  IF uid IS NULL THEN RAISE EXCEPTION 'not authenticated' USING errcode = '42501'; END IF;
  SELECT u.email_confirmed_at INTO confirmed FROM auth.users u WHERE u.id = uid;
  IF confirmed IS NULL THEN RAISE EXCEPTION 'email not confirmed' USING errcode = '42501'; END IF;
  PERFORM pg_advisory_xact_lock(hashtext('wg_manga_claim_owner'));
  IF EXISTS (SELECT 1 FROM public.admins) THEN RETURN false; END IF;
  INSERT INTO public.admins (user_id) VALUES (uid);
  RETURN true;
END;
$$;

REVOKE ALL ON FUNCTION private.is_admin() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.site_has_owner() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.popular_manga(integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.get_admin_stats(integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION private.claim_site_owner() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.is_admin() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION private.site_has_owner() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION private.popular_manga(integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION private.get_admin_stats(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION private.claim_site_owner() TO authenticated;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path TO ''
AS $$ SELECT private.is_admin(); $$;
CREATE OR REPLACE FUNCTION public.site_has_owner()
RETURNS boolean LANGUAGE sql STABLE SECURITY INVOKER SET search_path TO ''
AS $$ SELECT private.site_has_owner(); $$;
CREATE OR REPLACE FUNCTION public.popular_manga(lim integer DEFAULT 10)
RETURNS TABLE(manga_id uuid, reads bigint)
LANGUAGE sql STABLE SECURITY INVOKER SET search_path TO ''
AS $$ SELECT * FROM private.popular_manga(lim); $$;
CREATE OR REPLACE FUNCTION public.get_admin_stats(days integer DEFAULT 30)
RETURNS json LANGUAGE sql STABLE SECURITY INVOKER SET search_path TO ''
AS $$ SELECT private.get_admin_stats(days); $$;
CREATE OR REPLACE FUNCTION public.claim_site_owner()
RETURNS boolean LANGUAGE sql SECURITY INVOKER SET search_path TO ''
AS $$ SELECT private.claim_site_owner(); $$;

REVOKE ALL ON FUNCTION public.is_admin() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.site_has_owner() FROM PUBLIC;
REVOKE ALL ON FUNCTION public.popular_manga(integer) FROM PUBLIC;
REVOKE ALL ON FUNCTION public.get_admin_stats(integer) FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.claim_site_owner() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.is_admin() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.site_has_owner() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.popular_manga(integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_admin_stats(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.claim_site_owner() TO authenticated;

-- Use initplan-friendly auth.uid() calls in owner policies.
DROP POLICY IF EXISTS admins_read_self ON public.admins;
CREATE POLICY admins_read_self ON public.admins FOR SELECT TO authenticated USING (user_id = (select auth.uid()));
DROP POLICY IF EXISTS favorites_delete_own ON public.favorites;
CREATE POLICY favorites_delete_own ON public.favorites FOR DELETE TO authenticated USING (user_id = (select auth.uid()));
DROP POLICY IF EXISTS favorites_insert_own ON public.favorites;
CREATE POLICY favorites_insert_own ON public.favorites FOR INSERT TO authenticated
WITH CHECK (user_id = (select auth.uid()) AND EXISTS (SELECT 1 FROM public.manga m WHERE m.id = favorites.manga_id AND m.published));
DROP POLICY IF EXISTS favorites_select_own ON public.favorites;
CREATE POLICY favorites_select_own ON public.favorites FOR SELECT TO authenticated USING (user_id = (select auth.uid()));
DROP POLICY IF EXISTS history_delete_own ON public.reading_history;
CREATE POLICY history_delete_own ON public.reading_history FOR DELETE TO authenticated USING (user_id = (select auth.uid()));
DROP POLICY IF EXISTS history_insert_own ON public.reading_history;
CREATE POLICY history_insert_own ON public.reading_history FOR INSERT TO authenticated WITH CHECK (
  user_id = (select auth.uid()) AND EXISTS (
    SELECT 1 FROM public.chapters c JOIN public.manga m ON m.id = c.manga_id
    WHERE c.id = reading_history.chapter_id AND c.manga_id = reading_history.manga_id AND c.published AND m.published
  )
);
DROP POLICY IF EXISTS history_select_own ON public.reading_history;
CREATE POLICY history_select_own ON public.reading_history FOR SELECT TO authenticated USING (user_id = (select auth.uid()));
DROP POLICY IF EXISTS history_update_own ON public.reading_history;
CREATE POLICY history_update_own ON public.reading_history FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (
  user_id = (select auth.uid()) AND EXISTS (
    SELECT 1 FROM public.chapters c JOIN public.manga m ON m.id = c.manga_id
    WHERE c.id = reading_history.chapter_id AND c.manga_id = reading_history.manga_id AND c.published AND m.published
  )
);

-- Remove redundant permissive policies and combine comment-owner/admin updates.
DROP POLICY IF EXISTS profiles_admin_all ON public.profiles;
DROP POLICY IF EXISTS comments_admin_update ON public.comments;
DROP POLICY IF EXISTS comments_update_own_pending ON public.comments;
CREATE POLICY comments_update_own_or_admin ON public.comments FOR UPDATE TO authenticated
USING ((user_id = (select auth.uid()) AND status = 'pending') OR (select public.is_admin()))
WITH CHECK ((user_id = (select auth.uid()) AND status = 'pending') OR (select public.is_admin()));
