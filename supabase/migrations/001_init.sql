-- KosFinder v1 initial schema and RLS policies
-- Tables: public.profiles, public.kos
-- Storage bucket: kos-photos

-- 1. Profiles table (1:1 with auth.users)
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  role text not null check (role in ('seeker', 'owner')),
  phone text,
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "profiles_select_own"
  on public.profiles
  for select
  to authenticated
  using (auth.uid() = id);

create policy "profiles_update_own_without_role_change"
  on public.profiles
  for update
  to authenticated
  using (auth.uid() = id)
  with check (
    auth.uid() = id
    and role = (select p.role from public.profiles p where p.id = auth.uid())
  );

-- Automatically create profile row on user registration
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  requested_role text;
begin
  requested_role := coalesce(new.raw_user_meta_data ->> 'role', 'seeker');
  if requested_role not in ('seeker', 'owner') then
    requested_role := 'seeker';
  end if;

  insert into public.profiles (id, full_name, role, phone)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    requested_role,
    new.raw_user_meta_data ->> 'phone'
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 2. Kos table
create table if not exists public.kos (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  type text not null check (type in ('putra', 'putri', 'campur')),
  monthly_price integer not null check (monthly_price > 0),
  city text not null,
  district text not null,
  address text not null,
  description text not null,
  facilities text[] not null default '{}',
  contact_phone text not null,
  available_rooms integer not null default 0 check (available_rooms >= 0),
  status text not null default 'tersedia' check (status in ('tersedia', 'penuh', 'nonaktif')),
  photo_urls text[] not null default '{}' check (cardinality(photo_urls) <= 5),
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_kos_active_status
  on public.kos (status, deleted_at, city, district, type, monthly_price);

create index if not exists idx_kos_owner_id
  on public.kos (owner_id, deleted_at);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists trg_kos_set_updated_at on public.kos;
create trigger trg_kos_set_updated_at
  before update on public.kos
  for each row execute function public.set_updated_at();

alter table public.kos enable row level security;

-- Public (Seeker guest or logged-in) can read active kos (tersedia & penuh), excluding nonaktif and soft-deleted
create policy "kos_select_public_active"
  on public.kos
  for select
  to anon, authenticated
  using (
    deleted_at is null
    and status in ('tersedia', 'penuh')
  );

-- Owners can also read their own non-deleted kos including status 'nonaktif'
create policy "kos_select_owner_own"
  on public.kos
  for select
  to authenticated
  using (
    auth.uid() = owner_id
    and deleted_at is null
  );

-- Only users with role 'owner' can insert kos for themselves
create policy "kos_insert_owner_only"
  on public.kos
  for insert
  to authenticated
  with check (
    auth.uid() = owner_id
    and exists (
      select 1
      from public.profiles p
      where p.id = auth.uid()
        and p.role = 'owner'
    )
  );

-- Only the owning 'owner' can update or soft-delete their non-deleted kos
create policy "kos_update_owner_own"
  on public.kos
  for update
  to authenticated
  using (
    auth.uid() = owner_id
    and deleted_at is null
    and exists (
      select 1
      from public.profiles p
      where p.id = auth.uid()
        and p.role = 'owner'
    )
  )
  with check (
    auth.uid() = owner_id
    and exists (
      select 1
      from public.profiles p
      where p.id = auth.uid()
        and p.role = 'owner'
    )
  );

-- 3. Storage bucket and RLS for kos photos (max 5 URLs enforced on public.kos)
insert into storage.buckets (id, name, public)
values ('kos-photos', 'kos-photos', true)
on conflict (id) do nothing;

create policy "kos_photos_public_read"
  on storage.objects
  for select
  to public
  using (bucket_id = 'kos-photos');

create policy "kos_photos_owner_insert"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'kos-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (
      select 1
      from public.profiles p
      where p.id = auth.uid()
        and p.role = 'owner'
    )
  );

create policy "kos_photos_owner_update"
  on storage.objects
  for update
  to authenticated
  using (
    bucket_id = 'kos-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (
      select 1
      from public.profiles p
      where p.id = auth.uid()
        and p.role = 'owner'
    )
  )
  with check (
    bucket_id = 'kos-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "kos_photos_owner_delete"
  on storage.objects
  for delete
  to authenticated
  using (
    bucket_id = 'kos-photos'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (
      select 1
      from public.profiles p
      where p.id = auth.uid()
        and p.role = 'owner'
    )
  );
