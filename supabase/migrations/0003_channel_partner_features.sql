-- BrokerDeck: features specific to a channel-partner (brokerage) firm.
--   developers + brokerage receivable   (who pays us, how much, what is pending)
--   lead registrations                  (tagging a buyer with a developer, with validity)
--   power dialer                        (call lists of thousands of leads, worked one by one)
--   Meta lead capture + auto-distribution (round robin across the team)
--   WhatsApp automations                (welcome message on new lead, login details to new users)

-- ---------- Developers (the builders the firm is empanelled with) ----------
create table public.developers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  contact_person text,
  phone text,
  email text,
  city text,
  rera_number text,
  empanelment_code text,
  empanelled_on date,
  agreement_valid_until date,
  default_brokerage_pct numeric(6,3) not null default 2,
  payout_terms text,
  lead_validity_days integer not null default 60,
  status text not null default 'active' check (status in ('active','paused','ended')),
  notes text,
  created_by uuid references public.user_profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create trigger set_developers_updated_at before update on public.developers
  for each row execute function public.set_updated_at();

alter table public.projects add column if not exists developer_id uuid references public.developers(id) on delete set null;
alter table public.projects add column if not exists brokerage_pct numeric(6,3);

-- ---------- Lead registration with a developer ----------
create table public.lead_registrations (
  id uuid primary key default gen_random_uuid(),
  lead_id uuid not null references public.leads(id) on delete cascade,
  project_id uuid not null references public.projects(id) on delete cascade,
  developer_id uuid references public.developers(id) on delete set null,
  registered_on date not null default current_date,
  valid_until date not null,
  reference_no text,
  status text not null default 'active' check (status in ('active','expired','converted','rejected')),
  remarks text,
  created_by uuid default auth.uid() references public.user_profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  unique (lead_id, project_id)
);

-- ---------- Brokerage receivable from developers ----------
create table public.brokerage_claims (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid references public.bookings(id) on delete set null,
  developer_id uuid references public.developers(id) on delete set null,
  project_id uuid references public.projects(id) on delete set null,
  customer_name text not null,
  unit_label text,
  deal_date date not null default current_date,
  agreement_value numeric(15,2) not null default 0,
  brokerage_pct numeric(6,3) not null default 0,
  brokerage_amount numeric(15,2) not null default 0,
  gst_pct numeric(5,2) not null default 18,
  tds_pct numeric(5,2) not null default 5,
  invoice_number text,
  invoice_date date,
  due_date date,
  received_amount numeric(15,2) not null default 0,
  status text not null default 'not_invoiced'
    check (status in ('not_invoiced','invoiced','part_received','received','disputed','written_off')),
  closed_by uuid references public.user_profiles(id) on delete set null,
  notes text,
  created_by uuid default auth.uid() references public.user_profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create unique index brokerage_claims_booking_unique on public.brokerage_claims(booking_id) where booking_id is not null;
create trigger set_brokerage_claims_updated_at before update on public.brokerage_claims
  for each row execute function public.set_updated_at();

create or replace function public.brokerage_claim_compute() returns trigger
language plpgsql set search_path to 'public' as $$
declare v_net numeric;
begin
  if coalesce(new.brokerage_amount, 0) = 0 and new.agreement_value > 0 and new.brokerage_pct > 0 then
    new.brokerage_amount := round(new.agreement_value * new.brokerage_pct / 100, 2);
  end if;
  -- what should land in the bank: brokerage + GST - TDS (TDS is deducted on the base amount)
  v_net := new.brokerage_amount * (1 + new.gst_pct / 100) - new.brokerage_amount * new.tds_pct / 100;
  if new.status not in ('disputed','written_off') then
    if new.received_amount > 0 and new.received_amount >= v_net - 1 then new.status := 'received';
    elsif new.received_amount > 0 then new.status := 'part_received';
    elsif new.invoice_number is not null then new.status := 'invoiced';
    else new.status := 'not_invoiced';
    end if;
  end if;
  return new;
end $$;
create trigger brokerage_claim_compute_trigger before insert or update on public.brokerage_claims
  for each row execute function public.brokerage_claim_compute();

-- A confirmed deal automatically opens a brokerage claim against the developer
create or replace function public.open_brokerage_claim_on_booking() returns trigger
language plpgsql security definer set search_path to 'public' as $$
declare v_dev uuid; v_pct numeric; v_unit text;
begin
  if new.status::text not in ('token_received','confirmed','agreement_pending','agreement_completed') then
    return new;
  end if;
  select p.developer_id, coalesce(p.brokerage_pct, d.default_brokerage_pct, 0)
    into v_dev, v_pct
  from public.projects p left join public.developers d on d.id = p.developer_id
  where p.id = new.project_id;
  select unit_number into v_unit from public.project_inventory where id = new.inventory_id;
  insert into public.brokerage_claims
    (booking_id, developer_id, project_id, customer_name, unit_label, deal_date, agreement_value, brokerage_pct, closed_by, created_by)
  values
    (new.id, v_dev, new.project_id, new.customer_name, v_unit, new.booking_date::date,
     coalesce(nullif(new.total_agreement_value, 0), new.consideration_amount, 0), coalesce(v_pct, 0),
     new.closing_manager, new.created_by)
  on conflict (booking_id) where booking_id is not null do nothing;
  return new;
end $$;
create trigger open_brokerage_claim_on_booking_trigger after insert or update of status on public.bookings
  for each row execute function public.open_brokerage_claim_on_booking();

-- ---------- Power dialer ----------
create table public.dialer_lists (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  project_id uuid references public.projects(id) on delete set null,
  status text not null default 'active' check (status in ('active','paused','done')),
  created_by uuid default auth.uid() references public.user_profiles(id) on delete set null,
  created_at timestamptz not null default now()
);

create table public.dialer_queue (
  id uuid primary key default gen_random_uuid(),
  list_id uuid not null references public.dialer_lists(id) on delete cascade,
  lead_id uuid not null references public.leads(id) on delete cascade,
  assigned_to uuid references public.user_profiles(id) on delete set null,
  position bigint generated always as identity,
  status text not null default 'pending' check (status in ('pending','calling','done','skipped')),
  outcome text,
  attempts integer not null default 0,
  last_called_at timestamptz,
  callback_at timestamptz,
  notes text,
  created_at timestamptz not null default now(),
  unique (list_id, lead_id)
);
create index dialer_queue_next_idx on public.dialer_queue (assigned_to, status, position);

-- Load leads into a call list in one statement (handles thousands of rows),
-- spreading them evenly across the chosen callers.
create or replace function public.dialer_enqueue(
  p_list_id uuid, p_callers uuid[], p_project_id uuid default null,
  p_statuses text[] default null, p_bulk_upload_id uuid default null, p_limit integer default 10000
) returns integer
language plpgsql security definer set search_path to 'public' as $$
declare v_n integer; v_callers integer := coalesce(array_length(p_callers, 1), 0);
begin
  if not (public.is_admin() and public.can_write()) then raise exception 'Only an admin can build a call list' using errcode = '42501'; end if;
  if v_callers = 0 then raise exception 'Pick at least one caller'; end if;
  with picked as (
    select l.id, row_number() over (order by l.created_at) as rn
    from public.leads l
    where (p_project_id is null or l.project_id = p_project_id)
      and (p_bulk_upload_id is null or l.bulk_upload_id = p_bulk_upload_id)
      and (p_statuses is null or l.status::text = any(p_statuses))
      and l.status::text not in ('booking_done','junk','lost','already_purchased')
      and not exists (select 1 from public.dialer_queue q where q.list_id = p_list_id and q.lead_id = l.id)
    order by l.created_at
    limit greatest(1, least(p_limit, 20000))
  ), ins as (
    insert into public.dialer_queue (list_id, lead_id, assigned_to)
    select p_list_id, id, p_callers[((rn - 1) % v_callers) + 1] from picked order by rn
    returning 1
  )
  select count(*) into v_n from ins;
  return v_n;
end $$;

-- Record a call result: updates the queue row, the lead, the call log and
-- (when asked) schedules a callback. One round trip per call.
create or replace function public.dialer_log_call(
  p_queue_id uuid, p_outcome text, p_notes text default null,
  p_callback_at timestamptz default null, p_lead_status text default null
) returns void
language plpgsql security definer set search_path to 'public' as $$
declare q record; v_emp uuid;
begin
  if not public.can_write() then raise exception 'Not allowed' using errcode = '42501'; end if;
  select * into q from public.dialer_queue where id = p_queue_id;
  if q.id is null then raise exception 'Queue item not found'; end if;
  if q.assigned_to is distinct from auth.uid() and not public.sees_all_leads() then
    raise exception 'This call is assigned to someone else' using errcode = '42501';
  end if;
  update public.dialer_queue
     set status = case when p_outcome = 'skipped' then 'skipped' else 'done' end,
         outcome = p_outcome, notes = p_notes, attempts = attempts + 1,
         last_called_at = now(), callback_at = p_callback_at
   where id = p_queue_id;
  if p_outcome <> 'skipped' then
    select id into v_emp from public.employees where user_id = auth.uid();
    insert into public.call_logs (employee_id, lead_id, direction, outcome, notes)
    values (v_emp, q.lead_id, 'outbound', p_outcome, p_notes);
    update public.leads
       set last_contact_at = now(),
           status = coalesce(nullif(p_lead_status, '')::public.lead_status, status),
           next_followup_at = coalesce(p_callback_at, next_followup_at)
     where id = q.lead_id;
    if p_notes is not null and length(trim(p_notes)) > 0 then
      insert into public.lead_remarks (lead_id, remark, created_by) values (q.lead_id, p_notes, auth.uid());
    end if;
  end if;
end $$;

-- ---------- Lead capture (Meta) and auto-distribution ----------
create table public.lead_distribution_rules (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  source text,                 -- null = any source
  project_id uuid references public.projects(id) on delete cascade,  -- null = any project
  member_ids uuid[] not null default '{}',
  last_index integer not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.meta_lead_forms (
  id uuid primary key default gen_random_uuid(),
  page_id text not null,
  form_id text not null unique,
  form_name text,
  project_id uuid not null references public.projects(id) on delete cascade,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.meta_lead_events (
  id uuid primary key default gen_random_uuid(),
  leadgen_id text unique,
  form_id text,
  page_id text,
  payload jsonb not null default '{}'::jsonb,
  lead_id uuid references public.leads(id) on delete set null,
  status text not null default 'received',
  error text,
  created_at timestamptz not null default now()
);

alter table public.leads add column if not exists meta_leadgen_id text;
create unique index if not exists leads_meta_leadgen_unique on public.leads(meta_leadgen_id) where meta_leadgen_id is not null;

-- Round robin: a new lead with no owner goes to the next person in the
-- first matching active rule (most specific rule wins).
create or replace function public.distribute_new_lead() returns trigger
language plpgsql security definer set search_path to 'public' as $$
declare r record; v_n integer; v_next integer;
begin
  if new.owner_id is not null or new.bulk_upload_id is not null then return new; end if;
  select * into r from public.lead_distribution_rules
   where is_active and coalesce(array_length(member_ids, 1), 0) > 0
     and (source is null or lower(source) = lower(coalesce(new.source, '')))
     and (project_id is null or project_id = new.project_id)
   order by (source is not null)::int + (project_id is not null)::int desc, created_at
   limit 1 for update;
  if r.id is null then return new; end if;
  v_n := array_length(r.member_ids, 1);
  v_next := (r.last_index % v_n) + 1;
  new.owner_id := r.member_ids[v_next];
  update public.lead_distribution_rules set last_index = v_next where id = r.id;
  return new;
end $$;
create trigger distribute_new_lead_trigger before insert on public.leads
  for each row execute function public.distribute_new_lead();

-- ---------- WhatsApp automations ----------
create table public.message_automations (
  key text primary key,
  title text not null,
  description text,
  body text not null,
  is_enabled boolean not null default false,
  updated_at timestamptz not null default now()
);
insert into public.message_automations (key, title, description, body, is_enabled) values
 ('new_lead_welcome', 'Welcome message to a new lead',
  'Sent automatically the moment a lead lands (Meta, website, manual). Not sent for bulk imports.',
  'Hi {{name}}, thank you for your interest in {{project}}. I am {{agent}} from {{firm}} and will call you shortly with the details. You can also reply here.', false)
on conflict (key) do nothing;

create or replace function public.queue_new_lead_welcome() returns trigger
language plpgsql security definer set search_path to 'public' as $$
declare a record; v_project text; v_agent text; v_firm text; v_body text; v_phone text;
begin
  if new.bulk_upload_id is not null then return new; end if;
  select * into a from public.message_automations where key = 'new_lead_welcome' and is_enabled;
  if a.key is null then return new; end if;
  v_phone := public.normalize_phone(new.mobile);
  if v_phone is null or length(v_phone) < 10 then return new; end if;
  if length(v_phone) = 10 then v_phone := '91' || v_phone; end if;
  select project_name into v_project from public.projects where id = new.project_id;
  select full_name into v_agent from public.user_profiles where id = new.owner_id;
  select coalesce(setting_value ->> 'name', 'our team') into v_firm from public.settings where setting_key = 'firm_profile';
  v_body := replace(replace(replace(replace(a.body,
      '{{name}}', coalesce(new.customer_name, 'there')),
      '{{project}}', coalesce(v_project, 'our projects')),
      '{{agent}}', coalesce(v_agent, 'our property advisor')),
      '{{firm}}', coalesce(v_firm, 'our team'));
  begin
    insert into public.whatsapp_outbox (to_phone, message, lead_id, created_by)
    values (v_phone, v_body, new.id, coalesce(auth.uid(), new.owner_id, new.created_by));
  exception when others then
    raise warning 'welcome message not queued: %', sqlerrm; -- never block the lead itself
  end;
  return new;
end $$;
create trigger queue_new_lead_welcome_trigger after insert on public.leads
  for each row execute function public.queue_new_lead_welcome();

-- ---------- Access rules for the new tables ----------
do $$
declare t text;
begin
  foreach t in array array['developers','lead_registrations','brokerage_claims','dialer_lists','dialer_queue',
                           'lead_distribution_rules','meta_lead_forms','message_automations'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy %I on public.%I for select to authenticated using (public.is_staff())', t || '_read', t);
  end loop;
  -- day-to-day records: any team member may add and edit
  foreach t in array array['lead_registrations','dialer_lists'] loop
    execute format('create policy %I on public.%I for insert to authenticated with check (public.can_write())', t || '_insert', t);
    execute format('create policy %I on public.%I for update to authenticated using (public.can_write()) with check (public.can_write())', t || '_update', t);
    execute format('create policy %I on public.%I for delete to authenticated using (public.is_admin() and public.can_write())', t || '_delete', t);
  end loop;
  -- money and configuration: admins only
  foreach t in array array['developers','brokerage_claims','lead_distribution_rules','meta_lead_forms','message_automations'] loop
    execute format('create policy %I on public.%I for all to authenticated using (public.is_admin() and public.can_write()) with check (public.is_admin() and public.can_write())', t || '_write', t);
  end loop;
end $$;
-- dialer queue rows are written through dialer_enqueue / dialer_log_call; admins may tidy up
create policy dialer_queue_write on public.dialer_queue for all to authenticated
  using (public.is_admin() and public.can_write()) with check (public.is_admin() and public.can_write());
-- raw Meta payloads: admins read, the webhook (service role) writes
alter table public.meta_lead_events enable row level security;
create policy meta_lead_events_read on public.meta_lead_events for select to authenticated using (public.is_admin());

revoke execute on all functions in schema public from anon, public;
grant execute on all functions in schema public to authenticated, service_role;

insert into public.settings (setting_key, setting_value, description)
values ('firm_profile', '{"name":"BrokerDeck"}'::jsonb, 'Firm name used in automated messages')
on conflict (setting_key) do nothing;

-- Imported leads may only have their status changed by callers. The dialer also
-- stamps the last contact time and the next callback, so those are allowed too.
create or replace function public.enforce_bulk_lead_status_only_update() returns trigger
language plpgsql as $$
begin
  if is_super_admin() or sees_all_leads() then return new; end if;
  if old.bulk_upload_id is null then return new; end if;
  if (to_jsonb(new) - 'status' - 'updated_at' - 'last_contact_at' - 'next_followup_at')
     is distinct from (to_jsonb(old) - 'status' - 'updated_at' - 'last_contact_at' - 'next_followup_at') then
    raise exception 'Only the status, callback time and contact time can be updated on an imported lead.';
  end if;
  return new;
end $$;
