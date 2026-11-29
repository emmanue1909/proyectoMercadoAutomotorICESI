-- ============================================================
-- AutoMarket · Esquema de la base de datos
-- Referencia: docs/modelo.md
-- Se puede volver a ejecutar sin dañar lo que ya existe.
-- ============================================================

-- ------------------------------------------------------------
-- usuarios · perfil y rol de cada cuenta de Auth (AD-03)
-- ------------------------------------------------------------
create table if not exists public.usuarios (
  id       uuid    primary key references auth.users (id) on delete cascade,
  nombre   text    not null,
  correo   text    not null unique,
  rol      text    not null check (rol in ('empleado', 'administrador')),
  telefono text,
  sucursal text,
  activo   boolean not null default true
);

comment on table public.usuarios is
  'Perfil y rol de cada cuenta. El id es el mismo uuid de auth.users (AD-03).';

-- ------------------------------------------------------------
-- anuncios · un anuncio de vehículo obtenido de un portal
-- Todos los atributos de ficha son opcionales: lo que el portal
-- no entrega queda nulo, nunca en 0 ni en un valor supuesto (AD-05).
-- ------------------------------------------------------------
create table if not exists public.anuncios (
  id                uuid        primary key default gen_random_uuid(),
  portal_origen     text        not null,
  id_portal         text        not null,
  fecha_obtencion   timestamptz not null default now(),
  url_original      text,
  tipo_vehiculo     text,
  marca             text,
  linea             text,
  ano               smallint      check (ano between 1900 and 2100),
  precio            numeric(14,2) check (precio >= 0),
  kilometraje       integer       check (kilometraje >= 0),
  ciudad            text,
  publicador_tipo   text          check (publicador_tipo in ('particular', 'concesionario')),
  publicador_nombre text,
  transmision       text,
  combustible       text,
  color             text,
  descripcion       text,
  constraint anuncios_portal_unico unique (portal_origen, id_portal)
);

comment on table public.anuncios is
  'Anuncios con estructura única (RF-17). La pareja (portal_origen, id_portal) '
  'identifica el anuncio en su portal y evita duplicarlo al volver a obtenerlo (RF-26, AD-07).';

-- Índices para los filtros de la búsqueda (RF-02, RF-03, RF-04)
create index if not exists anuncios_marca_idx       on public.anuncios (marca);
create index if not exists anuncios_ciudad_idx      on public.anuncios (ciudad);
create index if not exists anuncios_ano_idx         on public.anuncios (ano);
create index if not exists anuncios_precio_idx      on public.anuncios (precio);
create index if not exists anuncios_kilometraje_idx on public.anuncios (kilometraje);

-- ------------------------------------------------------------
-- favoritos · relación entre una cuenta y un anuncio
-- ------------------------------------------------------------
create table if not exists public.favoritos (
  usuario_id uuid        not null references public.usuarios (id) on delete cascade,
  anuncio_id uuid        not null references public.anuncios (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (usuario_id, anuncio_id)
);

comment on table public.favoritos is
  'La llave compuesta impide que la misma cuenta marque dos veces el mismo anuncio.';

create index if not exists favoritos_usuario_idx on public.favoritos (usuario_id);

-- ------------------------------------------------------------
-- anuncio_fotos · la fila guarda la ruta, no el archivo (AD-08)
-- ------------------------------------------------------------
create table if not exists public.anuncio_fotos (
  id           uuid     primary key default gen_random_uuid(),
  anuncio_id   uuid     not null references public.anuncios (id) on delete cascade,
  storage_path text     not null,
  orden        smallint not null default 0,
  constraint anuncio_fotos_orden_unico unique (anuncio_id, orden)
);

comment on table public.anuncio_fotos is
  'Ruta del archivo dentro del bucket anuncios-fotos. El archivo vive en Storage (AD-08).';

create index if not exists anuncio_fotos_anuncio_idx on public.anuncio_fotos (anuncio_id);