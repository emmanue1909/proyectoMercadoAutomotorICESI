-- ============================================================
-- AutoMarket · Bucket de fotos de anuncios
-- Ejecutar después de schema.sql.
-- ============================================================

-- Bucket público en lectura: así la galería muestra las fotos
-- con una URL directa, sin tener que firmarla cada vez.
insert into storage.buckets (id, name, public)
values ('anuncios-fotos', 'anuncios-fotos', true)
on conflict (id) do update set public = true;

-- Cualquiera puede ver las fotos por su URL
drop policy if exists anuncios_fotos_leer on storage.objects;
create policy anuncios_fotos_leer on storage.objects
  for select
  using (bucket_id = 'anuncios-fotos');

-- Subir, reemplazar y borrar exige sesión iniciada
drop policy if exists anuncios_fotos_subir on storage.objects;
create policy anuncios_fotos_subir on storage.objects
  for insert to authenticated
  with check (bucket_id = 'anuncios-fotos');

drop policy if exists anuncios_fotos_reemplazar on storage.objects;
create policy anuncios_fotos_reemplazar on storage.objects
  for update to authenticated
  using (bucket_id = 'anuncios-fotos')
  with check (bucket_id = 'anuncios-fotos');

drop policy if exists anuncios_fotos_borrar on storage.objects;
create policy anuncios_fotos_borrar on storage.objects
  for delete to authenticated
  using (bucket_id = 'anuncios-fotos');