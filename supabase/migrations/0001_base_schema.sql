-- BrokerDeck base schema. Generated from the structure the app was built against.
-- Apply on an empty Supabase project, then run 0002 and 0003.
create extension if not exists pgcrypto;
create sequence if not exists public.lead_remarks_seq_seq;
create sequence if not exists public.leads_lead_number_seq;

create type public.attendance_status as enum ('present','absent','half_day','late','leave','field_visit','holiday');
create type public.booking_status as enum ('draft','token_received','confirmed','agreement_pending','agreement_completed','cancelled','refunded');
create type public.campaign_status as enum ('draft','active','paused','completed','cancelled');
create type public.channel_partner_status as enum ('active','inactive','blocked','pending_approval');
create type public.commission_status as enum ('pending','approved','rejected','partially_paid','paid','cancelled');
create type public.employment_status as enum ('active','on_leave','notice_period','inactive','terminated','resigned');
create type public.followup_status as enum ('pending','completed','missed','overdue','cancelled');
create type public.inventory_status as enum ('available','hold','booked','cancelled','blocked','sold');
create type public.kyc_status as enum ('pending','submitted','verified','rejected');
create type public.lead_status as enum ('new','contacted','interested','hot','site_visit_planned','site_visit_done','negotiation','booking_done','not_reachable','call_back_later','lost','junk','ringing','already_purchased','switch_off','exploring','hold');
create type public.meeting_status as enum ('scheduled','completed','cancelled','rescheduled','no_show');
create type public.payment_status as enum ('pending','partially_paid','paid','overdue','cancelled','refunded');
create type public.permission_action as enum ('view','create','edit','delete','assign','approve','export');
create type public.project_status as enum ('planning','active','on_hold','completed','cancelled');
create type public.site_visit_status as enum ('planned','confirmed','arrived','completed','no_show','rescheduled','cancelled');
create type public.user_status as enum ('active','inactive','suspended');
create table public.app_secrets (key text not null, value text not null, updated_at timestamp with time zone not null default now());
create table public.attendance (id uuid not null default gen_random_uuid(), employee_id uuid not null, attendance_date date not null, check_in timestamp with time zone, check_out timestamp with time zone, check_in_latitude numeric(10,7), check_in_longitude numeric(10,7), check_out_latitude numeric(10,7), check_out_longitude numeric(10,7), check_in_selfie_url text, check_out_selfie_url text, status attendance_status not null default 'present'::attendance_status, late_minutes integer not null default 0, half_day boolean not null default false, leave_type text, meeting_location text, field_visit_location text, remarks text, approved_by uuid, approved_at timestamp with time zone, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.audit_logs (id uuid not null default gen_random_uuid(), user_id uuid, action text not null, entity_type text not null, entity_id uuid, old_data jsonb, new_data jsonb, ip_address inet, user_agent text, created_at timestamp with time zone not null default now());
create table public.booking_documents (id uuid not null default gen_random_uuid(), booking_id uuid not null, document_type text not null, document_name text not null, storage_path text, verification_status text not null default 'pending'::text, verified_by uuid, verified_at timestamp with time zone, remarks text, uploaded_by uuid, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.bookings (id uuid not null default gen_random_uuid(), booking_number text not null, lead_id uuid not null, project_id uuid not null, inventory_id uuid not null, customer_name text not null, customer_mobile text, customer_email text, booking_date timestamp with time zone not null default now(), token_amount numeric(15,2) not null default 0, booking_amount numeric(15,2) not null default 0, total_agreement_value numeric(15,2) not null default 0, payment_plan text, agreement_status text not null default 'pending'::text, status booking_status not null default 'draft'::booking_status, sales_owner uuid, closing_manager uuid, cancelled_at timestamp with time zone, cancellation_reason text, refund_amount numeric(15,2) not null default 0, notes text, created_by uuid, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now(), consideration_amount numeric not null default 0, gst_amount numeric not null default 0, stamp_duty numeric not null default 0, registration_charges numeric not null default 0, development_charges numeric not null default 0, maintenance_charges numeric not null default 0, other_charges numeric not null default 0, parking_charges numeric not null default 0, total_additional_charges numeric not null default 0, total_payable_amount numeric not null default 0, channel_partner_id uuid, tower_id uuid, possession_date timestamp with time zone);
create table public.bulk_lead_uploads (id uuid not null default gen_random_uuid(), created_at timestamp with time zone not null default timezone('utc'::text, now()), uploaded_by uuid not null, file_name text not null, project_id uuid not null, channel_partner_id uuid);
create table public.call_logs (id uuid not null default gen_random_uuid(), employee_id uuid, lead_id uuid, channel_partner_id uuid, direction text not null default 'outbound'::text, outcome text, duration_seconds integer, notes text, called_at timestamp with time zone not null default now(), created_at timestamp with time zone not null default now(), latitude numeric, longitude numeric, location_captured_at timestamp with time zone, provider_call_id text, answered_at timestamp with time zone, recording_url text);
create table public.campaigns (id uuid not null default gen_random_uuid(), project_id uuid not null, campaign_name text not null, campaign_code text, platform text, campaign_type text, objective text, start_date date, end_date date, budget numeric(15,2) not null default 0, spend numeric(15,2) not null default 0, impressions bigint not null default 0, clicks bigint not null default 0, leads integer not null default 0, qualified_leads integer not null default 0, site_visits integer not null default 0, bookings integer not null default 0, revenue numeric(15,2) not null default 0, status campaign_status not null default 'draft'::campaign_status, created_by uuid, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now(), media_path text, media_type text, media_filename text);
create table public.channel_partner_projects (id uuid not null default gen_random_uuid(), channel_partner_id uuid not null, project_id uuid not null, assigned_by uuid, is_active boolean not null default true, created_at timestamp with time zone not null default now());
create table public.channel_partner_requests (id uuid not null default gen_random_uuid(), submitted_by uuid, submitted_by_name text, partner_name text not null, company_name text, contact_person text, phone text not null, whatsapp_number text, email text, address text, city text, state text, pincode text, rera_number text, pan_number text, gst_number text, notes text, project_ids uuid[], status text not null default 'pending'::text, rejection_reason text, reviewed_by uuid, reviewed_at timestamp with time zone, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now(), sourcing_manager uuid);
create table public.channel_partner_sourcing_managers (id uuid not null default gen_random_uuid(), channel_partner_id uuid not null, sourcing_manager_id uuid not null, assigned_by uuid, created_at timestamp with time zone not null default now());
create table public.channel_partners (id uuid not null default gen_random_uuid(), cp_code text not null, name text not null, company_name text, mobile text not null, alternate_mobile text, email text, city text, address text, rera_number text, gst_number text, sourcing_manager uuid, status channel_partner_status not null default 'pending_approval'::channel_partner_status, kyc_status kyc_status not null default 'pending'::kyc_status, kyc_verified_by uuid, kyc_verified_at timestamp with time zone, notes text, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now(), user_id uuid, partner_code text, whatsapp_number text, pan_number text, account_name text, bank_name text, bank_branch text, account_number text, ifsc_code text);
create table public.commission_structures (id uuid not null default gen_random_uuid(), cp_id uuid not null, project_id uuid, structure_type text not null, commission_percentage numeric(7,4), fixed_amount numeric(15,2), slab_min numeric(15,2), slab_max numeric(15,2), effective_from date not null default CURRENT_DATE, effective_to date, status text not null default 'active'::text, notes text, created_by uuid, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now(), tower_id uuid);
create table public.cp_commission_payouts (id uuid not null default gen_random_uuid(), commission_id uuid not null, amount numeric(15,2) not null, payment_date date not null default CURRENT_DATE, payment_mode text not null, reference_number text, notes text, recorded_by uuid, created_at timestamp with time zone not null default now());
create table public.cp_commissions (id uuid not null default gen_random_uuid(), cp_id uuid not null, booking_id uuid not null, commission_percentage numeric(7,4), commission_amount numeric(15,2) not null default 0, payable_amount numeric(15,2) not null default 0, paid_amount numeric(15,2) not null default 0, pending_amount numeric(15,2) not null default 0, status commission_status not null default 'pending'::commission_status, approved_by uuid, approved_at timestamp with time zone, payout_date date, payout_reference text, remarks text, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now(), first_payment_received_at timestamp with time zone, settlement_requested_at timestamp with time zone, invoice_number text);
create table public.cp_leads (id uuid not null default gen_random_uuid(), cp_id uuid not null, lead_id uuid not null, project_id uuid not null, submitted_at timestamp with time zone not null default now(), status text not null default 'submitted'::text, remarks text, created_at timestamp with time zone not null default now(), claim_expires_at timestamp with time zone, verification_code text, verified_at timestamp with time zone);
create table public.cp_outreach (id uuid not null default gen_random_uuid(), meet_date date not null, sourcing_manager_id uuid, sourcing_manager_other text, cp_firm_name text not null, cp_name text not null, cp_contact_number text not null, location text not null, cp_type text not null, meeting_done text not null, leads_source_active_in text[] not null default '{}'::text[], meeting_remarks text, live_location text, logged_by uuid, channel_partner_id uuid, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now(), status text not null default 'pending'::text, reviewed_by uuid, reviewed_at timestamp with time zone);
create table public.documents (id uuid not null default gen_random_uuid(), entity_type text not null, entity_id uuid not null, document_type text not null, file_name text not null, storage_path text, file_size bigint, mime_type text, verification_status text not null default 'pending'::text, uploaded_by uuid, verified_by uuid, verified_at timestamp with time zone, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.employees (id uuid not null default gen_random_uuid(), user_id uuid not null, employee_code text not null, designation text, department text, joining_date date, employment_status employment_status not null default 'active'::employment_status, reporting_manager uuid, emergency_contact_name text, emergency_contact_mobile text, work_location text, official_email text, official_mobile text, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now(), employee_id text, first_name text, last_name text, profile_photo text, gender text, date_of_birth date, mobile text, alternate_mobile text, personal_email text, employment_type text default 'Full Time'::text, branch text, address text, city text, state text, pincode text, emergency_contact_phone text, notes text, whatsapp_number text);
create table public.followups (id uuid not null default gen_random_uuid(), lead_id uuid not null, assigned_to uuid, due_at timestamp with time zone not null, followup_type text not null default 'call'::text, status followup_status not null default 'pending'::followup_status, priority text not null default 'normal'::text, reminder_at timestamp with time zone, completed_at timestamp with time zone, outcome text, notes text, created_by uuid, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.inventory_holds (id uuid not null default gen_random_uuid(), inventory_id uuid not null, held_by uuid not null, held_at timestamp with time zone not null default now(), hold_until timestamp with time zone not null, released_at timestamp with time zone, release_reason text, status text not null default 'active'::text, notes text, created_at timestamp with time zone not null default now());
create table public.lead_activities (id uuid not null default gen_random_uuid(), lead_id uuid not null, activity_type text not null, activity_date timestamp with time zone not null default now(), performed_by uuid, description text, outcome text, metadata jsonb not null default '{}'::jsonb, created_at timestamp with time zone not null default now());
create table public.lead_notes (id uuid not null default gen_random_uuid(), lead_id uuid not null, note text not null, created_by uuid, created_at timestamp with time zone not null default now());
create table public.lead_remarks (id uuid not null default gen_random_uuid(), lead_id uuid not null, remark text not null, created_by uuid, created_at timestamp with time zone not null default now(), seq bigint not null default nextval('lead_remarks_seq_seq'::regclass));
create table public.lead_status_history (id uuid not null default gen_random_uuid(), lead_id uuid not null, owner_id uuid, old_status text, new_status text not null, changed_at timestamp with time zone not null default now());
create table public.leads (id uuid not null default gen_random_uuid(), lead_number text not null, customer_name text not null, mobile text not null, alternate_mobile text, email text, city text, locality text, preferred_language text, occupation text, family_status text, source text, campaign_id uuid, project_id uuid not null, budget_min numeric(15,2), budget_max numeric(15,2), configuration text, buying_timeline text, lead_score integer not null default 0, status lead_status not null default 'new'::lead_status, sub_status text, owner_id uuid, created_by uuid, next_followup_at timestamp with time zone, last_contact_at timestamp with time zone, lost_reason text, notes text, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now(), budget text, channel_partner_id uuid, residence_address text, sourcing_manager_id uuid, telecaller_id uuid, visit_date date, visit_type text default 'Fresh'::text, bulk_upload_id uuid, is_own_lead boolean not null default false, referral_name text);
create table public.leave_requests (id uuid not null default gen_random_uuid(), employee_id uuid not null, start_date date not null, end_date date not null, leave_type text not null default 'casual'::text, purpose text, notes text, status text not null default 'pending'::text, reviewed_by uuid, reviewed_at timestamp with time zone, created_at timestamp with time zone not null default now());
create table public.loss_logs (id uuid not null default gen_random_uuid(), booking_id uuid not null, booking_amount numeric not null default 0, refunded_amount numeric not null default 0, forfeited_amount numeric not null default 0, reason text, recorded_by uuid, created_at timestamp with time zone not null default now());
create table public.meetings (id uuid not null default gen_random_uuid(), title text not null, meeting_type text not null, project_id uuid, lead_id uuid, employee_id uuid, organizer_id uuid, location text, scheduled_at timestamp with time zone not null, duration_minutes integer, status meeting_status not null default 'scheduled'::meeting_status, notes text, outcome text, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.notifications (id uuid not null default gen_random_uuid(), user_id uuid not null, notification_type text not null, title text not null, message text, related_entity text, related_id uuid, is_read boolean not null default false, read_at timestamp with time zone, created_at timestamp with time zone not null default now());
create table public.payments (id uuid not null default gen_random_uuid(), booking_id uuid not null, payment_number text not null, payment_type text not null default 'booking'::text, amount numeric(15,2) not null, due_date date, received_date date, payment_mode text, transaction_reference text, cheque_number text, bank_name text, receipt_document text, status payment_status not null default 'pending'::payment_status, remarks text, created_by uuid, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.permissions (id uuid not null default gen_random_uuid(), module text not null, action permission_action not null, description text, created_at timestamp with time zone not null default now());
create table public.personal_expenses (id uuid not null default gen_random_uuid(), user_id uuid not null default auth.uid(), expense_date date not null default CURRENT_DATE, category text, vendor text, description text, receipt_amount numeric(12,2) not null default 0, actual_amount numeric(12,2) not null default 0, payment_mode text, notes text, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now(), received_amount numeric default 0);
create table public.project_floors (id uuid not null default gen_random_uuid(), tower_id uuid not null, floor_number integer not null, floor_name text, total_units integer, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.project_inventory (id uuid not null default gen_random_uuid(), project_id uuid not null, tower_id uuid not null, floor_id uuid, unit_number text not null, configuration text, carpet_area numeric(12,2), saleable_area numeric(12,2), built_up_area numeric(12,2), facing text, base_price numeric(15,2) default 0, plc_amount numeric(15,2) not null default 0, parking_amount numeric(15,2) not null default 0, other_charges numeric(15,2) not null default 0, total_price numeric(15,2), status inventory_status not null default 'available'::inventory_status, hold_by uuid, hold_at timestamp with time zone, hold_until timestamp with time zone, hold_reason text, notes text, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.project_payment_milestones (id uuid not null default gen_random_uuid(), project_id uuid not null, percentage numeric(5,2) not null, label text, created_by uuid, created_at timestamp with time zone not null default now(), tower_id uuid);
create table public.project_towers (id uuid not null default gen_random_uuid(), project_id uuid not null, tower_name text not null, tower_code text, total_floors integer, total_units integer, status text not null default 'active'::text, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.projects (id uuid not null default gen_random_uuid(), project_code text not null, project_name text not null, builder_name text, description text, address text, locality text, city text, state text, pincode text, latitude numeric(10,7), longitude numeric(10,7), mandate_start_date date, mandate_end_date date, possession_date date, status project_status not null default 'planning'::project_status, created_by uuid, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.quick_site_visits (id uuid not null default gen_random_uuid(), customer_name text not null, customer_mobile text not null, visit_at timestamp with time zone not null, channel_partner_id uuid, project_id uuid not null, verification_code text not null, status text not null default 'active'::text, created_by uuid, created_at timestamp with time zone not null default now(), referenced_by text, sourcing_manager_name text, converted_to_lead_id uuid, sourcing_manager_id uuid, presales_id uuid);
create table public.read_only_users (user_id uuid not null, note text, created_at timestamp with time zone not null default now());
create table public.role_permissions (id uuid not null default gen_random_uuid(), role_id uuid not null, permission_id uuid not null, created_at timestamp with time zone not null default now());
create table public.roles (id uuid not null default gen_random_uuid(), name text not null, display_name text not null, description text, is_system_role boolean not null default true, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.settings (id uuid not null default gen_random_uuid(), setting_key text not null, setting_value jsonb not null default '{}'::jsonb, description text, updated_by uuid, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.sidebar_pins (user_id uuid not null, nav_path text not null, pinned_at timestamp with time zone not null default now());
create table public.site_visits (id uuid not null default gen_random_uuid(), lead_id uuid not null, project_id uuid not null, scheduled_at timestamp with time zone not null, assigned_to uuid, confirmed_at timestamp with time zone, actual_arrival_at timestamp with time zone, status site_visit_status not null default 'planned'::site_visit_status, visitor_count integer not null default 1, feedback text, interest_level text, configuration text, next_followup_at timestamp with time zone, remarks text, created_by uuid, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.staff_targets (id uuid not null default gen_random_uuid(), assigned_to uuid not null, role text not null, target_count integer not null, period_start date not null, period_end date not null, assigned_by uuid, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.target_completions (id uuid not null default gen_random_uuid(), staff_target_id uuid not null, assigned_to uuid not null, role text not null, source_type text not null, source_id uuid not null, lead_id uuid, completed_at timestamp with time zone not null default now());
create table public.user_profiles (id uuid not null, employee_code text, full_name text not null, email text, mobile text, designation text, department text, reports_to uuid, status user_status not null default 'active'::user_status, avatar_url text, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now(), must_change_password boolean not null default false);
create table public.user_project_assignments (id uuid not null default gen_random_uuid(), user_id uuid not null, project_id uuid not null, role_id uuid, assigned_from date not null default CURRENT_DATE, assigned_until date, is_active boolean not null default true, created_at timestamp with time zone not null default now(), updated_at timestamp with time zone not null default now());
create table public.user_roles (id uuid not null default gen_random_uuid(), user_id uuid not null, role_id uuid not null, created_at timestamp with time zone not null default now());
create table public.whatsapp_auth_files (session_id text not null, filename text not null, content text not null, updated_at timestamp with time zone not null default now());
create table public.whatsapp_auth_state (session_id text not null default 'default'::text, files jsonb not null default '{}'::jsonb, updated_at timestamp with time zone not null default now());
create table public.whatsapp_outbox (id uuid not null default gen_random_uuid(), to_phone text not null, message text not null, campaign_id uuid, lead_id uuid, cp_lead_id uuid, status text not null default 'queued'::text, error text, attempts integer not null default 0, created_by uuid default auth.uid(), created_at timestamp with time zone not null default now(), sent_at timestamp with time zone, media_path text, media_type text, media_filename text, quick_visit_id uuid, wa_message_id text, delivery_status text, delivery_error text, delivery_updated_at timestamp with time zone, template_name text, template_params jsonb, template_language text not null default 'en'::text);
create table public.whatsapp_session (id text not null default 'default'::text, status text not null default 'disconnected'::text, qr_data_url text, connected_phone text, pending_command text, last_heartbeat_at timestamp with time zone, updated_at timestamp with time zone not null default now(), auth_persisted_at timestamp with time zone, auth_persist_error text);

alter table public.app_secrets add constraint app_secrets_pkey PRIMARY KEY (key);
alter table public.attendance add constraint attendance_pkey PRIMARY KEY (id);
alter table public.audit_logs add constraint audit_logs_pkey PRIMARY KEY (id);
alter table public.booking_documents add constraint booking_documents_pkey PRIMARY KEY (id);
alter table public.bookings add constraint bookings_pkey PRIMARY KEY (id);
alter table public.bulk_lead_uploads add constraint bulk_lead_uploads_pkey PRIMARY KEY (id);
alter table public.call_logs add constraint call_logs_pkey PRIMARY KEY (id);
alter table public.campaigns add constraint campaigns_pkey PRIMARY KEY (id);
alter table public.channel_partner_projects add constraint channel_partner_projects_pkey PRIMARY KEY (id);
alter table public.channel_partner_requests add constraint channel_partner_requests_pkey PRIMARY KEY (id);
alter table public.channel_partner_sourcing_managers add constraint channel_partner_sourcing_managers_pkey PRIMARY KEY (id);
alter table public.channel_partners add constraint channel_partners_pkey PRIMARY KEY (id);
alter table public.commission_structures add constraint commission_structures_pkey PRIMARY KEY (id);
alter table public.cp_commission_payouts add constraint cp_commission_payouts_pkey PRIMARY KEY (id);
alter table public.cp_commissions add constraint cp_commissions_pkey PRIMARY KEY (id);
alter table public.cp_leads add constraint cp_leads_pkey PRIMARY KEY (id);
alter table public.cp_outreach add constraint cp_outreach_pkey PRIMARY KEY (id);
alter table public.documents add constraint documents_pkey PRIMARY KEY (id);
alter table public.employees add constraint employees_pkey PRIMARY KEY (id);
alter table public.followups add constraint followups_pkey PRIMARY KEY (id);
alter table public.inventory_holds add constraint inventory_holds_pkey PRIMARY KEY (id);
alter table public.lead_activities add constraint lead_activities_pkey PRIMARY KEY (id);
alter table public.lead_notes add constraint lead_notes_pkey PRIMARY KEY (id);
alter table public.lead_remarks add constraint lead_remarks_pkey PRIMARY KEY (id);
alter table public.lead_status_history add constraint lead_status_history_pkey PRIMARY KEY (id);
alter table public.leads add constraint leads_pkey PRIMARY KEY (id);
alter table public.leave_requests add constraint leave_requests_pkey PRIMARY KEY (id);
alter table public.loss_logs add constraint loss_logs_pkey PRIMARY KEY (id);
alter table public.meetings add constraint meetings_pkey PRIMARY KEY (id);
alter table public.notifications add constraint notifications_pkey PRIMARY KEY (id);
alter table public.payments add constraint payments_pkey PRIMARY KEY (id);
alter table public.permissions add constraint permissions_pkey PRIMARY KEY (id);
alter table public.personal_expenses add constraint personal_expenses_pkey PRIMARY KEY (id);
alter table public.project_floors add constraint project_floors_pkey PRIMARY KEY (id);
alter table public.project_inventory add constraint project_inventory_pkey PRIMARY KEY (id);
alter table public.project_payment_milestones add constraint project_payment_milestones_pkey PRIMARY KEY (id);
alter table public.project_towers add constraint project_towers_pkey PRIMARY KEY (id);
alter table public.projects add constraint projects_pkey PRIMARY KEY (id);
alter table public.quick_site_visits add constraint quick_site_visits_pkey PRIMARY KEY (id);
alter table public.read_only_users add constraint read_only_users_pkey PRIMARY KEY (user_id);
alter table public.role_permissions add constraint role_permissions_pkey PRIMARY KEY (id);
alter table public.roles add constraint roles_pkey PRIMARY KEY (id);
alter table public.settings add constraint settings_pkey PRIMARY KEY (id);
alter table public.sidebar_pins add constraint sidebar_pins_pkey PRIMARY KEY (user_id, nav_path);
alter table public.site_visits add constraint site_visits_pkey PRIMARY KEY (id);
alter table public.staff_targets add constraint staff_targets_pkey PRIMARY KEY (id);
alter table public.target_completions add constraint target_completions_pkey PRIMARY KEY (id);
alter table public.user_profiles add constraint user_profiles_pkey PRIMARY KEY (id);
alter table public.user_project_assignments add constraint user_project_assignments_pkey PRIMARY KEY (id);
alter table public.user_roles add constraint user_roles_pkey PRIMARY KEY (id);
alter table public.whatsapp_auth_files add constraint whatsapp_auth_files_pkey PRIMARY KEY (session_id, filename);
alter table public.whatsapp_auth_state add constraint whatsapp_auth_state_pkey PRIMARY KEY (session_id);
alter table public.whatsapp_outbox add constraint whatsapp_outbox_pkey PRIMARY KEY (id);
alter table public.whatsapp_session add constraint whatsapp_session_pkey PRIMARY KEY (id);
alter table public.attendance add constraint employee_attendance_date_unique UNIQUE (employee_id, attendance_date);
alter table public.bookings add constraint bookings_booking_number_key UNIQUE (booking_number);
alter table public.bookings add constraint one_active_booking_per_unit UNIQUE (inventory_id, status) DEFERRABLE;
alter table public.channel_partner_projects add constraint cp_project_unique UNIQUE (channel_partner_id, project_id);
alter table public.channel_partner_sourcing_managers add constraint channel_partner_sourcing_mana_channel_partner_id_sourcing_m_key UNIQUE (channel_partner_id, sourcing_manager_id);
alter table public.channel_partners add constraint channel_partners_partner_code_key UNIQUE (cp_code);
alter table public.cp_commissions add constraint cp_booking_commission_unique UNIQUE (cp_id, booking_id);
alter table public.cp_leads add constraint cp_lead_unique UNIQUE (cp_id, lead_id);
alter table public.employees add constraint employees_employee_code_key UNIQUE (employee_code);
alter table public.employees add constraint employees_employee_id_key UNIQUE (employee_id);
alter table public.employees add constraint employees_user_id_key UNIQUE (user_id);
alter table public.leads add constraint leads_lead_number_key UNIQUE (lead_number);
alter table public.payments add constraint payments_payment_number_key UNIQUE (payment_number);
alter table public.permissions add constraint permissions_module_action_unique UNIQUE (module, action);
alter table public.project_floors add constraint tower_floor_unique UNIQUE (tower_id, floor_number);
alter table public.project_inventory add constraint project_unit_number_unique UNIQUE (tower_id, unit_number);
alter table public.project_towers add constraint project_tower_name_unique UNIQUE (project_id, tower_name);
alter table public.projects add constraint projects_project_code_key UNIQUE (project_code);
alter table public.role_permissions add constraint role_permissions_unique UNIQUE (role_id, permission_id);
alter table public.roles add constraint roles_name_key UNIQUE (name);
alter table public.settings add constraint settings_setting_key_key UNIQUE (setting_key);
alter table public.staff_targets add constraint staff_targets_assigned_to_role_period_start_period_end_key UNIQUE (assigned_to, role, period_start, period_end);
alter table public.target_completions add constraint target_completions_source_type_source_id_role_key UNIQUE (source_type, source_id, role);
alter table public.user_profiles add constraint user_profiles_employee_code_key UNIQUE (employee_code);
alter table public.user_project_assignments add constraint user_project_assignment_unique UNIQUE (user_id, project_id);
alter table public.user_roles add constraint user_roles_unique UNIQUE (user_id, role_id);
alter table public.channel_partner_requests add constraint channel_partner_requests_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text])));
alter table public.cp_commission_payouts add constraint cp_commission_payouts_amount_positive CHECK ((amount > (0)::numeric));
alter table public.cp_outreach add constraint cp_outreach_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'approved'::text, 'rejected'::text])));
alter table public.payments add constraint payment_amount_positive CHECK ((amount >= (0)::numeric));
alter table public.project_payment_milestones add constraint project_payment_milestones_percentage_check CHECK (((percentage > (0)::numeric) AND (percentage <= (100)::numeric)));
alter table public.quick_site_visits add constraint quick_site_visits_status_check CHECK ((status = ANY (ARRAY['active'::text, 'expired'::text])));
alter table public.staff_targets add constraint staff_targets_check CHECK ((period_end >= period_start));
alter table public.staff_targets add constraint staff_targets_role_check CHECK ((role = ANY (ARRAY['sourcing_manager'::text, 'closing_manager'::text, 'presales'::text])));
alter table public.staff_targets add constraint staff_targets_target_count_check CHECK ((target_count > 0));
alter table public.target_completions add constraint target_completions_role_check CHECK ((role = ANY (ARRAY['sourcing_manager'::text, 'closing_manager'::text, 'presales'::text])));
alter table public.target_completions add constraint target_completions_source_type_check CHECK ((source_type = ANY (ARRAY['site_visit'::text, 'booking'::text])));
alter table public.attendance add constraint attendance_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.attendance add constraint attendance_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE;
alter table public.audit_logs add constraint audit_logs_user_id_fkey FOREIGN KEY (user_id) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.booking_documents add constraint booking_documents_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE;
alter table public.booking_documents add constraint booking_documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.booking_documents add constraint booking_documents_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.bookings add constraint bookings_channel_partner_id_fkey FOREIGN KEY (channel_partner_id) REFERENCES channel_partners(id) ON DELETE SET NULL;
alter table public.bookings add constraint bookings_closing_manager_fkey FOREIGN KEY (closing_manager) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.bookings add constraint bookings_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.bookings add constraint bookings_inventory_id_fkey FOREIGN KEY (inventory_id) REFERENCES project_inventory(id) ON DELETE RESTRICT;
alter table public.bookings add constraint bookings_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE CASCADE;
alter table public.bookings add constraint bookings_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE RESTRICT;
alter table public.bookings add constraint bookings_sales_owner_fkey FOREIGN KEY (sales_owner) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.bulk_lead_uploads add constraint bulk_lead_uploads_channel_partner_id_fkey FOREIGN KEY (channel_partner_id) REFERENCES channel_partners(id) ON DELETE SET NULL;
alter table public.bulk_lead_uploads add constraint bulk_lead_uploads_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id);
alter table public.bulk_lead_uploads add constraint bulk_lead_uploads_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES user_profiles(id);
alter table public.call_logs add constraint call_logs_channel_partner_id_fkey FOREIGN KEY (channel_partner_id) REFERENCES channel_partners(id) ON DELETE SET NULL;
alter table public.call_logs add constraint call_logs_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE SET NULL;
alter table public.call_logs add constraint call_logs_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE CASCADE;
alter table public.campaigns add constraint campaigns_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.campaigns add constraint campaigns_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE RESTRICT;
alter table public.channel_partner_projects add constraint channel_partner_projects_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.channel_partner_projects add constraint channel_partner_projects_channel_partner_id_fkey FOREIGN KEY (channel_partner_id) REFERENCES channel_partners(id) ON DELETE CASCADE;
alter table public.channel_partner_projects add constraint channel_partner_projects_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE;
alter table public.channel_partner_requests add constraint channel_partner_requests_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.channel_partner_requests add constraint channel_partner_requests_sourcing_manager_fkey FOREIGN KEY (sourcing_manager) REFERENCES user_profiles(id);
alter table public.channel_partner_requests add constraint channel_partner_requests_submitted_by_fkey FOREIGN KEY (submitted_by) REFERENCES auth.users(id) ON DELETE SET NULL;
alter table public.channel_partner_sourcing_managers add constraint channel_partner_sourcing_managers_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.channel_partner_sourcing_managers add constraint channel_partner_sourcing_managers_channel_partner_id_fkey FOREIGN KEY (channel_partner_id) REFERENCES channel_partners(id) ON DELETE CASCADE;
alter table public.channel_partner_sourcing_managers add constraint channel_partner_sourcing_managers_sourcing_manager_id_fkey FOREIGN KEY (sourcing_manager_id) REFERENCES user_profiles(id) ON DELETE CASCADE;
alter table public.channel_partners add constraint channel_partners_kyc_verified_by_fkey FOREIGN KEY (kyc_verified_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.channel_partners add constraint channel_partners_sourcing_manager_fkey FOREIGN KEY (sourcing_manager) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.channel_partners add constraint channel_partners_user_id_fkey FOREIGN KEY (user_id) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.commission_structures add constraint commission_structures_cp_id_fkey FOREIGN KEY (cp_id) REFERENCES channel_partners(id) ON DELETE CASCADE;
alter table public.commission_structures add constraint commission_structures_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.commission_structures add constraint commission_structures_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE;
alter table public.commission_structures add constraint commission_structures_tower_id_fkey FOREIGN KEY (tower_id) REFERENCES project_towers(id) ON DELETE CASCADE;
alter table public.cp_commission_payouts add constraint cp_commission_payouts_commission_id_fkey FOREIGN KEY (commission_id) REFERENCES cp_commissions(id) ON DELETE CASCADE;
alter table public.cp_commission_payouts add constraint cp_commission_payouts_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.cp_commissions add constraint cp_commissions_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.cp_commissions add constraint cp_commissions_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE;
alter table public.cp_commissions add constraint cp_commissions_cp_id_fkey FOREIGN KEY (cp_id) REFERENCES channel_partners(id) ON DELETE RESTRICT;
alter table public.cp_leads add constraint cp_leads_cp_id_fkey FOREIGN KEY (cp_id) REFERENCES channel_partners(id) ON DELETE RESTRICT;
alter table public.cp_leads add constraint cp_leads_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE CASCADE;
alter table public.cp_leads add constraint cp_leads_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE RESTRICT;
alter table public.cp_outreach add constraint cp_outreach_channel_partner_id_fkey FOREIGN KEY (channel_partner_id) REFERENCES channel_partners(id) ON DELETE SET NULL;
alter table public.cp_outreach add constraint cp_outreach_logged_by_fkey FOREIGN KEY (logged_by) REFERENCES employees(id) ON DELETE SET NULL;
alter table public.cp_outreach add constraint cp_outreach_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES user_profiles(id);
alter table public.cp_outreach add constraint cp_outreach_sourcing_manager_id_fkey FOREIGN KEY (sourcing_manager_id) REFERENCES employees(id) ON DELETE SET NULL;
alter table public.documents add constraint documents_uploaded_by_fkey FOREIGN KEY (uploaded_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.documents add constraint documents_verified_by_fkey FOREIGN KEY (verified_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.employees add constraint employees_reporting_manager_fkey FOREIGN KEY (reporting_manager) REFERENCES employees(id) ON DELETE SET NULL;
alter table public.employees add constraint employees_user_id_fkey FOREIGN KEY (user_id) REFERENCES user_profiles(id) ON DELETE CASCADE;
alter table public.followups add constraint followups_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.followups add constraint followups_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.followups add constraint followups_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE CASCADE;
alter table public.inventory_holds add constraint inventory_holds_held_by_fkey FOREIGN KEY (held_by) REFERENCES user_profiles(id) ON DELETE RESTRICT;
alter table public.inventory_holds add constraint inventory_holds_inventory_id_fkey FOREIGN KEY (inventory_id) REFERENCES project_inventory(id) ON DELETE CASCADE;
alter table public.lead_activities add constraint lead_activities_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE CASCADE;
alter table public.lead_activities add constraint lead_activities_performed_by_fkey FOREIGN KEY (performed_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.lead_notes add constraint lead_notes_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.lead_notes add constraint lead_notes_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE CASCADE;
alter table public.lead_remarks add constraint lead_remarks_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.lead_remarks add constraint lead_remarks_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE CASCADE;
alter table public.lead_status_history add constraint lead_status_history_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE CASCADE;
alter table public.lead_status_history add constraint lead_status_history_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES user_profiles(id);
alter table public.leads add constraint leads_bulk_upload_id_fkey FOREIGN KEY (bulk_upload_id) REFERENCES bulk_lead_uploads(id) ON DELETE CASCADE;
alter table public.leads add constraint leads_channel_partner_id_fkey FOREIGN KEY (channel_partner_id) REFERENCES channel_partners(id) ON DELETE SET NULL;
alter table public.leads add constraint leads_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.leads add constraint leads_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.leads add constraint leads_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE RESTRICT;
alter table public.leave_requests add constraint leave_requests_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE CASCADE;
alter table public.leave_requests add constraint leave_requests_reviewed_by_fkey FOREIGN KEY (reviewed_by) REFERENCES employees(id) ON DELETE SET NULL;
alter table public.loss_logs add constraint loss_logs_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE;
alter table public.meetings add constraint meetings_employee_id_fkey FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE SET NULL;
alter table public.meetings add constraint meetings_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE SET NULL;
alter table public.meetings add constraint meetings_organizer_id_fkey FOREIGN KEY (organizer_id) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.meetings add constraint meetings_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE SET NULL;
alter table public.notifications add constraint notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES user_profiles(id) ON DELETE CASCADE;
alter table public.payments add constraint payments_booking_id_fkey FOREIGN KEY (booking_id) REFERENCES bookings(id) ON DELETE CASCADE;
alter table public.payments add constraint payments_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.personal_expenses add constraint personal_expenses_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.project_floors add constraint project_floors_tower_id_fkey FOREIGN KEY (tower_id) REFERENCES project_towers(id) ON DELETE CASCADE;
alter table public.project_inventory add constraint project_inventory_floor_id_fkey FOREIGN KEY (floor_id) REFERENCES project_floors(id) ON DELETE RESTRICT;
alter table public.project_inventory add constraint project_inventory_hold_by_fkey FOREIGN KEY (hold_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.project_inventory add constraint project_inventory_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE RESTRICT;
alter table public.project_inventory add constraint project_inventory_tower_id_fkey FOREIGN KEY (tower_id) REFERENCES project_towers(id) ON DELETE RESTRICT;
alter table public.project_payment_milestones add constraint project_payment_milestones_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id);
alter table public.project_payment_milestones add constraint project_payment_milestones_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE;
alter table public.project_payment_milestones add constraint project_payment_milestones_tower_id_fkey FOREIGN KEY (tower_id) REFERENCES project_towers(id) ON DELETE CASCADE;
alter table public.project_towers add constraint project_towers_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE;
alter table public.projects add constraint projects_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.quick_site_visits add constraint quick_site_visits_channel_partner_id_fkey FOREIGN KEY (channel_partner_id) REFERENCES channel_partners(id) ON DELETE CASCADE;
alter table public.quick_site_visits add constraint quick_site_visits_converted_to_lead_id_fkey FOREIGN KEY (converted_to_lead_id) REFERENCES leads(id);
alter table public.quick_site_visits add constraint quick_site_visits_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id);
alter table public.quick_site_visits add constraint quick_site_visits_presales_id_fkey FOREIGN KEY (presales_id) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.quick_site_visits add constraint quick_site_visits_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE;
alter table public.quick_site_visits add constraint quick_site_visits_sourcing_manager_id_fkey FOREIGN KEY (sourcing_manager_id) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.read_only_users add constraint read_only_users_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.role_permissions add constraint role_permissions_permission_id_fkey FOREIGN KEY (permission_id) REFERENCES permissions(id) ON DELETE CASCADE;
alter table public.role_permissions add constraint role_permissions_role_id_fkey FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE CASCADE;
alter table public.settings add constraint settings_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.sidebar_pins add constraint sidebar_pins_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.site_visits add constraint site_visits_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.site_visits add constraint site_visits_created_by_fkey FOREIGN KEY (created_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.site_visits add constraint site_visits_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE CASCADE;
alter table public.site_visits add constraint site_visits_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE RESTRICT;
alter table public.staff_targets add constraint staff_targets_assigned_by_fkey FOREIGN KEY (assigned_by) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.staff_targets add constraint staff_targets_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES user_profiles(id) ON DELETE CASCADE;
alter table public.target_completions add constraint target_completions_assigned_to_fkey FOREIGN KEY (assigned_to) REFERENCES user_profiles(id) ON DELETE CASCADE;
alter table public.target_completions add constraint target_completions_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE SET NULL;
alter table public.target_completions add constraint target_completions_staff_target_id_fkey FOREIGN KEY (staff_target_id) REFERENCES staff_targets(id) ON DELETE CASCADE;
alter table public.user_profiles add constraint user_profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
alter table public.user_profiles add constraint user_profiles_reports_to_fkey FOREIGN KEY (reports_to) REFERENCES user_profiles(id) ON DELETE SET NULL;
alter table public.user_project_assignments add constraint user_project_assignments_project_id_fkey FOREIGN KEY (project_id) REFERENCES projects(id) ON DELETE CASCADE;
alter table public.user_project_assignments add constraint user_project_assignments_role_id_fkey FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE SET NULL;
alter table public.user_project_assignments add constraint user_project_assignments_user_id_fkey FOREIGN KEY (user_id) REFERENCES user_profiles(id) ON DELETE CASCADE;
alter table public.user_roles add constraint user_roles_role_id_fkey FOREIGN KEY (role_id) REFERENCES roles(id) ON DELETE CASCADE;
alter table public.user_roles add constraint user_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES user_profiles(id) ON DELETE CASCADE;
alter table public.whatsapp_outbox add constraint whatsapp_outbox_campaign_id_fkey FOREIGN KEY (campaign_id) REFERENCES campaigns(id) ON DELETE SET NULL;
alter table public.whatsapp_outbox add constraint whatsapp_outbox_cp_lead_id_fkey FOREIGN KEY (cp_lead_id) REFERENCES cp_leads(id) ON DELETE SET NULL;
alter table public.whatsapp_outbox add constraint whatsapp_outbox_lead_id_fkey FOREIGN KEY (lead_id) REFERENCES leads(id) ON DELETE SET NULL;
alter table public.whatsapp_outbox add constraint whatsapp_outbox_quick_visit_id_fkey FOREIGN KEY (quick_visit_id) REFERENCES quick_site_visits(id) ON DELETE CASCADE;
CREATE UNIQUE INDEX idx_channel_partners_user_unique ON public.channel_partners USING btree (user_id) WHERE (user_id IS NOT NULL);
CREATE UNIQUE INDEX idx_cp_leads_verification_code ON public.cp_leads USING btree (verification_code) WHERE (verification_code IS NOT NULL);

alter sequence public.lead_remarks_seq_seq owned by public.lead_remarks.seq;

-- Functions
set check_function_bodies = off;
CREATE OR REPLACE FUNCTION public.assign_lead_number()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  NEW.lead_number := 'LD-' || LPAD(nextval('public.leads_lead_number_seq')::text, 5, '0');
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.calculate_attendance_late_minutes()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
    shift_start time := time '10:30';
    grace_cutoff time := time '10:45';
    check_in_time time;
begin

    if new.check_in is not null then
        check_in_time := (new.check_in at time zone 'Asia/Kolkata')::time;

        if check_in_time > grace_cutoff then

            new.late_minutes =
                extract(
                    epoch from (
                        check_in_time - shift_start
                    )
                )::integer / 60;

            if new.status = 'present' then
                new.status = 'late';
            end if;

        else
            new.late_minutes = 0;
        end if;

    end if;

    return new;

end;
$function$
;
CREATE OR REPLACE FUNCTION public.calculate_campaign_metrics()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin

    if new.clicks > 0 then
        -- Click metrics can be calculated by the reporting layer.
        -- Raw campaign data remains stored here.
        null;
    end if;

    return new;

end;
$function$
;
CREATE OR REPLACE FUNCTION public.calculate_cp_commission()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN

    -- Always calculate outstanding amount
    NEW.pending_amount =
        GREATEST(
            COALESCE(NEW.payable_amount, 0)
            - COALESCE(NEW.paid_amount, 0),
            0
        );

    /*
      Do NOT overwrite approval/rejection status
      when no payment has been made.
    */

    IF COALESCE(NEW.paid_amount, 0) <= 0 THEN

        -- Preserve APPROVED or REJECTED status
        IF NEW.status NOT IN ('approved', 'rejected') THEN
            NEW.status = 'pending';
        END IF;

    ELSIF NEW.paid_amount < NEW.payable_amount THEN

        NEW.status = 'partially_paid';

    ELSE

        NEW.status = 'paid';

    END IF;

    RETURN NEW;

END;
$function$
;
CREATE OR REPLACE FUNCTION public.calculate_inventory_total_price()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin

    new.total_price =
        coalesce(new.base_price, 0)
        + coalesce(new.plc_amount, 0)
        + coalesce(new.parking_amount, 0)
        + coalesce(new.other_charges, 0);

    return new;

end;
$function$
;
CREATE OR REPLACE FUNCTION public.can_manage_leads()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
    select public.current_user_has_role(
        array[
            'super_admin',
            'project_admin',
            'site_head',
            'sourcing_manager_tl',
            'sourcing_manager',
            'presales_tl',
            'presales',
            'closing_manager_tl',
            'closing_manager',
            'marketing_head',
            'marketing',
            'receptionist',
            'channel_partner'
        ]
    );
$function$
;
CREATE OR REPLACE FUNCTION public.can_manage_project(p_project_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
    result boolean;
begin

    if auth.uid() is null then
        return false;
    end if;

    if public.is_super_admin() then
        return true;
    end if;

    select exists (
        select 1
        from public.user_project_assignments upa
        join public.roles r
            on r.id = upa.role_id
        where upa.user_id = auth.uid()
        and upa.project_id = p_project_id
        and upa.is_active = true
        and r.name in (
            'project_admin',
            'site_head'
        )
        and (
            upa.assigned_until is null
            or upa.assigned_until >= current_date
        )
    )
    into result;

    return coalesce(result, false);

end;
$function$
;
CREATE OR REPLACE FUNCTION public.cap_lead_remarks()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  DELETE FROM public.lead_remarks
  WHERE lead_id = NEW.lead_id
    AND id NOT IN (
      SELECT id FROM public.lead_remarks
      WHERE lead_id = NEW.lead_id
      ORDER BY seq DESC
      LIMIT 5
    );
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.complete_target_on_booking()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_target_id uuid;
  v_date date;
BEGIN
  IF TG_OP = 'DELETE' THEN
    DELETE FROM public.target_completions WHERE source_type = 'booking' AND source_id = OLD.id;
    RETURN OLD;
  END IF;

  IF NEW.status::text IN ('cancelled','refunded') THEN
    DELETE FROM public.target_completions WHERE source_type = 'booking' AND source_id = NEW.id;
    RETURN NEW;
  END IF;

  IF NEW.status::text IN ('token_received','confirmed','agreement_pending','agreement_completed') AND NEW.closing_manager IS NOT NULL THEN
    v_date := COALESCE(NEW.booking_date::date, current_date);
    v_target_id := public.find_active_staff_target(NEW.closing_manager, 'closing_manager', v_date);
    IF v_target_id IS NOT NULL THEN
      INSERT INTO public.target_completions(staff_target_id, assigned_to, role, source_type, source_id, lead_id)
      VALUES (v_target_id, NEW.closing_manager, 'closing_manager', 'booking', NEW.id, NEW.lead_id)
      ON CONFLICT (source_type, source_id, role) DO NOTHING;
    END IF;
  END IF;
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.complete_target_on_site_visit()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_target_id uuid;
  v_date date := COALESCE(NEW.visit_at::date, NEW.created_at::date, current_date);
BEGIN
  -- Sourcing Manager target is driven solely by the lead's Visit Date (see
  -- sync_lead_visit_target_completions) -- a walk-in counts once it's a
  -- lead with a Visit Date, never twice.

  -- Presales target counts EVERY visit regardless of source -- unchanged.
  IF NEW.presales_id IS NOT NULL THEN
    v_target_id := public.find_active_staff_target(NEW.presales_id, 'presales', v_date);
    IF v_target_id IS NOT NULL THEN
      INSERT INTO public.target_completions(staff_target_id, assigned_to, role, source_type, source_id, lead_id)
      VALUES (v_target_id, NEW.presales_id, 'presales', 'site_visit', NEW.id, NEW.converted_to_lead_id)
      ON CONFLICT (source_type, source_id, role) DO NOTHING;
    END IF;
  END IF;

  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.current_user_has_role(p_roles text[])
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
    result boolean;
begin

    select exists (
        select 1
        from public.user_roles ur
        join public.roles r
            on r.id = ur.role_id
        where ur.user_id = auth.uid()
        and r.name = any(p_roles)
    )
    into result;

    return coalesce(result, false);

end;
$function$
;
CREATE OR REPLACE FUNCTION public.enforce_bulk_lead_status_only_update()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if is_super_admin() or current_user_has_role(array['receptionist']) then
    return new;
  end if;

  if old.bulk_upload_id is null then
    return new;
  end if;

  if (to_jsonb(new) - 'status' - 'updated_at') is distinct from (to_jsonb(old) - 'status' - 'updated_at') then
    raise exception 'Only the status field can be updated here.';
  end if;

  return new;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.enforce_cp_settlement_request_only()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if is_super_admin() or exists (
    select 1 from public.bookings b
    where b.id = new.booking_id
    and has_project_access(b.project_id)
    and current_user_has_role(array['site_head'])
  ) then
    return new;
  end if;

  if (to_jsonb(new) - 'settlement_requested_at' - 'invoice_number' - 'first_payment_received_at' - 'updated_at')
     is distinct from (to_jsonb(old) - 'settlement_requested_at' - 'invoice_number' - 'first_payment_received_at' - 'updated_at') then
    raise exception 'Only Super Admin or the project Site Head can change this record -- a Channel Partner can only request settlement or set their own invoice number.';
  end if;

  if new.settlement_requested_at is distinct from old.settlement_requested_at
     and old.first_payment_received_at is null then
    raise exception 'Settlement can only be requested after the first payment has been received on this booking.';
  end if;

  if old.invoice_number is not null and new.invoice_number is distinct from old.invoice_number then
    raise exception 'The invoice number has already been set for this record and cannot be changed.';
  end if;

  return new;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.enforce_cp_sourcing_manager_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if new.sourcing_manager is distinct from old.sourcing_manager
     and not current_user_has_role(array['super_admin', 'site_head']) then
    raise exception 'Only Super Admin or Site Head can change the Sourcing Manager allocated to a Channel Partner.';
  end if;
  return new;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.enforce_cp_status_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if new.status is distinct from old.status then
    if not public.is_super_admin() then
      raise exception 'Only Super Admin can activate or deactivate a Channel Partner.'
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.enforce_lead_source_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  if new.source is distinct from old.source then
    if not (public.is_super_admin() or public.current_user_has_role(array['site_head', 'receptionist'])) then
      raise exception 'Only Super Admin, Site Head, or Receptionist can change a lead''s source once it has been added.'
        using errcode = '42501';
    end if;
  end if;
  return new;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.expire_cp_lead_claims()
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
  update public.cp_leads
  set status = 'expired'
  where status = 'pending'
    and claim_expires_at is not null
    and claim_expires_at < now();

  update public.leads l
  set channel_partner_id = null
  from public.cp_leads cl
  where cl.lead_id = l.id
    and cl.status = 'expired'
    and cl.claim_expires_at < now()
    and l.channel_partner_id = cl.cp_id
    and l.status not in ('booking_done');
end;
$function$
;
CREATE OR REPLACE FUNCTION public.expire_quick_site_visits()
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
AS $function$
  UPDATE public.quick_site_visits
  SET status = 'expired'
  WHERE status = 'active'
    AND visit_at < now() - interval '24 hours';
$function$
;
CREATE OR REPLACE FUNCTION public.find_active_staff_target(p_user uuid, p_role text, p_date date)
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT id FROM public.staff_targets
  WHERE assigned_to = p_user AND role = p_role
    AND p_date BETWEEN period_start AND period_end
  ORDER BY period_start DESC
  LIMIT 1;
$function$
;
CREATE OR REPLACE FUNCTION public.get_current_channel_partner_id()
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  select id from public.channel_partners where user_id = auth.uid() limit 1;
$function$
;
CREATE OR REPLACE FUNCTION public.handle_new_user()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin

    insert into public.user_profiles (
        id,
        full_name,
        email,
        mobile
    )
    values (
        new.id,
        coalesce(
            new.raw_user_meta_data ->> 'full_name',
            split_part(coalesce(new.email, ''), '@', 1),
            'New User'
        ),
        new.email,
        new.phone
    )
    on conflict (id) do nothing;

    return new;

end;
$function$
;
CREATE OR REPLACE FUNCTION public.has_project_access(p_project_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
    result boolean;
begin

    if auth.uid() is null then
        return false;
    end if;

    if public.is_super_admin() then
        return true;
    end if;

    select exists (
        select 1
        from public.user_project_assignments upa
        where upa.user_id = auth.uid()
        and upa.project_id = p_project_id
        and upa.is_active = true
        and (
            upa.assigned_until is null
            or upa.assigned_until >= current_date
        )
    )
    into result;

    return coalesce(result, false);

end;
$function$
;
CREATE OR REPLACE FUNCTION public.is_authenticated()
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
    select auth.uid() is not null;
$function$
;
CREATE OR REPLACE FUNCTION public.is_read_only_user()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$ select exists (select 1 from public.read_only_users where user_id = auth.uid()); $function$
;
CREATE OR REPLACE FUNCTION public.is_super_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
    select public.current_user_has_role(
        array['super_admin']
    );
$function$
;
CREATE OR REPLACE FUNCTION public.log_lead_status_change()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO public.lead_status_history(lead_id, owner_id, old_status, new_status)
    VALUES (NEW.id, NEW.owner_id, NULL, NEW.status);
  ELSIF TG_OP = 'UPDATE' AND NEW.status IS DISTINCT FROM OLD.status THEN
    INSERT INTO public.lead_status_history(lead_id, owner_id, old_status, new_status)
    VALUES (NEW.id, NEW.owner_id, OLD.status, NEW.status);
  END IF;
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.normalize_phone(p text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case
    when p is null then null
    when length(regexp_replace(p, '[^0-9]', '', 'g')) = 12
         and left(regexp_replace(p, '[^0-9]', '', 'g'), 2) = '91'
      then right(regexp_replace(p, '[^0-9]', '', 'g'), 10)
    else regexp_replace(p, '[^0-9]', '', 'g')
  end;
$function$
;
CREATE OR REPLACE FUNCTION public.notify_booking_events()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_admins uuid[] := public.user_ids_with_roles(ARRAY['super_admin','site_head']);
BEGIN
  IF TG_OP = 'INSERT' THEN
    PERFORM public.notify_users(
      v_admins || ARRAY[NEW.closing_manager, NEW.sales_owner],
      'booking_created',
      'New booking ' || coalesce(NEW.booking_number, ''),
      coalesce(NEW.customer_name,'Customer') || ' — ₹' ||
        to_char(coalesce(NEW.total_agreement_value, NEW.booking_amount, 0), 'FM999,999,999'),
      'booking', NEW.id);
  ELSIF NEW.status::text = 'cancelled' AND OLD.status::text IS DISTINCT FROM 'cancelled' THEN
    PERFORM public.notify_users(
      v_admins || ARRAY[NEW.closing_manager, NEW.sales_owner],
      'booking_cancelled',
      'Booking cancelled',
      coalesce(NEW.booking_number,'Booking') || ' was cancelled. Reason: ' ||
        coalesce(NEW.cancellation_reason, 'not specified'),
      'booking', NEW.id);
  END IF;
  RETURN NULL;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.notify_bulk_upload_assignment()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  r record;
  v_file text;
BEGIN
  FOR r IN
    SELECT bulk_upload_id, assignee, count(*) AS n
    FROM (
      SELECT bulk_upload_id, unnest(ARRAY[owner_id, sourcing_manager_id, telecaller_id]) AS assignee
      FROM new_leads
      WHERE bulk_upload_id IS NOT NULL
    ) x
    WHERE assignee IS NOT NULL
    GROUP BY bulk_upload_id, assignee
  LOOP
    -- Dedupe: BulkUploadModal inserts in chunks, so without this guard one
    -- file would produce one notification per chunk for the same assignee.
    IF EXISTS (
      SELECT 1 FROM public.notifications
      WHERE user_id = r.assignee
        AND notification_type = 'bulk_upload_assignment'
        AND related_id = r.bulk_upload_id
        AND created_at > now() - interval '10 minutes'
    ) THEN
      CONTINUE;
    END IF;

    SELECT file_name INTO v_file FROM public.bulk_lead_uploads WHERE id = r.bulk_upload_id;
    PERFORM public.notify_users(
      ARRAY[r.assignee], 'bulk_upload_assignment',
      r.n || ' new leads assigned to you',
      'Bulk upload ' || coalesce(v_file, '') || ' assigned you ' || r.n || ' lead(s).',
      'bulk_upload', r.bulk_upload_id);
  END LOOP;
  RETURN NULL;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.notify_cp_request_submitted()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.notify_users(
    public.user_ids_with_roles(ARRAY['super_admin','site_head']),
    'cp_request', 'New CP request',
    '"' || coalesce(NEW.partner_name,'A partner') || '" submitted by ' ||
      coalesce(NEW.submitted_by_name,'a team member') || ' is awaiting approval.',
    'channel_partner_requests', NEW.id);
  RETURN NULL;
END; $function$
;
CREATE OR REPLACE FUNCTION public.notify_due_followups()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  r record;
  v_total integer := 0;
BEGIN
  FOR r IN
    SELECT f.assigned_to,
           count(*) AS n,
           count(*) FILTER (WHERE f.due_at < date_trunc('day', now())) AS overdue_n,
           (array_agg(f.id ORDER BY f.due_at ASC))[1] AS first_id
    FROM public.followups f
    WHERE f.assigned_to IS NOT NULL
      AND f.status IN ('pending','overdue','missed')
      AND f.due_at < (date_trunc('day', now() AT TIME ZONE 'Asia/Kolkata') + interval '1 day')
                      AT TIME ZONE 'Asia/Kolkata'
    GROUP BY f.assigned_to
  LOOP
    IF EXISTS (
      SELECT 1 FROM public.notifications n
      WHERE n.user_id = r.assigned_to
        AND n.notification_type = 'followups_due'
        AND n.created_at > now() - interval '20 hours'
    ) THEN
      CONTINUE;
    END IF;

    PERFORM public.notify_users(
      ARRAY[r.assigned_to], 'followups_due',
      r.n || ' follow-up(s) need attention',
      r.overdue_n || ' overdue, ' || (r.n - r.overdue_n) || ' due today.',
      'followup', r.first_id);
    v_total := v_total + 1;
  END LOOP;
  RETURN v_total;
END; $function$
;
CREATE OR REPLACE FUNCTION public.notify_lead_assignment()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_label text;
BEGIN
  IF TG_OP = 'INSERT' AND NEW.bulk_upload_id IS NOT NULL THEN
    RETURN NEW;
  END IF;

  v_label := coalesce(NEW.customer_name, 'Unnamed lead')
             || coalesce(' (' || NEW.lead_number || ')', '');

  IF NEW.owner_id IS NOT NULL
     AND (TG_OP = 'INSERT' OR NEW.owner_id IS DISTINCT FROM OLD.owner_id) THEN
    PERFORM public.notify_users(
      ARRAY[NEW.owner_id], 'lead_assigned',
      'Lead allocated to you',
      v_label || ' has been allocated to you.',
      'lead', NEW.id);
  END IF;

  IF NEW.sourcing_manager_id IS NOT NULL
     AND (TG_OP = 'INSERT' OR NEW.sourcing_manager_id IS DISTINCT FROM OLD.sourcing_manager_id) THEN
    PERFORM public.notify_users(
      ARRAY[NEW.sourcing_manager_id], 'lead_sourcing_assigned',
      'Lead tagged to you (Sourcing)',
      'You are the sourcing manager on ' || v_label || '.',
      'lead', NEW.id);
  END IF;

  IF NEW.telecaller_id IS NOT NULL
     AND (TG_OP = 'INSERT' OR NEW.telecaller_id IS DISTINCT FROM OLD.telecaller_id) THEN
    PERFORM public.notify_users(
      ARRAY[NEW.telecaller_id], 'lead_presales_assigned',
      'Lead assigned to you (Presales)',
      v_label || ' is assigned to you for calling.',
      'lead', NEW.id);
  END IF;

  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.notify_leave_review()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_user_id uuid;
BEGIN
  IF NEW.status IS NOT DISTINCT FROM OLD.status THEN RETURN NULL; END IF;
  IF NEW.status NOT IN ('approved', 'rejected') THEN RETURN NULL; END IF;

  SELECT user_id INTO v_user_id FROM public.employees WHERE id = NEW.employee_id;

  PERFORM public.notify_users(
    ARRAY[v_user_id], 'leave_' || NEW.status,
    CASE WHEN NEW.status = 'approved' THEN 'Leave request approved' ELSE 'Leave request rejected' END,
    'Your ' || coalesce(NEW.leave_type, 'leave') || ' request for ' ||
      to_char(NEW.start_date, 'DD Mon') || ' – ' || to_char(NEW.end_date, 'DD Mon YYYY') ||
      ' was ' || NEW.status || '.',
    'leave_request', NEW.id);
  RETURN NULL;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.notify_payment_recorded()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_b        record;
  v_admins   uuid[] := public.user_ids_with_roles(ARRAY['super_admin','site_head']);
  v_cp_user  uuid;
  v_prior    numeric;
BEGIN
  SELECT b.booking_number, b.closing_manager, b.sales_owner, b.channel_partner_id, b.customer_name
    INTO v_b
  FROM public.bookings b WHERE b.id = NEW.booking_id;

  PERFORM public.notify_users(
    v_admins || ARRAY[v_b.closing_manager],
    'payment_recorded',
    'Payment received',
    '₹' || to_char(coalesce(NEW.amount,0),'FM999,999,999') ||
      ' (' || coalesce(NEW.payment_type,'payment') || ') recorded on booking ' ||
      coalesce(v_b.booking_number, '') || '.',
    'payment', NEW.id);

  IF v_b.channel_partner_id IS NOT NULL AND NEW.status::text = 'paid' THEN
    SELECT coalesce(sum(p.amount),0) INTO v_prior
    FROM public.payments p
    WHERE p.booking_id = NEW.booking_id
      AND p.id <> NEW.id
      AND p.status::text = 'paid';

    IF v_prior = 0 THEN
      UPDATE public.cp_commissions
         SET first_payment_received_at = now()
       WHERE booking_id = NEW.booking_id
         AND first_payment_received_at IS NULL;

      SELECT cp.user_id INTO v_cp_user
      FROM public.channel_partners cp WHERE cp.id = v_b.channel_partner_id;

      PERFORM public.notify_users(
        ARRAY[v_cp_user], 'cp_settlement_eligible',
        'Settlement Available',
        'The first payment has been received for booking ' ||
          coalesce(v_b.booking_number, NEW.booking_id::text) ||
          '. You can now request your referral fee settlement.',
        'booking', NEW.booking_id);
    END IF;
  END IF;

  RETURN NULL;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.notify_quick_site_visit()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.notify_users(
    ARRAY[NEW.sourcing_manager_id, NEW.presales_id],
    'site_visit_logged', 'Site visit logged',
    coalesce(NEW.customer_name,'A visitor') || ' — visit on ' ||
      to_char(NEW.visit_at AT TIME ZONE 'Asia/Kolkata', 'DD Mon YYYY, HH12:MI AM') || '.',
    'quick_site_visit', NEW.id);
  RETURN NULL;
END; $function$
;
CREATE OR REPLACE FUNCTION public.notify_site_visit()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_lead record;
BEGIN
  IF TG_OP = 'UPDATE'
     AND NEW.assigned_to  IS NOT DISTINCT FROM OLD.assigned_to
     AND NEW.scheduled_at IS NOT DISTINCT FROM OLD.scheduled_at THEN
    RETURN NULL;
  END IF;

  SELECT customer_name, lead_number, owner_id INTO v_lead
  FROM public.leads WHERE id = NEW.lead_id;

  PERFORM public.notify_users(
    ARRAY[NEW.assigned_to, v_lead.owner_id],
    'site_visit_scheduled', 'Site visit scheduled',
    'Visit for ' || coalesce(v_lead.customer_name,'a lead') || ' on ' ||
      to_char(NEW.scheduled_at AT TIME ZONE 'Asia/Kolkata','DD Mon YYYY, HH12:MI AM') || '.',
    'site_visit', NEW.id);
  RETURN NULL;
END; $function$
;
CREATE OR REPLACE FUNCTION public.notify_target_assigned()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF TG_OP = 'INSERT' THEN
    PERFORM public.notify_users(ARRAY[NEW.assigned_to], 'target_assigned',
      'New target assigned',
      'Target of ' || NEW.target_count || ' ' || coalesce(NEW.role,'') ||
      ' for ' || to_char(NEW.period_start,'DD Mon') || ' – ' || to_char(NEW.period_end,'DD Mon YYYY') || '.',
      'staff_target', NEW.id);
  ELSIF NEW.target_count IS DISTINCT FROM OLD.target_count
     OR NEW.period_start IS DISTINCT FROM OLD.period_start
     OR NEW.period_end   IS DISTINCT FROM OLD.period_end THEN
    PERFORM public.notify_users(ARRAY[NEW.assigned_to], 'target_updated',
      'Your target was updated',
      'Now ' || NEW.target_count || ' for ' ||
      to_char(NEW.period_start,'DD Mon') || ' – ' || to_char(NEW.period_end,'DD Mon YYYY') || '.',
      'staff_target', NEW.id);
  END IF;
  RETURN NULL;
END; $function$
;
CREATE OR REPLACE FUNCTION public.notify_users(p_user_ids uuid[], p_type text, p_title text, p_message text, p_entity text, p_entity_id uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_count integer := 0;
BEGIN
  IF p_user_ids IS NULL OR array_length(p_user_ids, 1) IS NULL THEN
    RETURN 0;
  END IF;

  -- A notification failure (e.g. a stale user_id left over from an
  -- offboarded employee, or any other unexpected error) must NEVER block
  -- the real business transaction that triggered it -- so this is
  -- defensive on two levels: only insert for user_ids that still exist in
  -- user_profiles, and swallow any remaining error rather than propagate it.
  BEGIN
    INSERT INTO public.notifications
      (user_id, notification_type, title, message, related_entity, related_id, is_read)
    SELECT DISTINCT u, p_type, p_title, p_message, p_entity, p_entity_id, false
    FROM unnest(p_user_ids) AS u
    WHERE u IS NOT NULL
      AND u IS DISTINCT FROM auth.uid()
      AND EXISTS (SELECT 1 FROM public.user_profiles up WHERE up.id = u);

    GET DIAGNOSTICS v_count = ROW_COUNT;
  EXCEPTION WHEN OTHERS THEN
    RAISE WARNING 'notify_users failed (type=%, entity=%/%): %', p_type, p_entity, p_entity_id, SQLERRM;
    RETURN 0;
  END;

  RETURN v_count;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.notify_whatsapp_failed()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NEW.status <> 'failed' OR OLD.status IS NOT DISTINCT FROM 'failed' THEN
    RETURN NULL;
  END IF;
  PERFORM public.notify_users(
    ARRAY[NEW.created_by], 'whatsapp_failed', 'WhatsApp message failed',
    'Delivery to ' || coalesce(NEW.to_phone,'unknown') || ' failed after ' ||
      coalesce(NEW.attempts,0) || ' attempt(s): ' || left(coalesce(NEW.error,'unknown error'), 140),
    'whatsapp_outbox', NEW.id);
  RETURN NULL;
END; $function$
;
CREATE OR REPLACE FUNCTION public.offboard_employee(p_employee_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
    v_user_id uuid;
    v_is_admin boolean;
BEGIN
    -- 1. Check if caller is super admin
    SELECT EXISTS (
        SELECT 1 FROM public.user_roles ur
        JOIN public.roles r ON ur.role_id = r.id
        WHERE ur.user_id = auth.uid() AND r.name = 'super_admin'
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Only a super admin can offboard an employee';
    END IF;

    -- 2. Get the user_id from the employee record
    SELECT user_id INTO v_user_id
    FROM public.employees
    WHERE id = p_employee_id;

    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Employee not found or has no associated user account';
    END IF;

    -- 3. Update employees status to inactive
    UPDATE public.employees
    SET employment_status = 'inactive'
    WHERE id = p_employee_id;

    -- 4. Update user_profiles status to inactive
    UPDATE public.user_profiles
    SET status = 'inactive'
    WHERE id = v_user_id;

    -- 5. Revoke roles
    DELETE FROM public.user_roles
    WHERE user_id = v_user_id;

    -- 6. Revoke project assignments
    DELETE FROM public.user_project_assignments
    WHERE user_id = v_user_id;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.prevent_duplicate_channel_partner_mobile()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  normalized text;
  normalized_alt text;
  existing_id uuid;
  existing_name text;
begin
  normalized := public.normalize_phone(new.mobile);
  normalized_alt := public.normalize_phone(new.alternate_mobile);

  if normalized is not null and normalized <> '' then
    select id, name into existing_id, existing_name
    from public.channel_partners
    where public.normalize_phone(mobile) = normalized
       or (normalized_alt is not null and public.normalize_phone(alternate_mobile) = normalized)
    limit 1;

    if existing_id is not null then
      raise exception 'This mobile number is already registered to Channel Partner "%" (id %). Duplicate Channel Partner registrations are not allowed.', existing_name, existing_id
        using errcode = '23505';
    end if;
  end if;

  if normalized_alt is not null and normalized_alt <> '' then
    select id, name into existing_id, existing_name
    from public.channel_partners
    where public.normalize_phone(mobile) = normalized_alt
       or public.normalize_phone(alternate_mobile) = normalized_alt
    limit 1;

    if existing_id is not null then
      raise exception 'This alternate mobile number is already registered to Channel Partner "%" (id %). Duplicate Channel Partner registrations are not allowed.', existing_name, existing_id
        using errcode = '23505';
    end if;
  end if;

  return new;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.prevent_duplicate_lead_phone()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  normalized text;
  existing record;
begin
  normalized := public.normalize_phone(new.mobile);

  if normalized is null or normalized = '' then
    return new;
  end if;

  select id, lead_number, status, bulk_upload_id into existing
  from public.leads
  where public.normalize_phone(mobile) = normalized
    and project_id is not distinct from new.project_id
  order by (bulk_upload_id is null) desc, created_at
  limit 1;

  if existing.id is not null then
    -- A manually created lead (site visit / channel partner / walk-in) may
    -- replace an UNTOUCHED bulk-uploaded copy of the same number: still
    -- "New" and no follow-up, visit, booking, call, note or remark logged.
    -- Bulk uploads themselves never replace anything.
    if new.bulk_upload_id is null
       and existing.bulk_upload_id is not null
       and existing.status = 'new'
       and not exists (select 1 from public.followups where lead_id = existing.id)
       and not exists (select 1 from public.site_visits where lead_id = existing.id)
       and not exists (select 1 from public.bookings where lead_id = existing.id)
       and not exists (select 1 from public.call_logs where lead_id = existing.id)
       and not exists (select 1 from public.lead_notes where lead_id = existing.id)
       and not exists (select 1 from public.lead_remarks where lead_id = existing.id)
       and not exists (select 1 from public.meetings where lead_id = existing.id)
       and not exists (select 1 from public.cp_leads where lead_id = existing.id)
    then
      delete from public.leads where id = existing.id;
      return new;
    end if;

    raise exception 'A lead with this mobile number already exists for this project (lead %). Duplicate submissions are not allowed.', existing.lead_number
      using errcode = '23505';
  end if;

  return new;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.recompute_lead_booking_status(p_lead_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_cur text;
  v_has_confirmed boolean;
  v_has_draft boolean;
  v_prev text;
BEGIN
  IF p_lead_id IS NULL THEN RETURN; END IF;
  SELECT status::text INTO v_cur FROM public.leads WHERE id = p_lead_id;
  IF v_cur IS NULL THEN RETURN; END IF;

  SELECT EXISTS (SELECT 1 FROM public.bookings b WHERE b.lead_id = p_lead_id AND b.status::text IN ('token_received','confirmed','agreement_pending','agreement_completed')),
         EXISTS (SELECT 1 FROM public.bookings b WHERE b.lead_id = p_lead_id AND b.status::text = 'draft')
    INTO v_has_confirmed, v_has_draft;

  IF v_has_confirmed THEN
    IF v_cur <> 'booking_done' THEN UPDATE public.leads SET status = 'booking_done' WHERE id = p_lead_id; END IF;
  ELSIF v_has_draft THEN
    IF v_cur <> 'hold' THEN UPDATE public.leads SET status = 'hold' WHERE id = p_lead_id; END IF;
  ELSIF v_cur IN ('hold','booking_done') THEN
    -- No live booking left (cancelled / deleted): put the lead back to the
    -- status it had before the booking touched it.
    SELECT h.old_status::text INTO v_prev
    FROM public.lead_status_history h
    WHERE h.lead_id = p_lead_id AND h.new_status::text IN ('hold','booking_done')
      AND h.old_status IS NOT NULL AND h.old_status::text NOT IN ('hold','booking_done')
    ORDER BY h.changed_at DESC LIMIT 1;
    UPDATE public.leads SET status = COALESCE(v_prev, 'interested')::public.lead_status WHERE id = p_lead_id;
  END IF;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.release_inventory_after_booking_cancel()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin

    if new.status = 'cancelled'
       and old.status <> 'cancelled' then

        update public.project_inventory
        set
            status = 'available',
            hold_by = null,
            hold_at = null,
            hold_until = null,
            hold_reason = null,
            updated_at = now()
        where id = new.inventory_id;

    end if;

    return new;

end;
$function$
;
CREATE OR REPLACE FUNCTION public.set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
begin
    new.updated_at = now();
    return new;
end;
$function$
;
CREATE OR REPLACE FUNCTION public.shares_project_with_me(p_project_id uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
    result boolean;
begin
    if auth.uid() is null then
        return false;
    end if;

    select exists (
        select 1
        from public.user_project_assignments upa
        where upa.user_id = auth.uid()
        and upa.project_id = p_project_id
        and upa.is_active = true
        and (upa.assigned_until is null or upa.assigned_until >= current_date)
    )
    into result;

    return coalesce(result, false);
end;
$function$
;
CREATE OR REPLACE FUNCTION public.sync_followup_from_lead()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_creator uuid;
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.next_followup_at IS NULL OR NEW.bulk_upload_id IS NOT NULL THEN
      RETURN NEW;
    END IF;
  ELSIF TG_OP = 'UPDATE' THEN
    IF NEW.next_followup_at IS NULL THEN
      RETURN NEW;
    END IF;
    IF NEW.next_followup_at IS NOT DISTINCT FROM OLD.next_followup_at THEN
      RETURN NEW;
    END IF;
  END IF;

  v_creator := coalesce(auth.uid(), NEW.created_by, NEW.owner_id);

  -- Reschedule an already-open follow-up for this lead rather than piling
  -- up a new pending row every time the date is edited.
  UPDATE public.followups
     SET due_at = NEW.next_followup_at, updated_at = now()
   WHERE lead_id = NEW.id AND status = 'pending';

  IF NOT FOUND THEN
    INSERT INTO public.followups (lead_id, due_at, status, created_by, assigned_to)
    VALUES (NEW.id, NEW.next_followup_at, 'pending', v_creator, coalesce(NEW.owner_id, v_creator));
  END IF;

  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.sync_lead_status_on_booking()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF TG_OP = 'DELETE' THEN
    PERFORM public.recompute_lead_booking_status(OLD.lead_id);
    RETURN OLD;
  END IF;
  PERFORM public.recompute_lead_booking_status(NEW.lead_id);
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.sync_lead_visit_target_completions(p_lead_id uuid DEFAULT NULL::uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_count integer;
BEGIN
  DELETE FROM public.target_completions tc
  WHERE tc.role = 'sourcing_manager'
    AND (p_lead_id IS NULL OR tc.source_id = p_lead_id OR tc.lead_id = p_lead_id)
    AND NOT EXISTS (
      SELECT 1 FROM public.leads l
      WHERE l.id = tc.source_id
        AND l.id = tc.lead_id
        AND l.visit_date IS NOT NULL
        AND l.visit_date::date <= current_date
        AND l.channel_partner_id IS NOT NULL
        AND l.sourcing_manager_id = tc.assigned_to
        AND public.find_active_staff_target(l.sourcing_manager_id, 'sourcing_manager', l.visit_date::date) = tc.staff_target_id
    );

  WITH candidates AS (
    SELECT l.id AS lead_id, l.sourcing_manager_id, l.visit_date::date AS vdate,
           public.find_active_staff_target(l.sourcing_manager_id, 'sourcing_manager', l.visit_date::date) AS target_id
    FROM public.leads l
    WHERE (p_lead_id IS NULL OR l.id = p_lead_id)
      AND l.visit_date IS NOT NULL
      AND l.visit_date::date <= current_date
      AND l.sourcing_manager_id IS NOT NULL
      AND l.channel_partner_id IS NOT NULL
  ), ins AS (
    INSERT INTO public.target_completions(staff_target_id, assigned_to, role, source_type, source_id, lead_id, completed_at)
    SELECT c.target_id, c.sourcing_manager_id, 'sourcing_manager', 'site_visit', c.lead_id, c.lead_id, c.vdate::timestamptz
    FROM candidates c
    WHERE c.target_id IS NOT NULL
    ON CONFLICT (source_type, source_id, role) DO NOTHING
    RETURNING 1
  )
  SELECT count(*) INTO v_count FROM ins;
  RETURN v_count;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.trg_lead_visit_target()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.sync_lead_visit_target_completions(NEW.id);
  RETURN NEW;
END;
$function$
;
CREATE OR REPLACE FUNCTION public.update_inventory_after_booking()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin

    if new.status in (
        'token_received',
        'confirmed',
        'agreement_pending',
        'agreement_completed'
    ) then

        update public.project_inventory
        set
            status = 'booked',
            hold_by = null,
            hold_at = null,
            hold_until = null,
            hold_reason = null,
            updated_at = now()
        where id = new.inventory_id;

    end if;

    return new;

end;
$function$
;
CREATE OR REPLACE FUNCTION public.user_ids_with_roles(p_roles text[])
 RETURNS uuid[]
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT coalesce(array_agg(DISTINCT ur.user_id), '{}'::uuid[])
  FROM public.user_roles ur
  JOIN public.roles r ON r.id = ur.role_id
  JOIN public.user_profiles up ON up.id = ur.user_id
  WHERE r.name = ANY(p_roles)
    AND up.status = 'active';
$function$
;
CREATE OR REPLACE FUNCTION public.validate_booking_inventory()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare
    current_inventory_status public.inventory_status;
begin

    select status
    into current_inventory_status
    from public.project_inventory
    where id = new.inventory_id
    for update;

    if current_inventory_status is null then
        raise exception 'Inventory unit does not exist.';
    end if;

    if current_inventory_status not in ('available', 'hold') then
        raise exception
            'This inventory unit is not available for booking. Current status: %',
            current_inventory_status;
    end if;

    return new;

end;
$function$
;
CREATE OR REPLACE FUNCTION public.write_audit_log(p_action text, p_entity_type text, p_entity_id uuid, p_old_data jsonb DEFAULT NULL::jsonb, p_new_data jsonb DEFAULT NULL::jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
declare
    v_id uuid;
begin

    insert into public.audit_logs (
        user_id,
        action,
        entity_type,
        entity_id,
        old_data,
        new_data
    )
    values (
        auth.uid(),
        p_action,
        p_entity_type,
        p_entity_id,
        p_old_data,
        p_new_data
    )
    returning id into v_id;

    return v_id;

end;
$function$
;
set check_function_bodies = on;

-- Views
create or replace view public.closing_manager_kra with (security_invoker = true) as SELECT id AS staff_target_id,
    assigned_to,
    period_start,
    period_end,
    ( SELECT count(*) AS count
           FROM leads l
          WHERE ((l.owner_id = st.assigned_to) AND (l.visit_date IS NOT NULL) AND (l.visit_date >= st.period_start) AND (l.visit_date <= LEAST(st.period_end, CURRENT_DATE)))) AS visits_attended,
    ( SELECT count(*) AS count
           FROM target_completions tc
          WHERE ((tc.staff_target_id = st.id) AND (tc.role = 'closing_manager'::text))) AS bookings_closed
   FROM staff_targets st
  WHERE (role = 'closing_manager'::text);
create or replace view public.staff_target_progress with (security_invoker = true) as SELECT st.id,
    st.assigned_to,
    st.role,
    st.target_count,
    st.period_start,
    st.period_end,
    st.assigned_by,
    st.created_at,
    st.updated_at,
    COALESCE(tc.completed_count, (0)::bigint) AS completed_count,
    (st.target_count - COALESCE(tc.completed_count, (0)::bigint)) AS remaining_count
   FROM (staff_targets st
     LEFT JOIN ( SELECT target_completions.staff_target_id,
            count(*) AS completed_count
           FROM target_completions
          GROUP BY target_completions.staff_target_id) tc ON ((tc.staff_target_id = st.id)));

-- Triggers
CREATE TRIGGER assign_lead_number_trigger BEFORE INSERT ON public.leads FOR EACH ROW EXECUTE FUNCTION assign_lead_number();
CREATE TRIGGER calculate_attendance_late_minutes_trigger BEFORE INSERT OR UPDATE ON public.attendance FOR EACH ROW EXECUTE FUNCTION calculate_attendance_late_minutes();
CREATE TRIGGER calculate_campaign_metrics_trigger BEFORE INSERT OR UPDATE ON public.campaigns FOR EACH ROW EXECUTE FUNCTION calculate_campaign_metrics();
CREATE TRIGGER calculate_cp_commission_trigger BEFORE INSERT OR UPDATE ON public.cp_commissions FOR EACH ROW EXECUTE FUNCTION calculate_cp_commission();
CREATE TRIGGER calculate_inventory_total_price_trigger BEFORE INSERT OR UPDATE ON public.project_inventory FOR EACH ROW EXECUTE FUNCTION calculate_inventory_total_price();
CREATE TRIGGER cap_lead_remarks_trigger AFTER INSERT ON public.lead_remarks FOR EACH ROW EXECUTE FUNCTION cap_lead_remarks();
CREATE TRIGGER enforce_bulk_lead_status_only_update_trigger BEFORE UPDATE ON public.leads FOR EACH ROW EXECUTE FUNCTION enforce_bulk_lead_status_only_update();
CREATE TRIGGER enforce_cp_settlement_request_only_trigger BEFORE UPDATE ON public.cp_commissions FOR EACH ROW EXECUTE FUNCTION enforce_cp_settlement_request_only();
CREATE TRIGGER enforce_cp_sourcing_manager_change_trigger BEFORE UPDATE ON public.channel_partners FOR EACH ROW EXECUTE FUNCTION enforce_cp_sourcing_manager_change();
CREATE TRIGGER enforce_cp_status_change_trigger BEFORE UPDATE ON public.channel_partners FOR EACH ROW EXECUTE FUNCTION enforce_cp_status_change();
CREATE TRIGGER enforce_lead_source_change_trigger BEFORE UPDATE ON public.leads FOR EACH ROW EXECUTE FUNCTION enforce_lead_source_change();
CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION handle_new_user();
CREATE TRIGGER prevent_duplicate_cp_mobile_trigger BEFORE INSERT ON public.channel_partners FOR EACH ROW EXECUTE FUNCTION prevent_duplicate_channel_partner_mobile();
CREATE TRIGGER prevent_duplicate_lead_phone_trigger BEFORE INSERT ON public.leads FOR EACH ROW EXECUTE FUNCTION prevent_duplicate_lead_phone();
CREATE TRIGGER release_inventory_after_booking_cancel_trigger AFTER UPDATE ON public.bookings FOR EACH ROW EXECUTE FUNCTION release_inventory_after_booking_cancel();
CREATE TRIGGER set_attendance_updated_at BEFORE UPDATE ON public.attendance FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_booking_documents_updated_at BEFORE UPDATE ON public.booking_documents FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_bookings_updated_at BEFORE UPDATE ON public.bookings FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_campaigns_updated_at BEFORE UPDATE ON public.campaigns FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_channel_partners_updated_at BEFORE UPDATE ON public.channel_partners FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_cp_commissions_updated_at BEFORE UPDATE ON public.cp_commissions FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_cp_outreach_updated_at BEFORE UPDATE ON public.cp_outreach FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_documents_updated_at BEFORE UPDATE ON public.documents FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_employees_updated_at BEFORE UPDATE ON public.employees FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_followups_updated_at BEFORE UPDATE ON public.followups FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_leads_updated_at BEFORE UPDATE ON public.leads FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_meetings_updated_at BEFORE UPDATE ON public.meetings FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_payments_updated_at BEFORE UPDATE ON public.payments FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_personal_expenses_updated_at BEFORE UPDATE ON public.personal_expenses FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_project_floors_updated_at BEFORE UPDATE ON public.project_floors FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_project_inventory_updated_at BEFORE UPDATE ON public.project_inventory FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_project_towers_updated_at BEFORE UPDATE ON public.project_towers FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_projects_updated_at BEFORE UPDATE ON public.projects FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_roles_updated_at BEFORE UPDATE ON public.roles FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_settings_updated_at BEFORE UPDATE ON public.settings FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_site_visits_updated_at BEFORE UPDATE ON public.site_visits FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_user_profiles_updated_at BEFORE UPDATE ON public.user_profiles FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER set_user_project_assignments_updated_at BEFORE UPDATE ON public.user_project_assignments FOR EACH ROW EXECUTE FUNCTION set_updated_at();
CREATE TRIGGER trg_complete_target_on_booking AFTER INSERT OR DELETE OR UPDATE OF status ON public.bookings FOR EACH ROW EXECUTE FUNCTION complete_target_on_booking();
CREATE TRIGGER trg_complete_target_on_site_visit AFTER INSERT ON public.quick_site_visits FOR EACH ROW EXECUTE FUNCTION complete_target_on_site_visit();
CREATE TRIGGER trg_lead_visit_target AFTER INSERT OR UPDATE OF visit_date, sourcing_manager_id, channel_partner_id ON public.leads FOR EACH ROW EXECUTE FUNCTION trg_lead_visit_target();
CREATE TRIGGER trg_log_lead_status_change AFTER INSERT OR UPDATE ON public.leads FOR EACH ROW EXECUTE FUNCTION log_lead_status_change();
CREATE TRIGGER trg_notify_booking_events AFTER INSERT OR UPDATE OF status ON public.bookings FOR EACH ROW EXECUTE FUNCTION notify_booking_events();
CREATE TRIGGER trg_notify_bulk_upload_assignment AFTER INSERT ON public.leads REFERENCING NEW TABLE AS new_leads FOR EACH STATEMENT EXECUTE FUNCTION notify_bulk_upload_assignment();
CREATE TRIGGER trg_notify_cp_request_submitted AFTER INSERT ON public.channel_partner_requests FOR EACH ROW EXECUTE FUNCTION notify_cp_request_submitted();
CREATE TRIGGER trg_notify_lead_assignment AFTER INSERT OR UPDATE OF owner_id, sourcing_manager_id, telecaller_id ON public.leads FOR EACH ROW EXECUTE FUNCTION notify_lead_assignment();
CREATE TRIGGER trg_notify_leave_review AFTER UPDATE OF status ON public.leave_requests FOR EACH ROW EXECUTE FUNCTION notify_leave_review();
CREATE TRIGGER trg_notify_payment_recorded AFTER INSERT ON public.payments FOR EACH ROW EXECUTE FUNCTION notify_payment_recorded();
CREATE TRIGGER trg_notify_quick_site_visit AFTER INSERT ON public.quick_site_visits FOR EACH ROW EXECUTE FUNCTION notify_quick_site_visit();
CREATE TRIGGER trg_notify_site_visit AFTER INSERT OR UPDATE OF assigned_to, scheduled_at ON public.site_visits FOR EACH ROW EXECUTE FUNCTION notify_site_visit();
CREATE TRIGGER trg_notify_target_assigned AFTER INSERT OR UPDATE OF target_count, period_start, period_end ON public.staff_targets FOR EACH ROW EXECUTE FUNCTION notify_target_assigned();
CREATE TRIGGER trg_notify_whatsapp_failed AFTER UPDATE OF status ON public.whatsapp_outbox FOR EACH ROW EXECUTE FUNCTION notify_whatsapp_failed();
CREATE TRIGGER trg_sync_followup_from_lead AFTER INSERT OR UPDATE OF next_followup_at ON public.leads FOR EACH ROW EXECUTE FUNCTION sync_followup_from_lead();
CREATE TRIGGER trg_sync_lead_status_on_booking AFTER INSERT OR DELETE OR UPDATE OF status ON public.bookings FOR EACH ROW EXECUTE FUNCTION sync_lead_status_on_booking();
CREATE TRIGGER update_inventory_after_booking_trigger AFTER INSERT OR UPDATE ON public.bookings FOR EACH ROW EXECUTE FUNCTION update_inventory_after_booking();
CREATE TRIGGER validate_booking_inventory_trigger BEFORE INSERT ON public.bookings FOR EACH ROW EXECUTE FUNCTION validate_booking_inventory();

insert into public.roles (name, display_name) values ('channel_partner','Channel Partner'), ('closing_manager_tl','Closing Manager TL'), ('closing_manager','Closing Manager'), ('crm','CRM'), ('marketing_head','Marketing Head'), ('marketing','Marketing'), ('presales_tl','Presales TL'), ('presales','Presales'), ('project_admin','Project Admin'), ('receptionist','Receptionist'), ('site_head','Site Head'), ('sourcing_manager_tl','Sourcing Manager TL'), ('sourcing_manager','Sourcing Manager'), ('super_admin','Super Admin') on conflict (name) do nothing;

do $$ declare t text; begin foreach t in array array['leads','notifications','projects','quick_site_visits','user_project_assignments','user_roles','whatsapp_outbox','whatsapp_session'] loop begin execute format('alter publication supabase_realtime add table public.%I', t); exception when others then null; end; end loop; end $$;
