-- Waiting for approval in Supabase. Makes password recovery work and lets Law / Computer Science progress sync.
drop function if exists public.use_recovery_code(text, text, text);
create or replace function public.check_recovery_code(p_email text, p_hash text)
returns uuid language plpgsql security definer set search_path = '' as $$
declare uid uuid; r public.recovery_codes%rowtype;
begin
  select id into uid from auth.users where lower(email) = lower(p_email) limit 1;
  if uid is null then return null; end if;
  select * into r from public.recovery_codes where user_id = uid for update;
  if not found then return null; end if;
  if r.locked_until is not null and r.locked_until > now() then return null; end if;
  if r.code_hash <> p_hash then
    update public.recovery_codes set fails = r.fails + 1,
      locked_until = case when r.fails + 1 >= 5 then now() + interval '1 hour' else null end
    where user_id = uid;
    return null;
  end if;
  update public.recovery_codes set fails = 0, locked_until = null where user_id = uid;
  return uid;
end $$;
create or replace function public.replace_recovery_code(p_uid uuid, p_new_hash text)
returns void language sql security definer set search_path = '' as $$
  update public.recovery_codes set code_hash = p_new_hash, fails = 0, locked_until = null, updated_at = now() where user_id = p_uid;
$$;
revoke execute on function public.check_recovery_code(text, text) from public, anon, authenticated;
revoke execute on function public.replace_recovery_code(uuid, text) from public, anon, authenticated;
grant execute on function public.check_recovery_code(text, text) to service_role;
grant execute on function public.replace_recovery_code(uuid, text) to service_role;
-- Law ids contain "/" and Computer Science ids contain spaces and are up to 42 characters
alter table public.paper_progress drop constraint paper_progress_paper_id_check;
alter table public.paper_progress add constraint paper_progress_paper_id_check check (paper_id ~ '^[A-Za-z0-9._ /-]{1,60}$');
