-- Community abuse prevention and live chat change publication.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = ''
AS $$
DECLARE base_name text; display_label text;
BEGIN
  base_name := left(regexp_replace(
    COALESCE(NULLIF(new.raw_user_meta_data->>'username',''), 'reader_' || substr(new.id::text,1,8)),
    '[^A-Za-z0-9_]', '_', 'g'
  ), 24);
  IF char_length(base_name) < 3 THEN base_name := 'reader_' || substr(new.id::text,1,8); END IF;
  display_label := left(COALESCE(
    NULLIF(new.raw_user_meta_data->>'display_name',''),
    NULLIF(split_part(COALESCE(new.email,''),'@',1),''),
    'قارئ'
  ), 40);
  INSERT INTO public.profiles (id, username, display_name)
  VALUES (new.id, base_name, display_label)
  ON CONFLICT (id) DO NOTHING;
  RETURN new;
END;
$$;
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION private.enforce_community_rate_limits()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $$
DECLARE uid uuid := auth.uid(); recent_count integer;
BEGIN
  IF uid IS NULL THEN RAISE EXCEPTION 'authentication required' USING errcode = '42501'; END IF;
  IF TG_TABLE_NAME = 'chat_messages' THEN
    SELECT count(*) INTO recent_count FROM public.chat_messages
    WHERE user_id = uid AND created_at > now() - interval '1 minute';
    IF recent_count >= 8 THEN RAISE EXCEPTION 'chat rate limit exceeded; wait a minute' USING errcode = '42900'; END IF;
  ELSIF TG_TABLE_NAME = 'comments' THEN
    SELECT count(*) INTO recent_count FROM public.comments
    WHERE user_id = uid AND created_at > now() - interval '10 minutes';
    IF recent_count >= 5 THEN RAISE EXCEPTION 'comment rate limit exceeded; wait before posting again' USING errcode = '42900'; END IF;
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION private.enforce_community_rate_limits() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION private.enforce_community_rate_limits() TO authenticated;
DROP TRIGGER IF EXISTS chat_messages_rate_limit ON public.chat_messages;
CREATE TRIGGER chat_messages_rate_limit BEFORE INSERT ON public.chat_messages FOR EACH ROW EXECUTE FUNCTION private.enforce_community_rate_limits();
DROP TRIGGER IF EXISTS comments_rate_limit ON public.comments;
CREATE TRIGGER comments_rate_limit BEFORE INSERT ON public.comments FOR EACH ROW EXECUTE FUNCTION private.enforce_community_rate_limits();

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime')
     AND NOT EXISTS (SELECT 1 FROM pg_publication_tables WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'chat_messages')
  THEN ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_messages; END IF;
END;
$$;
