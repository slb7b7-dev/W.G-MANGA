DROP POLICY IF EXISTS comments_admin_update ON public.comments;
CREATE POLICY comments_admin_update ON public.comments FOR UPDATE TO authenticated
USING ((select public.is_admin())) WITH CHECK ((select public.is_admin()));
DROP POLICY IF EXISTS chat_messages_admin_update ON public.chat_messages;
CREATE POLICY chat_messages_admin_update ON public.chat_messages FOR UPDATE TO authenticated
USING ((select public.is_admin())) WITH CHECK ((select public.is_admin()));
GRANT UPDATE ON public.chat_messages TO authenticated;
