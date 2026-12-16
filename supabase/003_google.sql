-- Login com Google: aproveita nome e foto da conta Google no perfil
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email, name, phone, avatar_url)
  values (new.id, new.email,
          nullif(coalesce(new.raw_user_meta_data->>'name', new.raw_user_meta_data->>'full_name'), ''),
          nullif(new.raw_user_meta_data->>'phone', ''),
          nullif(coalesce(new.raw_user_meta_data->>'avatar_url', new.raw_user_meta_data->>'picture'), ''))
  on conflict (id) do nothing;
  return new;
end; $$;
