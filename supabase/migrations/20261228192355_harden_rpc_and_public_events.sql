-- Public analytics can only reference valid event types and published catalog content.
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
