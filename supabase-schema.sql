-- Maa Jwalpa Taxi Service: run this entire file in Supabase SQL Editor.
-- Create one Supabase project dedicated to this taxi website.

create extension if not exists pgcrypto;

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.site_settings (
  id integer primary key default 1 check (id = 1),
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

insert into public.site_settings (id, data) values (1, '{
  "business_name":"Maa Jwalpa Taxi Service",
  "phone":"8126277545",
  "whatsapp":"918126277545",
  "location":"Dehradun, Uttarakhand, India",
  "tagline":"Your Journey, Our Responsibility.",
  "hero_title":"Every journey begins with the right ride.",
  "hero_text":"Local rides, outstation trips and Uttarakhand tours — travel comfortably with Maa Jwalpa Taxi Service.",
  "services":"Local Taxi\nOutstation Trips\nAirport Transfers\nPilgrimage Tours",
  "routes":"Mussoorie\nRishikesh\nHaridwar\nDelhi\nChar Dham Yatra\nUttarakhand Hill Stations"
}'::jsonb) on conflict (id) do nothing;

create table if not exists public.vehicles (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null default '',
  seats text not null default '',
  description text not null default '',
  image_url text not null default '',
  active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

insert into public.vehicles (name, category, seats, description, image_url, sort_order)
select * from (values
 ('5-Seater Cars','5 SEATER','5','A practical choice for small families and everyday travel.','https://images.unsplash.com/photo-1552519507-da3b142c6e3d?auto=format&fit=crop&w=700&q=80',1),
 ('Ertiga & Similar','7 SEATER','7','Extra room for family outings and small groups.','https://images.unsplash.com/photo-1511919884226-fd3cad34687c?auto=format&fit=crop&w=700&q=80',2),
 ('Innova / Crysta','PREMIUM MUV','7','A comfortable option for longer journeys and family trips.','https://images.unsplash.com/photo-1563720223185-11003d516935?auto=format&fit=crop&w=700&q=80',3),
 ('Traveller','GROUP TRAVEL','12+','For larger groups, tours and pilgrimage travel.','https://images.unsplash.com/photo-1544620347-c4fd4a3d5957?auto=format&fit=crop&w=700&q=80',4)
) as v(name,category,seats,description,image_url,sort_order)
where not exists (select 1 from public.vehicles);

create table if not exists public.gallery (
  id uuid primary key default gen_random_uuid(),
  title text not null default '',
  image_url text not null,
  created_at timestamptz not null default now()
);

alter table public.admin_users enable row level security;
alter table public.site_settings enable row level security;
alter table public.vehicles enable row level security;
alter table public.gallery enable row level security;

create policy "Admins can read own admin row" on public.admin_users
for select to authenticated using (user_id = auth.uid());

create policy "Public can read site settings" on public.site_settings
for select to anon, authenticated using (true);
create policy "Admins can update site settings" on public.site_settings
for update to authenticated using (exists (select 1 from public.admin_users a where a.user_id = auth.uid()))
with check (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));

create policy "Public can read active vehicles" on public.vehicles
for select to anon, authenticated using (active = true or exists (select 1 from public.admin_users a where a.user_id = auth.uid()));
create policy "Admins can insert vehicles" on public.vehicles
for insert to authenticated with check (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));
create policy "Admins can update vehicles" on public.vehicles
for update to authenticated using (exists (select 1 from public.admin_users a where a.user_id = auth.uid()))
with check (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));
create policy "Admins can delete vehicles" on public.vehicles
for delete to authenticated using (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));

create policy "Public can read gallery" on public.gallery
for select to anon, authenticated using (true);
create policy "Admins can add gallery items" on public.gallery
for insert to authenticated with check (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));
create policy "Admins can delete gallery items" on public.gallery
for delete to authenticated using (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('taxi-photos','taxi-photos',true,10485760,array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

create policy "Public can view taxi photos" on storage.objects
for select to anon, authenticated using (bucket_id = 'taxi-photos');
create policy "Admins can upload taxi photos" on storage.objects
for insert to authenticated with check (
  bucket_id = 'taxi-photos' and exists (select 1 from public.admin_users a where a.user_id = auth.uid())
);
create policy "Admins can update taxi photos" on storage.objects
for update to authenticated using (
  bucket_id = 'taxi-photos' and exists (select 1 from public.admin_users a where a.user_id = auth.uid())
) with check (
  bucket_id = 'taxi-photos' and exists (select 1 from public.admin_users a where a.user_id = auth.uid())
);
create policy "Admins can delete taxi photos" on storage.objects
for delete to authenticated using (
  bucket_id = 'taxi-photos' and exists (select 1 from public.admin_users a where a.user_id = auth.uid())
);

-- After creating the owner account in Authentication > Users, run:
-- insert into public.admin_users (user_id)
-- select id from auth.users where email = 'OWNER_EMAIL_HERE'
-- on conflict do nothing;
