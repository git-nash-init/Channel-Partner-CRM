-- BrokerDeck access rules (row level security).
-- Model for a single brokerage firm of a handful of users:
--   * every signed-in, active team member with a role can read shared business data
--   * writes are blocked for view-only accounts
--   * deletes are for admins
--   * leads are scoped: admins and team leads see all, everyone else sees the
--     leads they own / call / sourced / created
--   * secrets and WhatsApp session files are reachable by the service role only

create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path to 'public' as $$
  select exists (
    select 1 from public.user_roles ur
    join public.user_profiles up on up.id = ur.user_id
    where ur.user_id = auth.uid() and up.status = 'active'
  );
$$;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path to 'public' as $$
  select public.current_user_has_role(array['super_admin','project_admin','site_head']);
$$;

create or replace function public.sees_all_leads() returns boolean
language sql stable security definer set search_path to 'public' as $$
  select public.current_user_has_role(array[
    'super_admin','project_admin','site_head','sourcing_manager_tl','presales_tl',
    'closing_manager_tl','marketing_head','receptionist','crm']);
$$;

create or replace function public.can_write() returns boolean
language sql stable security definer set search_path to 'public' as $$
  select public.is_staff() and not public.is_read_only_user();
$$;

-- Generic policies for every table
do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t);
    if t in ('app_secrets','whatsapp_auth_files','whatsapp_auth_state') then
      continue; -- no policies: service role only
    end if;
    execute format('drop policy if exists %I on public.%I', t || '_read', t);
    execute format('drop policy if exists %I on public.%I', t || '_insert', t);
    execute format('drop policy if exists %I on public.%I', t || '_update', t);
    execute format('drop policy if exists %I on public.%I', t || '_delete', t);
    if t in ('leads','notifications','personal_expenses','sidebar_pins','user_profiles','user_roles',
             'roles','role_permissions','permissions','read_only_users','user_project_assignments',
             'employees','settings') then
      continue; -- specific policies below
    end if;
    execute format('create policy %I on public.%I for select to authenticated using (public.is_staff())', t || '_read', t);
    execute format('create policy %I on public.%I for insert to authenticated with check (public.can_write())', t || '_insert', t);
    execute format('create policy %I on public.%I for update to authenticated using (public.can_write()) with check (public.can_write())', t || '_update', t);
    execute format('create policy %I on public.%I for delete to authenticated using (public.is_admin() and public.can_write())', t || '_delete', t);
  end loop;
end $$;

-- Leads: scoped visibility
create policy leads_read on public.leads for select to authenticated using (
  public.is_staff() and (
    public.sees_all_leads()
    or owner_id = auth.uid() or telecaller_id = auth.uid()
    or sourcing_manager_id = auth.uid() or created_by = auth.uid()
    or channel_partner_id = public.get_current_channel_partner_id()
  ));
create policy leads_insert on public.leads for insert to authenticated with check (public.can_write());
create policy leads_update on public.leads for update to authenticated using (
  public.can_write() and (
    public.sees_all_leads()
    or owner_id = auth.uid() or telecaller_id = auth.uid()
    or sourcing_manager_id = auth.uid() or created_by = auth.uid()
  )) with check (public.can_write());
create policy leads_delete on public.leads for delete to authenticated using (public.is_admin() and public.can_write());

-- Personal rows
create policy notifications_read on public.notifications for select to authenticated using (user_id = auth.uid());
create policy notifications_update on public.notifications for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy notifications_delete on public.notifications for delete to authenticated using (user_id = auth.uid());

create policy personal_expenses_all on public.personal_expenses for all to authenticated
  using (user_id = auth.uid() and public.is_super_admin()) with check (user_id = auth.uid() and public.is_super_admin());

create policy sidebar_pins_all on public.sidebar_pins for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Identity tables: readable by any signed-in user (the app needs them to
-- resolve its own role before is_staff() can be true), written by super admin
create policy user_profiles_read on public.user_profiles for select to authenticated using (true);
create policy user_profiles_update on public.user_profiles for update to authenticated
  using (id = auth.uid() or public.is_super_admin()) with check (id = auth.uid() or public.is_super_admin());
create policy user_profiles_insert on public.user_profiles for insert to authenticated with check (public.is_super_admin());
create policy user_profiles_delete on public.user_profiles for delete to authenticated using (public.is_super_admin());

-- A user may not change their own status (deactivated accounts must stay deactivated)
create or replace function public.guard_profile_self_update() returns trigger
language plpgsql security definer set search_path to 'public' as $$
begin
  if auth.uid() is not null and not public.is_super_admin() and new.status is distinct from old.status then
    raise exception 'Only a Super Admin can change account status.' using errcode = '42501';
  end if;
  return new;
end $$;
drop trigger if exists guard_profile_self_update_trigger on public.user_profiles;
create trigger guard_profile_self_update_trigger before update on public.user_profiles
  for each row execute function public.guard_profile_self_update();

do $$
declare t text;
begin
  foreach t in array array['user_roles','roles','role_permissions','permissions','read_only_users','user_project_assignments'] loop
    execute format('create policy %I on public.%I for select to authenticated using (true)', t || '_read', t);
    execute format('create policy %I on public.%I for all to authenticated using (public.is_super_admin() and public.can_write()) with check (public.is_super_admin() and public.can_write())', t || '_write', t);
  end loop;
  foreach t in array array['employees','settings'] loop
    execute format('create policy %I on public.%I for select to authenticated using (public.is_staff())', t || '_read', t);
    execute format('create policy %I on public.%I for all to authenticated using (public.is_admin() and public.can_write()) with check (public.is_admin() and public.can_write())', t || '_write', t);
  end loop;
end $$;

-- Attendance: each person punches for themselves; admins manage everyone's
drop policy if exists attendance_insert on public.attendance;
drop policy if exists attendance_update on public.attendance;
create policy attendance_insert on public.attendance for insert to authenticated with check (
  public.can_write() and (public.is_admin() or employee_id in (select id from public.employees where user_id = auth.uid())));
create policy attendance_update on public.attendance for update to authenticated using (
  public.can_write() and (public.is_admin() or employee_id in (select id from public.employees where user_id = auth.uid())))
  with check (public.can_write());

-- Internal helpers must not be callable by anonymous visitors
revoke execute on all functions in schema public from anon, public;
grant execute on all functions in schema public to authenticated, service_role;

-- File storage for WhatsApp attachments
insert into storage.buckets (id, name, public) values ('whatsapp-attachments','whatsapp-attachments', false)
on conflict (id) do nothing;
drop policy if exists wa_attach_rw on storage.objects;
create policy wa_attach_rw on storage.objects for all to authenticated
  using (bucket_id = 'whatsapp-attachments' and public.is_staff())
  with check (bucket_id = 'whatsapp-attachments' and public.can_write());
