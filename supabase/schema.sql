create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 role text not null default 'staff' check(role in ('admin','staff')),
 created_at timestamptz default now()
);
create table if not exists public.workers (
 id uuid primary key default gen_random_uuid(),
 labour_id text not null, passport_number text not null, phone_number text not null,
 lmis_imported boolean not null default false, musaned_imported boolean not null default false,
 yellow_card_status text not null default 'PENDING',
 medical_status text not null default 'PENDING', medical_date date, tasheer_date date,
 embassy_status text not null default 'PENDING', embassy_follow_up date,
 visa_status text not null default 'PENDING', contract_lmis boolean not null default false,
 contract_fmol boolean not null default false, qr_issued boolean not null default false,
 ticket_issued boolean not null default false, notes text, created_by uuid references auth.users(id),
 created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
 unique(labour_id,passport_number)
);
alter table public.profiles enable row level security;
alter table public.workers enable row level security;
create policy "profile read own" on public.profiles for select to authenticated using(id=auth.uid());
create policy "staff read shared workers" on public.workers for select to authenticated using(true);
create policy "staff add workers" on public.workers for insert to authenticated with check(created_by=auth.uid());
create policy "staff update shared workers" on public.workers for update to authenticated using(true) with check(true);
create or replace function public.create_profile_for_new_user()
returns trigger language plpgsql security definer set search_path=public as $$
begin insert into public.profiles(id,role) values(new.id,'staff') on conflict do nothing; return new; end; $$;
drop trigger if exists after_auth_user_created on auth.users;
create trigger after_auth_user_created after insert on auth.users for each row execute procedure public.create_profile_for_new_user();
-- Create the first admin in Supabase Authentication, then promote their profile:
-- update public.profiles set role='admin' where id='AUTH_USER_UUID';
