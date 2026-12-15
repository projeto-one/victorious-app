-- VICTORIOUS - esquema V1
-- Perfis ligados ao Auth, devocionais, conclusões, favoritos, progresso de áudio.

-- PERFIS ------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text,
  email text,
  phone text,
  avatar_url text,
  is_admin boolean not null default false,
  created_at timestamptz not null default now(),
  last_seen_at timestamptz
);

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select is_admin from public.profiles where id = auth.uid()), false);
$$;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email, name, phone)
  values (new.id, new.email,
          nullif(new.raw_user_meta_data->>'name', ''),
          nullif(new.raw_user_meta_data->>'phone', ''))
  on conflict (id) do nothing;
  return new;
end; $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- contas que já existem ganham perfil (nome/telefone da tabela antiga, se houver)
insert into public.profiles (id, email, name, phone, avatar_url)
select u.id, u.email, old.name, old.phone, old.avatar_url
from auth.users u
left join lateral (select name, phone, avatar_url from public.users o
                   where lower(o.email) = lower(u.email) order by o.created_at desc limit 1) old on true
on conflict (id) do nothing;

-- DEVOCIONAIS ---------------------------------------------------------------
create table if not exists public.devotionals (
  id uuid primary key default gen_random_uuid(),
  publish_date date not null unique,
  day_number int,
  title text not null,
  theme text,
  summary text,
  verse_text text,
  verse_ref text,
  audio_url text,
  image_url text,
  duration_seconds int,
  status text not null default 'draft' check (status in ('draft','published','archived')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.devotional_completions (
  user_id uuid not null references auth.users(id) on delete cascade,
  devotional_id uuid not null references public.devotionals(id) on delete cascade,
  completed_on date not null default (now() at time zone 'America/Sao_Paulo')::date,
  completed_at timestamptz not null default now(),
  primary key (user_id, devotional_id)
);

create table if not exists public.favorites (
  user_id uuid not null references auth.users(id) on delete cascade,
  devotional_id uuid not null references public.devotionals(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, devotional_id)
);

create table if not exists public.listening_progress (
  user_id uuid not null references auth.users(id) on delete cascade,
  devotional_id uuid not null references public.devotionals(id) on delete cascade,
  position_seconds int not null default 0,
  updated_at timestamptz not null default now(),
  primary key (user_id, devotional_id)
);

-- RLS -------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.devotionals enable row level security;
alter table public.devotional_completions enable row level security;
alter table public.favorites enable row level security;
alter table public.listening_progress enable row level security;

drop policy if exists "perfil proprio le" on public.profiles;
create policy "perfil proprio le" on public.profiles for select to authenticated
  using (id = auth.uid() or public.is_admin());
drop policy if exists "perfil proprio altera" on public.profiles;
create policy "perfil proprio altera" on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- usuário comum não pode se promover a admin
create or replace function public.protect_admin_flag()
returns trigger language plpgsql as $$
begin
  if new.is_admin is distinct from old.is_admin and not public.is_admin() then
    new.is_admin := old.is_admin;
  end if;
  return new;
end; $$;
drop trigger if exists protect_admin_flag on public.profiles;
create trigger protect_admin_flag before update on public.profiles
  for each row execute function public.protect_admin_flag();

drop policy if exists "devocionais publicados" on public.devotionals;
create policy "devocionais publicados" on public.devotionals for select to authenticated
  using ((status = 'published' and publish_date <= (now() at time zone 'America/Sao_Paulo')::date) or public.is_admin());
drop policy if exists "admin gerencia devocionais" on public.devotionals;
create policy "admin gerencia devocionais" on public.devotionals for all to authenticated
  using (public.is_admin()) with check (public.is_admin());

drop policy if exists "conclusoes proprias" on public.devotional_completions;
create policy "conclusoes proprias" on public.devotional_completions for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "favoritos proprios" on public.favorites;
create policy "favoritos proprios" on public.favorites for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
drop policy if exists "progresso proprio" on public.listening_progress;
create policy "progresso proprio" on public.listening_progress for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());

-- FUNÇÕES PARA O APP ------------------------------------------------------------
-- dias seguidos (conta até hoje, ou até ontem se hoje ainda não concluiu) e conclusões da semana (Dom-Sáb)
create or replace function public.my_stats()
returns json language plpgsql stable security definer set search_path = public as $$
declare
  today date := (now() at time zone 'America/Sao_Paulo')::date;
  d date;
  streak int := 0;
  week_start date := today - extract(dow from today)::int;
  week_days int[];
begin
  d := today;
  if not exists (select 1 from devotional_completions where user_id = auth.uid() and completed_on = d) then
    d := today - 1;
  end if;
  while exists (select 1 from devotional_completions where user_id = auth.uid() and completed_on = d) loop
    streak := streak + 1;
    d := d - 1;
  end loop;
  select coalesce(array_agg(distinct extract(dow from completed_on)::int), '{}') into week_days
  from devotional_completions
  where user_id = auth.uid() and completed_on between week_start and week_start + 6;
  return json_build_object('streak', streak, 'week_days', week_days, 'week_count', coalesce(array_length(week_days,1),0));
end; $$;

create or replace function public.touch_last_seen()
returns void language sql security definer set search_path = public as $$
  update public.profiles set last_seen_at = now() where id = auth.uid();
$$;

-- exclusão de conta (exigência das lojas)
create or replace function public.delete_my_account()
returns void language plpgsql security definer set search_path = public, auth as $$
begin
  delete from auth.users where id = auth.uid();
end; $$;

revoke execute on function public.delete_my_account() from anon;
revoke execute on function public.my_stats() from anon;
revoke execute on function public.touch_last_seen() from anon;

-- STORAGE ---------------------------------------------------------------------
insert into storage.buckets (id, name, public) values ('avatars','avatars', true)
  on conflict (id) do update set public = true;
insert into storage.buckets (id, name, public) values ('devotional-media','devotional-media', true)
  on conflict (id) do update set public = true;

drop policy if exists "avatar proprio insere" on storage.objects;
create policy "avatar proprio insere" on storage.objects for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "avatar proprio altera" on storage.objects;
create policy "avatar proprio altera" on storage.objects for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "admin envia midia" on storage.objects;
create policy "admin envia midia" on storage.objects for insert to authenticated
  with check (bucket_id = 'devotional-media' and public.is_admin());
drop policy if exists "admin altera midia" on storage.objects;
create policy "admin altera midia" on storage.objects for update to authenticated
  using (bucket_id = 'devotional-media' and public.is_admin());
drop policy if exists "admin apaga midia" on storage.objects;
create policy "admin apaga midia" on storage.objects for delete to authenticated
  using (bucket_id = 'devotional-media' and public.is_admin());

-- primeiro administrador
update public.profiles set is_admin = true where lower(email) = 'igorferreira2015@gmail.com';
