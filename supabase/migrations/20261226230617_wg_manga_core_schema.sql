-- W.G MANGA core Supabase schema.
CREATE TABLE IF NOT EXISTS public.admins (
  user_id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9-]{1,60}$'),
  name_ar text NOT NULL CHECK (char_length(name_ar) BETWEEN 1 AND 60),
  name_en text NOT NULL CHECK (char_length(name_en) BETWEEN 1 AND 60),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.manga (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9-]{1,80}$'),
  title_ar text NOT NULL CHECK (char_length(title_ar) BETWEEN 1 AND 150),
  title_en text NOT NULL CHECK (char_length(title_en) BETWEEN 1 AND 150),
  description_ar text NOT NULL DEFAULT '' CHECK (char_length(description_ar) <= 5000),
  description_en text NOT NULL DEFAULT '' CHECK (char_length(description_en) <= 5000),
  author text NOT NULL DEFAULT '' CHECK (char_length(author) <= 120),
  status text NOT NULL DEFAULT 'ongoing' CHECK (status IN ('ongoing','completed','hiatus')),
  cover_path text CHECK (cover_path IS NULL OR char_length(cover_path) <= 300),
  published boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS manga_published_updated_idx ON public.manga (published, updated_at DESC);

CREATE TABLE IF NOT EXISTS public.manga_categories (
  manga_id uuid NOT NULL REFERENCES public.manga(id) ON DELETE CASCADE,
  category_id uuid NOT NULL REFERENCES public.categories(id) ON DELETE CASCADE,
  PRIMARY KEY (manga_id, category_id)
);

CREATE TABLE IF NOT EXISTS public.chapters (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  manga_id uuid NOT NULL REFERENCES public.manga(id) ON DELETE CASCADE,
  number numeric NOT NULL CHECK (number >= 0),
  title_ar text NOT NULL DEFAULT '' CHECK (char_length(title_ar) <= 150),
  title_en text NOT NULL DEFAULT '' CHECK (char_length(title_en) <= 150),
  published boolean NOT NULL DEFAULT false,
  published_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (manga_id, number)
);
CREATE INDEX IF NOT EXISTS chapters_manga_published_idx ON public.chapters (manga_id, published, number);

CREATE TABLE IF NOT EXISTS public.chapter_pages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  chapter_id uuid NOT NULL REFERENCES public.chapters(id) ON DELETE CASCADE,
  page_number integer NOT NULL CHECK (page_number > 0 AND page_number <= 1000),
  image_path text NOT NULL CHECK (char_length(image_path) <= 300),
  UNIQUE (chapter_id, page_number)
);

CREATE TABLE IF NOT EXISTS public.characters (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  manga_id uuid NOT NULL REFERENCES public.manga(id) ON DELETE CASCADE,
  name_ar text NOT NULL CHECK (char_length(name_ar) BETWEEN 1 AND 100),
  name_en text NOT NULL CHECK (char_length(name_en) BETWEEN 1 AND 100),
  role_ar text NOT NULL DEFAULT '' CHECK (char_length(role_ar) <= 100),
  role_en text NOT NULL DEFAULT '' CHECK (char_length(role_en) <= 100),
  bio_ar text NOT NULL DEFAULT '' CHECK (char_length(bio_ar) <= 3000),
  bio_en text NOT NULL DEFAULT '' CHECK (char_length(bio_en) <= 3000),
  image_path text CHECK (image_path IS NULL OR char_length(image_path) <= 300),
  sort_order integer NOT NULL DEFAULT 0,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.favorites (
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  manga_id uuid NOT NULL REFERENCES public.manga(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, manga_id)
);

CREATE TABLE IF NOT EXISTS public.reading_history (
  user_id uuid NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  manga_id uuid NOT NULL REFERENCES public.manga(id) ON DELETE CASCADE,
  chapter_id uuid REFERENCES public.chapters(id) ON DELETE SET NULL,
  last_page integer NOT NULL DEFAULT 1 CHECK (last_page > 0 AND last_page <= 1000),
  updated_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, manga_id)
);

CREATE TABLE IF NOT EXISTS public.events (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  event_type text NOT NULL CHECK (event_type IN ('visit','read')),
  path text CHECK (path IS NULL OR char_length(path) <= 300),
  manga_id uuid REFERENCES public.manga(id) ON DELETE SET NULL,
  chapter_id uuid REFERENCES public.chapters(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS events_type_created_idx ON public.events (event_type, created_at DESC);
CREATE INDEX IF NOT EXISTS events_manga_created_idx ON public.events (manga_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.site_settings (
  id integer PRIMARY KEY DEFAULT 1 CHECK (id = 1),
  contact_email text NOT NULL DEFAULT '' CHECK (char_length(contact_email) <= 200),
  announcement_ar text NOT NULL DEFAULT '' CHECK (char_length(announcement_ar) <= 300),
  announcement_en text NOT NULL DEFAULT '' CHECK (char_length(announcement_en) <= 300),
  ads_enabled boolean NOT NULL DEFAULT false,
  adsense_client_id text NOT NULL DEFAULT '' CHECK (adsense_client_id = '' OR adsense_client_id ~ '^ca-pub-[0-9]{10,20}$'),
  support_enabled boolean NOT NULL DEFAULT true,
  support_message_ar text NOT NULL DEFAULT '' CHECK (char_length(support_message_ar) <= 1000),
  support_message_en text NOT NULL DEFAULT '' CHECK (char_length(support_message_en) <= 1000),
  updated_at timestamptz NOT NULL DEFAULT now()
);
INSERT INTO public.site_settings (id) VALUES (1) ON CONFLICT (id) DO NOTHING;

CREATE TABLE IF NOT EXISTS public.ad_slots (
  key text PRIMARY KEY CHECK (key IN ('home_top','home_middle','explore_top','manga_detail','reader_bottom')),
  adsense_slot_id text NOT NULL DEFAULT '' CHECK (adsense_slot_id = '' OR adsense_slot_id ~ '^[0-9]{5,20}$'),
  enabled boolean NOT NULL DEFAULT false,
  updated_at timestamptz NOT NULL DEFAULT now()
);
INSERT INTO public.ad_slots (key) VALUES
 ('home_top'),('home_middle'),('explore_top'),('manga_detail'),('reader_bottom')
ON CONFLICT (key) DO NOTHING;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $$ SELECT EXISTS (SELECT 1 FROM public.admins a WHERE a.user_id = auth.uid()); $$;

CREATE OR REPLACE FUNCTION public.site_has_owner()
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $$ SELECT EXISTS (SELECT 1 FROM public.admins); $$;

CREATE OR REPLACE FUNCTION public.popular_manga(lim integer DEFAULT 10)
RETURNS TABLE(manga_id uuid, reads bigint)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $$
  SELECT e.manga_id, count(*)::bigint AS reads
  FROM public.events e JOIN public.manga m ON m.id = e.manga_id
  WHERE e.event_type = 'read' AND m.published AND e.created_at > now() - interval '30 days'
  GROUP BY e.manga_id ORDER BY reads DESC
  LIMIT least(greatest(lim, 1), 50);
$$;

CREATE OR REPLACE FUNCTION public.get_admin_stats(days integer DEFAULT 30)
RETURNS json LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $$
DECLARE d int := least(greatest(days, 1), 365); result json;
BEGIN
  IF NOT public.is_admin() THEN RAISE EXCEPTION 'forbidden' USING errcode = '42501'; END IF;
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

ALTER TABLE public.admins ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.manga ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.manga_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chapters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chapter_pages ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.characters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.favorites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reading_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.site_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ad_slots ENABLE ROW LEVEL SECURITY;

CREATE POLICY admins_read_self ON public.admins FOR SELECT TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY categories_read ON public.categories FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY categories_admin_ins ON public.categories FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY categories_admin_upd ON public.categories FOR UPDATE TO authenticated USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY categories_admin_del ON public.categories FOR DELETE TO authenticated USING (public.is_admin());

CREATE POLICY manga_read ON public.manga FOR SELECT TO anon, authenticated USING (published OR public.is_admin());
CREATE POLICY manga_admin_ins ON public.manga FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY manga_admin_upd ON public.manga FOR UPDATE TO authenticated USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY manga_admin_del ON public.manga FOR DELETE TO authenticated USING (public.is_admin());

CREATE POLICY manga_categories_read ON public.manga_categories FOR SELECT TO anon, authenticated
USING (public.is_admin() OR EXISTS (SELECT 1 FROM public.manga m WHERE m.id = manga_categories.manga_id AND m.published));
CREATE POLICY manga_categories_admin_ins ON public.manga_categories FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY manga_categories_admin_del ON public.manga_categories FOR DELETE TO authenticated USING (public.is_admin());

CREATE POLICY chapters_read ON public.chapters FOR SELECT TO anon, authenticated
USING (public.is_admin() OR (published AND EXISTS (SELECT 1 FROM public.manga m WHERE m.id = chapters.manga_id AND m.published)));
CREATE POLICY chapters_admin_ins ON public.chapters FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY chapters_admin_upd ON public.chapters FOR UPDATE TO authenticated USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY chapters_admin_del ON public.chapters FOR DELETE TO authenticated USING (public.is_admin());

CREATE POLICY chapter_pages_read ON public.chapter_pages FOR SELECT TO anon, authenticated
USING (public.is_admin() OR EXISTS (
  SELECT 1 FROM public.chapters c JOIN public.manga m ON m.id = c.manga_id
  WHERE c.id = chapter_pages.chapter_id AND c.published AND m.published
));
CREATE POLICY chapter_pages_admin_ins ON public.chapter_pages FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY chapter_pages_admin_upd ON public.chapter_pages FOR UPDATE TO authenticated USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY chapter_pages_admin_del ON public.chapter_pages FOR DELETE TO authenticated USING (public.is_admin());

CREATE POLICY characters_read ON public.characters FOR SELECT TO anon, authenticated
USING (public.is_admin() OR EXISTS (SELECT 1 FROM public.manga m WHERE m.id = characters.manga_id AND m.published));
CREATE POLICY characters_admin_ins ON public.characters FOR INSERT TO authenticated WITH CHECK (public.is_admin());
CREATE POLICY characters_admin_upd ON public.characters FOR UPDATE TO authenticated USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY characters_admin_del ON public.characters FOR DELETE TO authenticated USING (public.is_admin());

CREATE POLICY favorites_select_own ON public.favorites FOR SELECT TO authenticated USING (user_id = (select auth.uid()));
CREATE POLICY favorites_insert_own ON public.favorites FOR INSERT TO authenticated WITH CHECK (user_id = (select auth.uid()) AND EXISTS (SELECT 1 FROM public.manga m WHERE m.id = favorites.manga_id AND m.published));
CREATE POLICY favorites_delete_own ON public.favorites FOR DELETE TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY history_select_own ON public.reading_history FOR SELECT TO authenticated USING (user_id = (select auth.uid()));
CREATE POLICY history_insert_own ON public.reading_history FOR INSERT TO authenticated WITH CHECK (
 user_id = (select auth.uid()) AND EXISTS (SELECT 1 FROM public.chapters c JOIN public.manga m ON m.id=c.manga_id WHERE c.id=reading_history.chapter_id AND c.manga_id=reading_history.manga_id AND c.published AND m.published)
);
CREATE POLICY history_update_own ON public.reading_history FOR UPDATE TO authenticated USING (user_id = (select auth.uid())) WITH CHECK (
 user_id = (select auth.uid()) AND EXISTS (SELECT 1 FROM public.chapters c JOIN public.manga m ON m.id=c.manga_id WHERE c.id=reading_history.chapter_id AND c.manga_id=reading_history.manga_id AND c.published AND m.published)
);
CREATE POLICY history_delete_own ON public.reading_history FOR DELETE TO authenticated USING (user_id = (select auth.uid()));

CREATE POLICY events_admin_read ON public.events FOR SELECT TO authenticated USING (public.is_admin());
CREATE POLICY events_insert_public ON public.events FOR INSERT TO anon, authenticated WITH CHECK (true);

CREATE POLICY settings_read ON public.site_settings FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY settings_admin_upd ON public.site_settings FOR UPDATE TO authenticated USING (public.is_admin()) WITH CHECK (public.is_admin());
CREATE POLICY ad_slots_read ON public.ad_slots FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY ad_slots_admin_upd ON public.ad_slots FOR UPDATE TO authenticated USING (public.is_admin()) WITH CHECK (public.is_admin());

GRANT SELECT ON public.categories, public.manga, public.manga_categories, public.chapters, public.chapter_pages, public.characters, public.site_settings, public.ad_slots TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON public.categories, public.manga, public.manga_categories, public.chapters, public.chapter_pages, public.characters TO authenticated;
GRANT SELECT ON public.admins TO authenticated;
GRANT SELECT, INSERT ON public.events TO anon, authenticated;
GRANT SELECT, INSERT, DELETE ON public.favorites TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.reading_history TO authenticated;
GRANT UPDATE ON public.site_settings, public.ad_slots TO authenticated;
GRANT EXECUTE ON FUNCTION public.is_admin() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.site_has_owner() TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.popular_manga(integer) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_admin_stats(integer) TO authenticated;
