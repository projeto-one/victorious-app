-- Permite que cada pessoa apague a própria foto de perfil (usado ao excluir a conta).
drop policy if exists "avatar proprio apaga" on storage.objects;
create policy "avatar proprio apaga" on storage.objects for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
