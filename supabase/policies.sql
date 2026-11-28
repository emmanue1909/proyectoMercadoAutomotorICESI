-- ============================================================
-- AutoMarket · Seguridad por filas y políticas de acceso
-- Ejecutar después de schema.sql.
-- ============================================================

-- ------------------------------------------------------------
-- ¿Quien llama es administrador?
-- Va en modo security definer para que la consulta interna a
-- usuarios no vuelva a disparar la política de usuarios y se
-- quede en un ciclo.
-- ------------------------------------------------------------
create or replace function public.es_administrador()
returns boolean
language sql
security definer
stable
set search_path = public
as $$
  select exists (
    select 1
    from public.usuarios
    where id = auth.uid()
      and rol = 'administrador'
      and activo
  );
$$;

revoke all on function public.es_administrador() from public;
grant execute on function public.es_administrador() to authenticated;

-- ------------------------------------------------------------
-- Activar la seguridad por filas
-- ------------------------------------------------------------
alter table public.usuarios      enable row level security;
alter table public.anuncios      enable row level security;
alter table public.favoritos     enable row level security;
alter table public.anuncio_fotos enable row level security;

-- ------------------------------------------------------------
-- usuarios: todos los que tienen sesión leen; solo el
-- administrador crea y edita (RF-19, RF-21, RF-25)
-- ------------------------------------------------------------
drop policy if exists usuarios_leer on public.usuarios;
create policy usuarios_leer on public.usuarios
  for select to authenticated
  using (true);

drop policy if exists usuarios_crear on public.usuarios;
create policy usuarios_crear on public.usuarios
  for insert to authenticated
  with check (public.es_administrador());

drop policy if exists usuarios_editar on public.usuarios;
create policy usuarios_editar on public.usuarios
  for update to authenticated
  using (public.es_administrador())
  with check (public.es_administrador());

-- No hay política de borrado a propósito: una cuenta se desactiva,
-- no se elimina (RF-21).

-- ------------------------------------------------------------
-- anuncios: solo con sesión iniciada (RF-24)
-- ------------------------------------------------------------
drop policy if exists anuncios_leer on public.anuncios;
create policy anuncios_leer on public.anuncios
  for select to authenticated
  using (true);

drop policy if exists anuncios_crear on public.anuncios;
create policy anuncios_crear on public.anuncios
  for insert to authenticated
  with check (true);

drop policy if exists anuncios_editar on public.anuncios;
create policy anuncios_editar on public.anuncios
  for update to authenticated
  using (true)
  with check (true);

drop policy if exists anuncios_borrar on public.anuncios;
create policy anuncios_borrar on public.anuncios
  for delete to authenticated
  using (true);

-- ------------------------------------------------------------
-- favoritos: cada quien solo ve y toca los suyos
-- ------------------------------------------------------------
drop policy if exists favoritos_leer on public.favoritos;
create policy favoritos_leer on public.favoritos
  for select to authenticated
  using (usuario_id = auth.uid());

drop policy if exists favoritos_crear on public.favoritos;
create policy favoritos_crear on public.favoritos
  for insert to authenticated
  with check (usuario_id = auth.uid());

drop policy if exists favoritos_borrar on public.favoritos;
create policy favoritos_borrar on public.favoritos
  for delete to authenticated
  using (usuario_id = auth.uid());

-- ------------------------------------------------------------
-- anuncio_fotos: con sesión iniciada
-- ------------------------------------------------------------
drop policy if exists anuncio_fotos_leer on public.anuncio_fotos;
create policy anuncio_fotos_leer on public.anuncio_fotos
  for select to authenticated
  using (true);

drop policy if exists anuncio_fotos_crear on public.anuncio_fotos;
create policy anuncio_fotos_crear on public.anuncio_fotos
  for insert to authenticated
  with check (true);

drop policy if exists anuncio_fotos_borrar on public.anuncio_fotos;
create policy anuncio_fotos_borrar on public.anuncio_fotos
  for delete to authenticated
  using (true);