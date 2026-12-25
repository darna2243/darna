-- دارنا: نفّذ هذا الملف كاملاً في Supabase > SQL Editor
-- أنشئ مشروع Supabase أولاً، ثم الصق هذا الملف واضغط Run.

create extension if not exists pgcrypto;

-- أضف بريد كل فرد في المنزل إلى هذا الجدول قبل أن ينشئ حسابه.
create table if not exists public.allowed_emails (
  email text primary key
);

create or replace function public.is_allowed_member()
returns boolean language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.allowed_emails
    where lower(email) = lower(auth.jwt() ->> 'email')
  );
$$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  notes text default '',
  assigned_to uuid references public.profiles(id) on delete set null,
  created_by uuid not null references public.profiles(id) on delete cascade,
  due_date date,
  priority text not null default 'normal' check (priority in ('low','normal','high')),
  completed boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.shopping_items (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  quantity text default '',
  note text default '',
  created_by uuid not null references public.profiles(id) on delete cascade,
  purchased boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.budget_transactions (
  id uuid primary key default gen_random_uuid(),
  kind text not null check (kind in ('contribution','expense')),
  amount numeric(12,2) not null check (amount > 0),
  description text not null,
  member_id uuid references public.profiles(id) on delete set null,
  created_by uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.household_settings (
  id integer primary key default 1 check (id = 1),
  monthly_share numeric(12,2) not null default 0
);
insert into public.household_settings(id, monthly_share) values (1,0) on conflict (id) do nothing;

-- إنشاء ملف العضو تلقائياً عند التسجيل باستخدام الاسم الذي أدخله.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles(id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'display_name', split_part(new.email,'@',1)));
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_darna on auth.users;
create trigger on_auth_user_created_darna
after insert on auth.users
for each row execute procedure public.handle_new_user();

alter table public.allowed_emails enable row level security;\nalter table public.profiles enable row level security;
alter table public.tasks enable row level security;
alter table public.shopping_items enable row level security;
alter table public.budget_transactions enable row level security;
alter table public.household_settings enable row level security;

-- قبل التسجيل: أدخل بريد كل فرد مسموح له بالانضمام:
-- insert into public.allowed_emails(email) values ('person1@example.com'), ('person2@example.com');
-- أضف العناوين من SQL Editor. لا تضف إلا أفراد المنزل.
-- نسخة البداية هذه مخصصة لمنزل/مجموعة واحدة:
-- كل مستخدم مسجل يستطيع رؤية بيانات المجموعة وإضافتها وتحديثها.
-- لا تضع بيانات حساسة جداً في هذه النسخة.
create policy "members can read profiles" on public.profiles for select to authenticated using (public.is_allowed_member());
create policy "member can update own profile" on public.profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id and public.is_allowed_member());
create policy "member can insert own profile" on public.profiles for insert to authenticated with check (auth.uid() = id and public.is_allowed_member());

create policy "authenticated can read tasks" on public.tasks for select to authenticated using (public.is_allowed_member());
create policy "authenticated can add tasks" on public.tasks for insert to authenticated with check (auth.uid() = created_by and public.is_allowed_member());
create policy "authenticated can update tasks" on public.tasks for update to authenticated using (public.is_allowed_member()) with check (public.is_allowed_member());
create policy "authenticated can delete tasks" on public.tasks for delete to authenticated using (public.is_allowed_member());

create policy "authenticated can read shopping" on public.shopping_items for select to authenticated using (public.is_allowed_member());
create policy "authenticated can add shopping" on public.shopping_items for insert to authenticated with check (auth.uid() = created_by and public.is_allowed_member());
create policy "authenticated can update shopping" on public.shopping_items for update to authenticated using (public.is_allowed_member()) with check (public.is_allowed_member());
create policy "authenticated can delete shopping" on public.shopping_items for delete to authenticated using (public.is_allowed_member());

create policy "authenticated can read transactions" on public.budget_transactions for select to authenticated using (public.is_allowed_member());
create policy "authenticated can add transactions" on public.budget_transactions for insert to authenticated with check (auth.uid() = created_by and public.is_allowed_member());
create policy "authenticated can update transactions" on public.budget_transactions for update to authenticated using (public.is_allowed_member()) with check (public.is_allowed_member());
create policy "authenticated can delete transactions" on public.budget_transactions for delete to authenticated using (public.is_allowed_member());

create policy "authenticated can read settings" on public.household_settings for select to authenticated using (public.is_allowed_member());
create policy "authenticated can manage settings" on public.household_settings for all to authenticated using (public.is_allowed_member()) with check (public.is_allowed_member());

-- فعّل Realtime للجداول حتى تتحدث الشاشات بين الهواتف.
do $$
begin
  alter publication supabase_realtime add table public.profiles;
exception when duplicate_object then null;
when others then null;
end $$;
do $$
begin
  alter publication supabase_realtime add table public.tasks;
exception when duplicate_object then null;
when others then null;
end $$;
do $$
begin
  alter publication supabase_realtime add table public.shopping_items;
exception when duplicate_object then null;
when others then null;
end $$;
do $$
begin
  alter publication supabase_realtime add table public.budget_transactions;
exception when duplicate_object then null;
when others then null;
end $$;
