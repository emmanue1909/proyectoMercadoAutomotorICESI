---
documento: modelo
proyecto: Plataforma inteligente para el análisis del mercado automotor colombiano
version: 0.1.0
fecha: 2026-11-28
estado: borrador
basado_en: [architectural_spine 0.1.1, requisitos 0.2.0, F-03 0.2.0]
---

# Modelo de datos · Plataforma inteligente para el análisis del mercado automotor colombiano

## Resumen

La base de datos vive en Supabase (Postgres, accedido por PostgREST). Son cuatro
tablas y un bucket de Storage. La identidad de cada persona la administra Supabase
Auth; la tabla `usuarios` solo guarda su rol y sus datos de contacto (AD-03).

## Diagrama

```mermaid
erDiagram
  auth_users ||--|| usuarios : "mismo uuid"
  usuarios ||--o{ favoritos : marca
  anuncios ||--o{ favoritos : "es marcado en"
  anuncios ||--o{ anuncio_fotos : tiene
```

## Entidades

### `usuarios`

Datos de perfil y rol de cada cuenta de Auth. No guarda contraseñas.

| Columna | Tipo | Restricción |
| --- | --- | --- |
| `id` | uuid | PK, referencia a `auth.users(id)`, borrado en cascada |
| `nombre` | text | obligatorio |
| `correo` | text | obligatorio, único |
| `rol` | text | obligatorio, `empleado` o `administrador` |
| `telefono` | text | opcional |
| `sucursal` | text | opcional |
| `activo` | boolean | obligatorio, por defecto verdadero |

### `anuncios`

Un anuncio de vehículo obtenido de un portal externo, con la misma estructura sin
importar cómo lo presente el portal (RF-17, AD-05).

| Columna | Tipo | Restricción |
| --- | --- | --- |
| `id` | uuid | PK, generado por la base |
| `portal_origen` | text | obligatorio |
| `id_portal` | text | obligatorio |
| `fecha_obtencion` | timestamptz | obligatorio, por defecto ahora |
| `url_original` | text | opcional |
| `tipo_vehiculo` | text | opcional |
| `marca` | text | opcional |
| `linea` | text | opcional |
| `ano` | smallint | opcional, entre 1900 y 2100 |
| `precio` | numeric(14,2) | opcional, no negativo |
| `kilometraje` | integer | opcional, no negativo |
| `ciudad` | text | opcional |
| `publicador_tipo` | text | opcional, `particular` o `concesionario` |
| `publicador_nombre` | text | opcional |
| `transmision` | text | opcional |
| `combustible` | text | opcional |
| `color` | text | opcional |
| `descripcion` | text | opcional |

La pareja (`portal_origen`, `id_portal`) es única: identifica el anuncio en su portal
y es la llave con la que la importación actualiza en lugar de duplicar (RF-26, AD-07).

### `favoritos`

Relación muchos a muchos entre una cuenta y un anuncio.

| Columna | Tipo | Restricción |
| --- | --- | --- |
| `usuario_id` | uuid | PK compuesta, referencia a `usuarios(id)`, cascada |
| `anuncio_id` | uuid | PK compuesta, referencia a `anuncios(id)`, cascada |
| `created_at` | timestamptz | obligatorio, por defecto ahora |

La llave compuesta impide que la misma cuenta marque dos veces el mismo anuncio.

### `anuncio_fotos`

Las fotos de un anuncio. La fila guarda la ruta del archivo, no el archivo (AD-08).

| Columna | Tipo | Restricción |
| --- | --- | --- |
| `id` | uuid | PK, generado por la base |
| `anuncio_id` | uuid | obligatorio, referencia a `anuncios(id)`, cascada |
| `storage_path` | text | obligatorio |
| `orden` | smallint | obligatorio, por defecto 0, único por anuncio |

## Storage

Un bucket público, `anuncios-fotos`. La ruta de cada archivo es
`<anuncio_id>/<nombre>`, y es lo que queda en `anuncio_fotos.storage_path`. Lectura
abierta; subir, reemplazar y borrar solo con sesión iniciada.

## Reglas del modelo

- Un atributo sin valor se guarda como nulo, nunca como 0 ni como valor supuesto
  (AD-05, RF-10). La interfaz lo muestra como «No disponible».
- Todo anuncio conserva su portal de origen, su identificador en ese portal y la
  fecha en que se obtuvo (AD-07, RF-26).
- La fila de usuario reusa el `uuid` de Auth; no hay una segunda identidad (AD-03).
- Los importes se guardan como números sin símbolo ni separadores; la unidad (COP, km)
  la pone la interfaz (RF-18).

## Políticas de acceso

La seguridad por filas queda activada en las cuatro tablas. Resumen:

| Tabla | Leer | Escribir |
| --- | --- | --- |
| `usuarios` | con sesión | solo el rol administrador (RF-19, RF-21, RF-25) |
| `anuncios` | con sesión (RF-24) | con sesión |
| `favoritos` | solo las filas propias | solo las filas propias |
| `anuncio_fotos` | con sesión | con sesión |

El rol se consulta con la función `es_administrador()`, declarada `security definer`
para que no vuelva a disparar la política de `usuarios`.

## Decisiones

- **Se agrega `tipo_vehiculo`**, que el contrato del equipo no listaba pero F-03 sí pide
  como atributo de ficha. Es opcional, así que no obliga a nadie a cambiar código.
- **El rol se escribe en minúscula** (`empleado`, `administrador`). El prototipo lo
  tenía capitalizado; se unifica aquí.
- **Se activa la seguridad por filas**, que la spine dejaba diferida, porque la entrega
  pide políticas de acceso explícitas. AD-04 se sigue aplicando además en la app.
- **La app puede escribir en `anuncios`**, a diferencia de AD-06, porque el MVP incluye
  crear un anuncio desde la aplicación.

## Preguntas abiertas

- ¿Qué pasa con los anuncios que el portal retira? El modelo no los marca.
- ¿Se guardan fotos de perfil de usuario? La spine lo deja por confirmar; el modelo no
  las contempla todavía.

## Historial

- 0.1.0 · 2026-11-28 · Primera versión. Cierra el pendiente de `docs/modelo.md`
  anotado en la spine 0.1.1.