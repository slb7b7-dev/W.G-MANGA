-- W.G MANGA: authenticated accounts, synchronized library and community features.
-- Apply after the core W.G MANGA schema has been installed.

GRANT EXECUTE ON FUNCTION public.is_admin() TO anon, authenticated;

CREATE TABLE IF NOT EXISTS public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username text NOT NULL UNIQUE,
  display_name text NOT NULL DEFAULT 'قارئ',
  avatar_url text,
  bio text NOT NULL DEFAULT '',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT profiles_username_check CHECK (username ~ '^[A-Za-z0-9_]{3,24}$'),
  CONSTRAINT profiles_display_name_check CHECK (char_length(display_name) BETWEEN 1 AND 40),
  CONSTRAINT profiles_bio_check CHECK (char_length(bio) <= 300)
);
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS profiles_read_public ON public.profiles;
CREATE POLICY profiles_read_public ON public.profiles FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS profiles_insert_self ON public.profiles;
CREATE POLICY profiles_insert_self ON public.profiles FOR INSERT TO authenticated WITH CHECK (id = (select auth.uid()));
DROP POLICY IF EXISTS profiles_update_self ON public.profiles;
CREATE POLICY profiles_update_self ON public.profiles FOR UPDATE TO authenticated USING (id = (select auth.uid())) WITH CHECK (id = (select auth.uid()));
DROP POLICY IF EXISTS profiles_admin_all ON public.profiles;
CREATE POLICY profiles_admin_all ON public.profiles FOR ALL TO authenticated USING ((select public.is_admin())) WITH CHECK ((select public.is_admin()));
GRANT SELECT ON public.profiles TO anon, authenticated;
GRANT INSERT, UPDATE ON public.profiles TO authenticated;

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE base_name text;
BEGIN
  base_name := COALESCE(NULLIF(new.raw_user_meta_data->>'username',''), 'reader_' || substr(new.id::text,1,8));
  INSERT INTO public.profiles (id, username, display_name)
  VALUES (new.id, base_name, COALESCE(NULLIF(new.raw_user_meta_data->>'display_name',''), NULLIF(split_part(COALESCE(new.email,''),'@',1),''), 'قارئ'))
  ON CONFLICT (id) DO NOTHING;
  RETURN new;
END;
$$;
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
DROP TRIGGER IF EXISTS on_auth_user_created_profile ON auth.users;
CREATE TRIGGER on_auth_user_created_profile AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

CREATE TABLE IF NOT EXISTS public.user_library (
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  manga_slug text NOT NULL,
  item_type text NOT NULL,
  chapter_slug text,
  page_number integer NOT NULL DEFAULT 1,
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, manga_slug, item_type),
  CONSTRAINT user_library_type_check CHECK (item_type IN ('favorite','history')),
  CONSTRAINT user_library_page_check CHECK (page_number BETWEEN 1 AND 1000),
  CONSTRAINT user_library_slug_check CHECK (char_length(manga_slug) BETWEEN 1 AND 100)
);
CREATE INDEX IF NOT EXISTS user_library_user_updated_idx ON public.user_library (user_id, updated_at DESC);
ALTER TABLE public.user_library ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS user_library_own ON public.user_library;
CREATE POLICY user_library_own ON public.user_library FOR ALL TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));
GRANT SELECT, INSERT, UPDATE, DELETE ON public.user_library TO authenticated;

CREATE TABLE IF NOT EXISTS public.comments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  manga_slug text NOT NULL,
  chapter_slug text,
  body text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT comments_body_check CHECK (char_length(body) BETWEEN 1 AND 2000),
  CONSTRAINT comments_status_check CHECK (status IN ('pending','approved','rejected'))
);
CREATE INDEX IF NOT EXISTS comments_manga_created_idx ON public.comments (manga_slug, created_at DESC);
CREATE INDEX IF NOT EXISTS comments_user_created_idx ON public.comments (user_id, created_at DESC);
ALTER TABLE public.comments ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS comments_read_public ON public.comments;
CREATE POLICY comments_read_public ON public.comments FOR SELECT TO anon, authenticated USING (status = 'approved' OR user_id = (select auth.uid()) OR (select public.is_admin()));
DROP POLICY IF EXISTS comments_insert_own ON public.comments;
CREATE POLICY comments_insert_own ON public.comments FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()) AND status = 'pending');
DROP POLICY IF EXISTS comments_update_own_pending ON public.comments;
CREATE POLICY comments_update_own_pending ON public.comments FOR UPDATE TO authenticated USING (user_id = (select auth.uid()) AND status = 'pending') WITH CHECK (user_id = (select auth.uid()) AND status = 'pending');
DROP POLICY IF EXISTS comments_delete_own ON public.comments;
CREATE POLICY comments_delete_own ON public.comments FOR DELETE TO authenticated USING (user_id = (select auth.uid()) OR (select public.is_admin()));
DROP POLICY IF EXISTS comments_admin_update ON public.comments;
CREATE POLICY comments_admin_update ON public.comments FOR UPDATE TO authenticated USING ((select public.is_admin())) WITH CHECK ((select public.is_admin()));
GRANT SELECT ON public.comments TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.comments TO authenticated;

CREATE TABLE IF NOT EXISTS public.chat_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  body text NOT NULL,
  status text NOT NULL DEFAULT 'visible',
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chat_messages_body_check CHECK (char_length(body) BETWEEN 1 AND 1000),
  CONSTRAINT chat_messages_status_check CHECK (status IN ('visible','hidden'))
);
CREATE INDEX IF NOT EXISTS chat_messages_created_idx ON public.chat_messages (created_at DESC);
ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS chat_messages_read_visible ON public.chat_messages;
CREATE POLICY chat_messages_read_visible ON public.chat_messages FOR SELECT TO anon, authenticated USING (status = 'visible' OR user_id = (select auth.uid()) OR (select public.is_admin()));
DROP POLICY IF EXISTS chat_messages_insert_own ON public.chat_messages;
CREATE POLICY chat_messages_insert_own ON public.chat_messages FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()) AND status = 'visible');
DROP POLICY IF EXISTS chat_messages_delete_own ON public.chat_messages;
CREATE POLICY chat_messages_delete_own ON public.chat_messages FOR DELETE TO authenticated USING (user_id = (select auth.uid()) OR (select public.is_admin()));
DROP POLICY IF EXISTS chat_messages_admin_update ON public.chat_messages;
CREATE POLICY chat_messages_admin_update ON public.chat_messages FOR UPDATE TO authenticated USING ((select public.is_admin())) WITH CHECK ((select public.is_admin()));
GRANT SELECT ON public.chat_messages TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.chat_messages TO authenticated;

CREATE TABLE IF NOT EXISTS public.notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title text NOT NULL,
  body text NOT NULL DEFAULT '',
  href text,
  read_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT notifications_title_check CHECK (char_length(title) BETWEEN 1 AND 120),
  CONSTRAINT notifications_body_check CHECK (char_length(body) <= 1000),
  CONSTRAINT notifications_href_check CHECK (href IS NULL OR (href LIKE '/%' AND char_length(href) <= 300))
);
CREATE INDEX IF NOT EXISTS notifications_user_created_idx ON public.notifications (user_id, created_at DESC);
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS notifications_read_own ON public.notifications;
CREATE POLICY notifications_read_own ON public.notifications FOR SELECT TO authenticated USING (user_id = (select auth.uid()) OR (select public.is_admin()));
DROP POLICY IF EXISTS notifications_update_own ON public.notifications;
CREATE POLICY notifications_update_own ON public.notifications FOR UPDATE TO authenticated USING (user_id = (select auth.uid()) OR (select public.is_admin())) WITH CHECK (user_id = (select auth.uid()) OR (select public.is_admin()));
DROP POLICY IF EXISTS notifications_admin_insert ON public.notifications;
CREATE POLICY notifications_admin_insert ON public.notifications FOR INSERT TO authenticated WITH CHECK ((select public.is_admin()));
GRANT SELECT, UPDATE, INSERT ON public.notifications TO authenticated;

CREATE TABLE IF NOT EXISTS public.reports (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  target_type text NOT NULL,
  target_id text NOT NULL,
  reason text NOT NULL,
  details text NOT NULL DEFAULT '',
  status text NOT NULL DEFAULT 'open',
  created_at timestamptz NOT NULL DEFAULT now(),
  resolved_at timestamptz,
  CONSTRAINT reports_type_check CHECK (target_type IN ('manga','chapter','comment','chat','user')),
  CONSTRAINT reports_reason_check CHECK (char_length(reason) BETWEEN 2 AND 120),
  CONSTRAINT reports_details_check CHECK (char_length(details) <= 1000),
  CONSTRAINT reports_status_check CHECK (status IN ('open','reviewing','resolved','dismissed'))
);
CREATE INDEX IF NOT EXISTS reports_status_created_idx ON public.reports (status, created_at DESC);
ALTER TABLE public.reports ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS reports_insert_own ON public.reports;
CREATE POLICY reports_insert_own ON public.reports FOR INSERT TO authenticated WITH CHECK (reporter_id = (select auth.uid()) AND status = 'open');
DROP POLICY IF EXISTS reports_read_own_or_admin ON public.reports;
CREATE POLICY reports_read_own_or_admin ON public.reports FOR SELECT TO authenticated USING (reporter_id = (select auth.uid()) OR (select public.is_admin()));
DROP POLICY IF EXISTS reports_admin_update ON public.reports;
CREATE POLICY reports_admin_update ON public.reports FOR UPDATE TO authenticated USING ((select public.is_admin())) WITH CHECK ((select public.is_admin()));
GRANT SELECT, INSERT, UPDATE ON public.reports TO authenticated;

CREATE TABLE IF NOT EXISTS public.admin_audit_log (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  admin_id uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  action text NOT NULL,
  target_type text NOT NULL DEFAULT '',
  target_id text NOT NULL DEFAULT '',
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT admin_audit_action_check CHECK (char_length(action) BETWEEN 1 AND 120),
  CONSTRAINT admin_audit_metadata_check CHECK (pg_column_size(metadata) <= 8192)
);
CREATE INDEX IF NOT EXISTS admin_audit_created_idx ON public.admin_audit_log (created_at DESC);
ALTER TABLE public.admin_audit_log ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS admin_audit_admin_read ON public.admin_audit_log;
CREATE POLICY admin_audit_admin_read ON public.admin_audit_log FOR SELECT TO authenticated USING ((select public.is_admin()));
DROP POLICY IF EXISTS admin_audit_admin_insert ON public.admin_audit_log;
CREATE POLICY admin_audit_admin_insert ON public.admin_audit_log FOR INSERT TO authenticated WITH CHECK ((select public.is_admin()) AND admin_id = (select auth.uid()));
GRANT SELECT, INSERT ON public.admin_audit_log TO authenticated;

-- Restrict sensitive RPCs while retaining safe public boolean/popularity lookups.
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

-- Only allow public analytics events to refer to published content.
DROP POLICY IF EXISTS events_insert_public ON public.events;
CREATE POLICY events_insert_public ON public.events FOR INSERT TO anon, authenticated
WITH CHECK (
  event_type IN ('visit','read')
  AND (path IS NULL OR char_length(path) <= 300)
  AND (manga_id IS NULL OR EXISTS (SELECT 1 FROM public.manga m WHERE m.id = events.manga_id AND m.published))
  AND (chapter_id IS NULL OR EXISTS (
    SELECT 1 FROM public.chapters c JOIN public.manga m ON m.id = c.manga_id
    WHERE c.id = events.chapter_id AND c.published AND m.published
  ))
);
