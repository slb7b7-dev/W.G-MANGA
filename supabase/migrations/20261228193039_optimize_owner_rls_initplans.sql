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

