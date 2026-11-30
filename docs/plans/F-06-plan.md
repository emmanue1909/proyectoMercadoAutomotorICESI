---
documento: plan
id: F-06
titulo: Favoritos, comparación, crear anuncio y fotos
proyecto: Plataforma inteligente para el análisis del mercado automotor colombiano
version: 0.5.0
fecha: 2026-11-30
estado: borrador
autores: [P5]
basado_en: [requisitos 0.3.0, architectural_spine 0.1.1, modelo 0.1.0, F-06 0.1.1, F-05 0.1.2]
---

# Plan · F-06 · Favoritos, comparación, crear anuncio y fotos

Tareas: [`docs/tasks/F-06-tasks.md`](../tasks/F-06-tasks.md). Spec: [F-06 · Comparar anuncios](../specs/F-06-comparar-anuncios.md). Referencia de patrón: [`docs/plans/F-01-sesion.md`](F-01-sesion.md) y `lib/services/auth_service.dart`.

> **Orden de los artefactos.** El código de Favoritos se escribió **antes** que este plan; el plan documenta lo que ya existe en el repositorio y no es un diseño nuevo. En el historial de git, el commit de documentación de esta funcionalidad no precede al de código.

## 1. Contexto y alcance

Responsable: **P5**. Archivos propios: `favoritos_service`, `models/favorito_anuncio`, `favorites_page`, `vehicle_create_page`, `gallery_page` y una pantalla de comparación nueva.

| Sub-funcionalidad | Estado | Sección |
| --- | --- | --- |
| Favoritos | Implementada (falta integrar con P4 y validar con Supabase real) | 3 |
| Comparación | Implementada (falta integrar con la lista de P4) | 4 |
| Crear anuncio y fotos | Crear: retirado (AD-06). Fotos: galería de solo lectura | 5 |

**Fuera de este plan:** `auth_service`, `login_*`, `app_gate` (P2); `trabajadores_service`, `admin_screen`, `worker_*` (P3); `vehiculos_service`, `models/vehiculo`, `employee_screen`, `vehicle_list_page`, `vehicle_detail_page`, `vehicle_card` (P4); tablas, políticas y `StorageService` (P1).

## 2. Requisitos, decisiones y trazabilidad

La spec F-06 cubre hoy **solo la comparación** (RF-12, RF-13, RF-14). Los favoritos tienen RF-27 y RF-28 desde `docs/requisitos.md` 0.3.0; crear anuncios y las fotos no tienen RF:

| Sub-funcionalidad | Requisitos | Respaldo en los documentos |
| --- | --- | --- |
| Favoritos | **RF-27** (marcar y desmarcar, conservado en la cuenta), **RF-28** (ver la lista y abrir un anuncio), ambos *Debe* y ligados a O-01 | Tabla `favoritos` y sus políticas en `docs/modelo.md`; AD-02 (capa de servicios), AD-03 (el usuario es el de Auth) |
| Comparación | RF-12, RF-13, RF-14 (spec F-06) | RF-10 y RF-18 para «No disponible» y las unidades |
| Crear anuncio | **Ninguno** | `modelo.md` («la app puede escribir en `anuncios`»); contradice AD-06 |
| Fotos | **Ninguno** | Tabla `anuncio_fotos`, bucket y AD-08; F-05 las deja fuera de alcance |

Decisiones abiertas de este plan:

| Id | Decisión | Estado |
| --- | --- | --- |
| D-1 | Favoritos no tenía RF y F-05 lo listaba como fuera de alcance. El equipo confirmó que es parte del MVP: se agregan RF-27 y RF-28 (ligados a O-01) y F-05 0.1.2 retira la exclusión. **Falta** agregar los criterios de aceptación a la spec F-06, que hoy solo cubre comparar (T-F06-10). | Cerrada en requisitos; spec pendiente |
| D-2 | Crear anuncio desde la app contradice AD-06 y no está en el PRD (`modelo.md` lo justifica solo como decisión de P1). | Abierta |
| D-3 | Fotos de anuncios: ningún RF las pide y F-05 no las muestra. El equipo decidió una galería de solo lectura (AD-06, 2026-11-30). | Resuelta (sección 5) |
| D-4 | Qué RF de la spec F-06 aplica a comparar desde favoritos. | Abierta |

## 3. Favoritos

### 3.1 Objetivo

Que cada cuenta marque y desmarque anuncios como favoritos, que la marca se guarde en la tabla `favoritos` de Supabase y que todas las pantallas lean el mismo estado.

### 3.2 Datos

Tabla `favoritos` (`docs/modelo.md`, `supabase/schema.sql`): `usuario_id` (uuid, referencia a `usuarios`), `anuncio_id` (uuid, referencia a `anuncios`), `created_at`; llave primaria compuesta, borrado en cascada. Seguridad por filas en `supabase/policies.sql`: `favoritos_leer`, `favoritos_crear` y `favoritos_borrar`, todas con `usuario_id = auth.uid()`. No hay política de edición: un favorito se agrega o se quita.

### 3.3 Arquitectura en tres capas

Es el mismo patrón que `AuthService` (`lib/services/auth_service.dart`): interfaz, implementación Supabase y singleton con backend inyectable. Todo en `lib/services/favoritos_service.dart`. Solo la implementación de Supabase llama al SDK (AD-02).

| Capa | Pieza | Responsabilidad |
| --- | --- | --- |
| Interfaz | `FavoritosBackend` | `obtenerIdsFavoritos(usuarioId)`, `agregar(usuarioId, anuncioId)`, `quitar(usuarioId, anuncioId)` |
| Implementación | `SupabaseFavoritosBackend` | Consulta, inserta y borra en `favoritos` con `SupabaseCliente.cliente`. Todo fallo sale como `ErrorFavoritos` con el mensaje de `mensajeDeError()` (`core/errores_supabase.dart`). |
| Singleton | `FavoritosService` | Estado en memoria y la API pública. `FavoritosService()` devuelve la instancia compartida; `FavoritosService.conBackend(backend)` existe solo para pruebas (`@visibleForTesting`). |

Se usa `SupabaseCliente.cliente` (acceso estático), no una instancia: `SupabaseCliente` tiene constructor privado.

### 3.4 Contrato compartido con P4

Firma pactada, que **no se cambia ni se amplía**:

- `Future<Set<String>> obtenerIds()`
- `Future<void> alternar(String anuncioId)`

P4 debe llamarla desde sus pantallas cuando migre su módulo a Supabase. Hasta entonces `employee_screen.dart` sigue guardando favoritos en `VehiculosService` (local) y no escribe en la tabla. El usuario se toma de `AuthService().usuarioActual?.id`; sin sesión, ambas operaciones fallan con `ErrorFavoritos`. `conBackend` acepta además un parámetro nombrado opcional `usuarioId`, solo para pruebas, que no altera el contrato.

### 3.5 Memoria y concurrencia

- Los ids se consultan una vez y se guardan en un `Set<String>`. `alternar` los actualiza solo cuando la operación en la base termina bien; si falla, la memoria no cambia.
- La memoria recuerda de qué cuenta es. Si cambia la cuenta con sesión, se descarta y se vuelve a consultar. También se rechaza una consulta cuya cuenta cambió mientras esperaba.
- Las operaciones corren **de a una**, en el orden pedido, igual que `AuthService`. Dos `alternar` seguidos sin esperar no se cruzan.
- `obtenerIds()` devuelve una copia no modificable.

### 3.6 Inserción duplicada

Si `agregar` recibe el error 23505 (la pareja ya existe, por ejemplo marcada desde otro dispositivo), se trata como éxito: el resultado buscado ya se cumple. Es idempotente. Cualquier otro error se informa.

### 3.7 Modelo `FavoritoAnuncio`

`lib/models/favorito_anuncio.dart`: `usuarioId`, `anuncioId` (uuid, texto) y `creadoEn` (`DateTime`), con `fromMap` y `toMap` con los nombres de columna de la tabla. `fromMap` lanza `FormatException` si falta una columna: no rellena con valores supuestos (AD-05).

**Por qué es un modelo aparte.** `Favorito` (`models/favorito.dart`) es del prototipo, con `id`, `idUsuario`, `idVehiculo` y `fechaAgregado` como texto suelto, y no corresponde a la tabla. Lo siguen usando `lib/services/vehiculos_service.dart` (P4) y `test/widget_test.dart`; reemplazarlo habría roto su compilación. `FavoritoAnuncio` convive con él y `favorito.dart` quedó sin cambios.

### 3.8 `FavoritesPage`

`lib/pages/favorites_page.dart` ahora es una página con estado:

1. Al cargar llama a `FavoritosService().obtenerIds()` y cruza los ids con los anuncios de `VehiculosService().obtenerVehiculos()`.
2. Mientras carga muestra `AppLoading`; si falla, `AppErrorView` con «Reintentar» (mensaje de `ErrorFavoritos` o de `mensajeDeError()`).
3. El corazón de cada `VehicleCard` llama a `FavoritosService().alternar(id)`; si falla, un `SnackBar` con el mensaje. Al terminar relee los ids de la memoria, sin otra consulta.
4. Estado vacío: el que ya tenía la página.

**Compatibilidad con P4.** `employee_screen.dart` construye la página con `favoritos`, `onSelectVehicle`, `onRemoveFavorite` y `onExplore`. Para no romper esa llamada, `favoritos` y `onRemoveFavorite` pasan a ser **opcionales y se ignoran**; `onSelectVehicle` y `onExplore` siguen siendo obligatorios. Un parámetro opcional `favoritosService` permite sustituir el servicio.

**TODO(P4).** `FavoritesPage` deja anotado `// TODO(P4): cuando VehiculosService use Supabase, reemplazar esta fuente de datos` en el import y en la llamada a `obtenerVehiculos()`. Mientras `VehiculosService` use ids locales (`v1`…`v10`), no coinciden con los `uuid` de `anuncios`: la página no mostrará anuncios hasta que P4 migre.

### 3.9 Pruebas

`test/favoritos/fake_favoritos_backend.dart` (backend en memoria, mismo patrón que `test/auth/fake_auth_backend.dart`) y `test/favoritos/favoritos_service_test.dart`: 19 pruebas.

- `obtenerIds`: devuelve lo de la cuenta y no lo de otra, vacío, copia no modificable, sin sesión, fallo y reintento.
- `alternar`: agrega, quita, dos veces deja el estado original, sin sesión, fallos de `agregar` y de `quitar` sin cambiar la memoria, dos llamadas sin esperar.
- Memoria: una sola consulta aunque se repita `obtenerIds`, `alternar` no repite la consulta, cambio de cuenta.
- `FavoritoAnuncio`: lectura, fila incompleta, nombres de columna.

**No cubierto:** `SupabaseFavoritosBackend` (incluido el 23505) y `FavoritesPage` no tienen pruebas.

### 3.10 Verificación

Local (2026-11-29): las 19 pruebas pasan y la suite completa pasa (147, 1 omitida). `flutter analyze --no-pub` no reporta errores en los archivos nuevos. Se ejecutaron con un `.env` temporal copiado de `.env.example`. **No se probó contra el Supabase real**: las políticas de `favoritos` y la clave foránea a `usuarios` no se comprobaron.

### 3.11 Riesgos

- Sin integración de P4, los corazones de la lista no escriben en la tabla y la pestaña Favoritos queda vacía (3.8).
- Una cuenta de Auth sin fila en `usuarios` no puede marcar favoritos (clave foránea).
- La spec F-06 aún no tiene criterios de aceptación de favoritos (T-F06-10).

## 4. Comparación

Spec: [F-06](../specs/F-06-comparar-anuncios.md) (CA-1 a CA-9). Requisitos: RF-12, RF-13, RF-14. Pantalla nueva, solo de P5.

### 4.1 Alcance y origen de los datos

`lib/pages/vehicle_comparison_page.dart`, clase `VehicleComparisonPage`, con la convención de nombres en inglés de `pages/`. **La pantalla solo recibe y muestra**: los anuncios llegan por constructor como `List<VehiculoAnuncio>` (modelo actual de P4, `lib/models/vehiculo.dart`) y no busca anuncios ni usa otra fuente. Quién elige cuáles comparar (RF-12, marcar de 2 a 4 en la lista) y quién navega hacia aquí es tarea de la pantalla de lista, de P4, y queda por coordinar. No usa `FavoritosService` ni `StorageService`.

Parámetros: `anuncios` (obligatorio), `onRemove` (opcional, avisa qué anuncio se quitó) y `onBack` (opcional): vuelve a la pantalla anterior, muestra el botón de volver de `AppTopBar` y es lo que se llama al cerrar la comparación (4.4). Es el patrón del proyecto: `VehicleDetailPage` y `VehicleCreatePage` tampoco navegan solas, avisan con `onBack` y la pantalla anfitriona cambia la vista. Si la página se abre como ruta y no se entrega `onBack`, se cierra con `Navigator.maybePop`.

### 4.2 Validación del rango (2 a 4)

Al construirse, si recibe **menos de 2** muestra `AppErrorView` con «Marca al menos 2 anuncios para compararlos»; si recibe **más de 4**, con «Puedes comparar hasta 4 anuncios». No falla en silencio ni lanza una excepción. Los textos son los de la spec (estado vacío y CA-4).

### 4.3 Layout

Una columna por anuncio y una fila por atributo, con una columna fija de rótulos. Se arma como tabla dentro de un desplazamiento horizontal, para que 4 anuncios quepan a 360 px (RNF-02). Cada columna tiene un encabezado con el título del anuncio (`titulo`) y el botón «Quitar». Se reutilizan `AppTopBar`, `AppCard`, `AppButton` y `AppErrorView`; no hay estilos nuevos.

Filas, en este orden: **Marca**, **Modelo** (`linea`), **Año**, **Precio publicado** (`precioFormateado`, en COP), **Kilometraje** (`kilometrajeFormateado`, en km), **Ciudad**, **Publicador**, **Transmisión**, **Combustible**, **Color**, **Descripción**.

«No disponible» se muestra cuando el color o la descripción están vacíos y cuando el precio es 0 o negativo (el formulario de creación no permite 0 y `VehiculoAnuncio.fromMap` usa 0 para un precio ausente). Nunca se muestra un valor supuesto.

### 4.4 Quitar un anuncio

Cada columna tiene un botón «Quitar» que siempre está habilitado.

- Con **3 o 4** anuncios, retira el anuncio de la vista y llama a `onRemove`; la comparación sigue con una columna menos (CA-7).
- Con **2** anuncios, quitar uno dejaría menos de 2: la página llama a `onRemove` con el anuncio quitado y **cierra la comparación** llamando a `onBack` (o `Navigator.maybePop` si no hay `onBack`), sin redibujarse con un solo anuncio. Quien la abrió vuelve a la lista con el otro anuncio aún marcado (A3, CA-8).

La página guarda una copia de la lista para poder quitar; si el padre le pasa una lista nueva, la copia se reemplaza. El límite superior no cambia: más de 4 anuncios es un error (4.2).

### 4.5 Pruebas

`test/comparison/vehicle_comparison_page_test.dart` (12 pruebas): 2 anuncios, 4 anuncios, «No disponible», quitar de 3 a 2 (CA-7), «Quitar» habilitado con 2, quitar uno de dos llama a `onRemove` y a `onBack` (CA-8), lo mismo abierta como ruta sin `onBack` (la ruta se cierra), quitar de 4 a 2 y recién al penúltimo cierra, `AppErrorView` con 0, 1 y 5 anuncios, y 360 px sin desbordes.

### 4.6 Diferencias con la spec F-06 (comparación)

| Id | Diferencia | Estado |
| --- | --- | --- |
| D-5 | La primera versión deshabilitaba «Quitar» con 2 anuncios, lo que contradecía la spec (A3, CA-8: al quitar uno de dos se vuelve a la lista con el otro marcado). | **Resuelta (2026-11-29): se corrigió el código para seguir la spec.** Ahora «Quitar» está siempre habilitado y, con 2, cierra la comparación (4.4). La spec no cambió. |
| D-6 | La spec fija las filas (tipo de vehículo, marca, modelo, año, kilometraje, ciudad, precio publicado, publicador). `VehiculoAnuncio` no tiene tipo de vehículo, y el diseño agrega transmisión, combustible, color y descripción. | Abierta |
| D-7 | `VehiculoAnuncio.fromMap` rellena año, kilometraje, ciudad, transmisión y combustible con valores por defecto: una ausencia real no se distingue y no puede mostrarse «No disponible» (RF-10, AD-05). Solo el color, la descripción y, por convención, el precio sí. Lo resuelve P4 en el modelo. | Abierta |
| D-8 | CA-1 (botón «Comparar» desactivado con un anuncio) y CA-4 (aviso del quinto) pertenecen a la pantalla de selección, no a esta. | Pendiente de coordinar con P4 |

## 5. Crear anuncio y fotos

**Crear anuncio: retirado del alcance de P5 por AD-06** (decisión del equipo, 2026-11-30): la app solo lee anuncios. Se borró `vehicle_create_page.dart` y el flujo «Publicar Vehículo» (ver 6.5). D-2 queda resuelta en ese sentido.

**Fotos: redefinida.** Ya no es «subir fotos» sino una **galería de solo lectura** de las fotos del anuncio, en archivos nuevos. `gallery_page.dart` no se toca: la segunda pestaña de `admin_screen.dart` (P3) lo usa como catálogo de componentes y cambiar su firma rompería esa pantalla. D-3 queda resuelta en ese sentido.

> **Criterio «Almacenamiento de archivos» (10%).** La parte de **subida** del criterio **no la cubre P5**, por decisión del equipo de dejar la galería en solo lectura (AD-06, 2026-11-30). Las fotos de prueba se cargan **a mano en el panel de Supabase** (bucket `anuncios-fotos` y filas en `anuncio_fotos`). La app solo **lee** y muestra.

### 5.1 Datos

Tabla `anuncio_fotos` (`supabase/schema.sql`): `id uuid`, `anuncio_id uuid` (FK a `anuncios`), `storage_path text` (ruta dentro del bucket `anuncios-fotos`, AD-08), `orden smallint` (único por anuncio). La app lee las filas del anuncio ordenadas por `orden` ascendente y arma la URL pública con `StorageService().urlPublica(ruta)` (bucket público en lectura). No se modifica `storage_service.dart` (P1).

### 5.2 Capas

| Capa | Archivo | Responsabilidad |
| --- | --- | --- |
| Datos | `lib/services/fotos_service.dart` | `FotosBackend.obtenerRutas(anuncioId)`; `SupabaseFotosBackend` (usa `SupabaseCliente.cliente`); `ErrorFotos` con el mensaje de `mensajeDeError()`. |
| Servicio | mismo archivo | `FotosService` (singleton, `conBackend` para pruebas): `obtenerFotos(anuncioId)` devuelve las URLs públicas en orden. El armado de la URL es una función inyectable en el constructor de pruebas, así no se toca `StorageService`. |
| Pantalla | `lib/pages/vehicle_photos_page.dart` | `VehiclePhotosPage(vehiculo, onBack?, servicio?)`: carga, error con «Reintentar», vacío («Este anuncio no tiene fotos») y galería (imagen grande y miniaturas). Imagen rota → ícono, sin tumbar la página. Legible a 360 px (RNF-02). |

### 5.3 Punto de entrada

`VehicleDetailPage` agrega un botón «Ver fotos» que avisa con `onVerFotos` (opcional); no navega. `EmployeeScreen` lo conecta y muestra `VehiclePhotosPage` **en el mismo lugar de la ficha**, como la comparación (nuevo valor `fotos` de `MainFlowView`); `onBack` vuelve a la ficha. No se toca `_cerrarSesion` ni la carga de datos.

### 5.4 Pruebas y verificación

`test/fotos/` (backend falso, servicio y pantalla). Ver T-F06-16 y T-F06-17. **No verificado contra el Supabase real**: pendiente cargar a mano una foto de prueba y confirmar que la política de `anuncio_fotos` deja leer a un empleado.

## 6. Trabajo asumido de P4

**Quién y cuándo.** P5 (Emmanuel), el 2026-11-30, día de la entrega. P4 confirmó que no alcanzó a migrar su módulo a Supabase (ningún commit suyo toca estos archivos desde el 2026-11-08 en ninguna rama remota). La pantalla de comparación necesita una lista con datos reales y con selección, así que P5 hizo la migración **mínima** en archivos de P4. Cada archivo lleva un comentario «Migrado por P5». Esto no cambia la responsabilidad de P4 sobre sus specs y tareas (F-04, F-05), que no se tocaron.

### 6.1 Qué se migró

| Archivo | Cambio |
| --- | --- |
| `services/vehiculos_service.dart` | `obtenerVehiculos()` y `obtenerPorId(id)` consultan la tabla `anuncios` (más recientes primero). Mismo patrón que `FavoritosService`: interfaz `VehiculosBackend`, `SupabaseVehiculosBackend`, `ErrorVehiculos` con el mensaje de `mensajeDeError()`, y `VehiculosService.conBackend` para pruebas. |
| `models/vehiculo.dart` | Un dato ausente ya no se rellena (AD-05, RF-10): los atributos de texto se guardan nulos y su getter con el mismo nombre devuelve «No disponible»; `precio`, `kilometraje` y `ano` son nulos y tienen `precioFormateado`, `kilometrajeFormateado` y `anoTexto`. Campos nuevos: `portalOrigen`, `idPortal`, `fechaObtencion`, `urlOriginal`, `tipoVehiculo`, `publicadorNombre`. `fromMap`/`toMap` usan los nombres de columna. |
| `pages/vehicle_list_page.dart`, `widgets/cards/vehicle_card.dart` | Selección para comparar: casilla en cada tarjeta (además del corazón), contador, botón «Comparar» con 2 o más, aviso «Puedes comparar hasta 4 anuncios» al marcar el quinto (CA-4). |
| `pages/vehicle_detail_page.dart` | Solo lo mínimo: año con `anoTexto`; color y descripción sin textos supuestos («Gris» y una descripción genérica). |

**Se conservó la API del modelo** para no tocar `employee_screen.dart`: `marca`, `linea`, `ciudad`, `publicador`, `transmision`, `combustible`, `color` y `descripcion` siguen siendo `String`; la diferencia es que un valor ausente da «No disponible» en lugar de uno inventado. Con `tieneMarca`, `tieneLinea`, `tieneCiudad`, `tieneColor` y `tieneDescripcion` se distingue un valor real de «No disponible».

### 6.2 Comparación desde la lista

La selección vive en el estado de `VehicleListPage` (guarda los anuncios, no solo los ids, para que una búsqueda no los saque). «Comparar» muestra `VehicleComparisonPage` **en el mismo lugar de la lista**, como ya hace la ficha con `onBack`, y no con una ruta nueva: se mantienen la barra inferior y la selección. `onRemove` desmarca el anuncio; `onBack` vuelve a la lista (CA-7, CA-8). Cierra D-8 en lo que toca a CA-1 y CA-4 (lista).

### 6.3 Qué queda pendiente

- **Filtros** (`obtenerVehiculos(filtros)`): no implementados; la búsqueda de `employee_screen.dart` sigue filtrando en memoria.
- **Galería de fotos de solo lectura:** implementada (sección 5); falta verificarla con el Supabase real.
- Quedan resueltos con los cambios de 6.5: el manejo de errores de `employee_screen.dart`, los favoritos locales, el `TODO(P4)` de `FavoritesPage` y «Publicar Vehículo».

### 6.4 Pruebas y verificación

`test/vehiculos/vehiculos_service_test.dart` (modelo y servicio con un backend falso) y `test/vehiculos/vehicle_list_seleccion_test.dart` (CA-1, CA-2, CA-4, CA-7, CA-8). En `test/auth/cierre_desde_pantallas_test.dart` se agregó la ruta `/rest/v1/anuncios` al servidor simulado, porque `EmployeeScreen` ahora consulta anuncios al abrirse.

**No se verificó contra el Supabase real.** Pendiente con el `.env` real: que `obtenerVehiculos()` traiga anuncios (la tabla debe tener filas y la política `anuncios_leer` debe dejar leer a un empleado), que los nombres de columna del `select` coincidan con el proyecto desplegado, y que los favoritos y la comparación funcionen con `uuid` reales.

### 6.5 Tres cambios más en archivos de P4 (2026-11-30)

P5 los hizo el mismo día, sin tocar `_cerrarSesion` (de P4, ya probado) ni las specs y tareas de F-04 y F-05.

1. **Error y «Reintentar» en `employee_screen.dart`.** `_cargarDatos()` atrapa los fallos de `VehiculosService` y `FavoritosService` y muestra `AppErrorView` con un botón «Reintentar» que la vuelve a llamar; mientras carga, `AppLoading`. Se comprueba `mounted` después de cada `await` (mismo patrón que `admin_screen.dart`). *Por qué:* antes, si la consulta fallaba, la pantalla se quedaba cargando para siempre. El texto sale de `ErrorVehiculos.mensaje` / `ErrorFavoritos.mensaje` (ya traducidos con `mensajeDeError()` al crearse) y, para cualquier otro error, de `mensajeDeError()`.
2. **Favoritos unificados con `FavoritosService`.** La pantalla lee con `obtenerIds()` y alterna con `alternar(anuncioId)`; el corazón de la lista, el de la ficha y `FavoritesPage` comparten el estado. Si `alternar` falla se muestra un `SnackBar` y el corazón no cambia (el estado solo se actualiza tras un `alternar` exitoso). Se retiraron de `VehiculosService` `obtenerFavoritosIds`, `guardarFavoritosIds` y `obtenerRelacionesFavoritos`, junto con su uso de `shared_preferences`. En `FavoritesPage` se retiraron `favoritos` y `onRemoveFavorite` y el `TODO(P4)`; se agregó `onCambio` (opcional) para que la pantalla actualice el contador de la barra lateral cuando se quita un favorito desde esa página. *Por qué:* antes la lista guardaba en `shared_preferences` con ids que no son `uuid`, y `FavoritesPage` leía de otra fuente. `models/favorito.dart` **no se retiró**: sigue referenciado en `models/models.dart` (export) y en `test/widget_test.dart` (prueba 0).
3. **«Publicar Vehículo» retirado (AD-06).** Se quitó el botón y el botón «Crear Nuevo Anuncio» de la lista vacía en `vehicle_list_page.dart` (y su parámetro `onNavigateToCreate`), el flujo `crear` de `employee_screen.dart`, `agregarVehiculo` / `eliminarVehiculo` y los anuncios locales de `VehiculosService`, y `vehicle_create_page.dart`. *Por qué:* la app solo lee anuncios (AD-06), confirmado por el equipo.

**Pruebas ajustadas:** en `test/widget_test.dart`, la prueba 2 ahora comprueba que **no** hay botón «Publicar Vehículo», y se eliminó la prueba 4 (`VehicleCreatePage`) y los imports que quedaron sin uso; en `test/vehiculos/` se quitó `onNavigateToCreate` y la prueba del anuncio local.

## Historial

- 0.5.0 · 2026-11-30 · Sección 5 completa: galería de fotos de solo lectura (`FotosService`, `VehiclePhotosPage`, botón «Ver fotos»). Se registra que la subida del criterio «Almacenamiento de archivos» no la cubre P5 (AD-06). D-3 resuelta.
- 0.4.0 · 2026-11-30 · Sección 6.5: error y reintento, favoritos unificados y «Publicar Vehículo» retirado en archivos de P4. «Crear anuncio» sale del alcance de P5 por AD-06; fotos redefinidas como galería de solo lectura (pendiente).
- 0.3.0 · 2026-11-30 · Nueva sección 6, «Trabajo asumido de P4»: P5 migró `VehiculosService`, `VehiculoAnuncio` y la selección de la lista; pendientes anotados.
- 0.2.1 · 2026-11-29 · D-5 resuelta: el código se corrigió para seguir la spec (quitar con 2 anuncios cierra la comparación). Secciones 4.1, 4.4, 4.5 y 4.6 actualizadas. D-6, D-7 y D-8 siguen abiertas.
- 0.2.0 · 2026-11-29 · Se completa la sección de Comparación con el diseño de `VehicleComparisonPage` y sus diferencias con la spec (D-5 a D-8).
- 0.1.1 · 2026-11-29 · Favoritos queda ligado a RF-27 y RF-28; D-1 cerrada en requisitos.
- 0.1.0 · 2026-11-29 · Primera versión. Documenta el módulo de Favoritos ya implementado; Comparación y Crear anuncio y fotos quedan pendientes.
