-- Applied after 0001-0003: search_path fixes, API exposure of functions,
-- tighter identity reads, and scheduled background jobs.
alter function public.assign_lead_number() set search_path to 'public';
alter function public.enforce_bulk_lead_status_only_update() set search_path to 'public';
alter function public.enforce_cp_settlement_request_only() set search_path to 'public';

-- Signed-in users may call only what the app calls directly and what the access
-- rules evaluate. Trigger functions and internal helpers are not callable over the API.
do $$
declare f record;
begin
  for f in
    select p.oid::regprocedure as sig
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prokind = 'f'
      and p.proname not in (
        'is_staff','is_admin','is_super_admin','can_write','sees_all_leads','is_read_only_user',
        'current_user_has_role','get_current_channel_partner_id','has_project_access',
        'can_manage_project','can_manage_leads','shares_project_with_me','is_authenticated',
        'dialer_enqueue','dialer_log_call','offboard_employee','write_audit_log','normalize_phone')
  loop
    execute format('revoke execute on function %s from authenticated, anon, public', f.sig);
  end loop;
end $$;

-- An account with no role (for example someone who self-registered) must not read the staff directory.
drop policy user_profiles_read on public.user_profiles;
create policy user_profiles_read on public.user_profiles for select to authenticated using (id = auth.uid() or public.is_staff());
drop policy user_roles_read on public.user_roles;
create policy user_roles_read on public.user_roles for select to authenticated using (user_id = auth.uid() or public.is_staff());
drop policy user_project_assignments_read on public.user_project_assignments;
create policy user_project_assignments_read on public.user_project_assignments for select to authenticated using (user_id = auth.uid() or public.is_staff());
drop policy read_only_users_read on public.read_only_users;
create policy read_only_users_read on public.read_only_users for select to authenticated using (user_id = auth.uid() or public.is_staff());

create extension if not exists pg_cron;
select cron.schedule('expire-quick-site-visits', '*/15 * * * *', 'select public.expire_quick_site_visits();');
select cron.schedule('expire-cp-lead-claims-daily', '0 2 * * *', 'select public.expire_cp_lead_claims();');
select cron.schedule('notify-due-followups', '30 3 * * *', 'select public.notify_due_followups();');
select cron.schedule('sync-lead-visit-targets', '40 3 * * *', 'select public.sync_lead_visit_target_completions(NULL);');
select cron.schedule('expire-lead-registrations', '10 2 * * *', $j$update public.lead_registrations set status = 'expired' where status = 'active' and valid_until < current_date;$j$);

-- New Supabase projects grant nothing on public tables by default. Signed-in users and
-- the service role get table access here; row level security decides which rows.
grant usage on schema public to authenticated, service_role;
grant select, insert, update, delete on all tables in schema public to authenticated;
grant all on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to authenticated, service_role;
revoke all on public.app_secrets, public.whatsapp_auth_files, public.whatsapp_auth_state from authenticated;
alter default privileges in schema public grant select, insert, update, delete on tables to authenticated;
alter default privileges in schema public grant all on tables to service_role;
alter default privileges in schema public grant usage, select on sequences to authenticated, service_role;
