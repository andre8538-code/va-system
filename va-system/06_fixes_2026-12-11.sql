-- ============================================================
-- 06 — Rättningar 2026-12-11 (redan körda i Supabase)
-- Hemligheter är ersatta med <...> här, de riktiga ligger bara i databasen.
-- ============================================================

-- 1. pg_net saknades → alla net.http_post kraschade
--    (cron-jobbet notify-overdue-daily och båda notis-triggers).
create extension if not exists pg_net with schema extensions;

-- 2. Notis-triggers (notify_case_update_trigger, notify_new_message_trigger):
--    * header 'Authorization: Bearer <ANON_JWT>' tillagd — edge functions
--      är deployade med verify_jwt = true och avvisade annars alla anrop
--    * http-anropet ligger i ett eget begin/exception-block så att en
--      misslyckad notis aldrig hindrar att ärendet/meddelandet sparas
--    * set search_path = public
--    Samma Authorization-header tillagd i cron-jobbet notify-overdue-daily.

-- 3. SÄKERHET: handle_new_user satte rollen från användarens egen metadata
--    med 'admin' som standard → vem som helst som registrerade sig blev admin.
create or replace function public.handle_new_user()
 returns trigger language plpgsql security definer set search_path = public
as $function$
begin
  insert into public.profiles (id, full_name, role)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name', new.email), 'customer');
  return new;
end;
$function$;

-- 4. Härdning
alter function public.set_updated_at() set search_path = public;
alter function public.is_admin() set search_path = public;
alter function public.has_project_access(uuid) set search_path = public;
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.notify_case_update_trigger() from public, anon, authenticated;
revoke execute on function public.notify_new_message_trigger() from public, anon, authenticated;
