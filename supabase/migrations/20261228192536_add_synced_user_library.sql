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
CREATE POLICY user_library_own ON public.user_library FOR ALL TO authenticated
USING (user_id = (select auth.uid())) WITH CHECK (user_id = (select auth.uid()));
GRANT SELECT, INSERT, UPDATE, DELETE ON public.user_library TO authenticated;
