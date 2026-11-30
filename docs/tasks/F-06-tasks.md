---
documento: tareas
id: F-06
titulo: Favoritos, comparación, crear anuncio y fotos
proyecto: Plataforma inteligente para el análisis del mercado automotor colombiano
version: 0.3.0
fecha: 2026-11-30
estado: en progreso
autores: [P5]
basado_en: [plan F-06 0.1.0, requisitos 0.3.0, F-06 0.1.1]
---

# Tareas · F-06 · Favoritos, comparación, crear anuncio y fotos

Plan: [`docs/plans/F-06-plan.md`](../plans/F-06-plan.md). Allí están las decisiones D-1 a D-4 (D-1 ya está cerrada: RF-27 y RF-28).

## Cómo leer las tareas

- **Responsable de todas: P5.** Lo que depende de otra persona va en tareas separadas.
- **Requisitos:** Los favoritos cubren RF-27 (marcar y desmarcar) y RF-28 (ver la lista de favoritos), agregados en `docs/requisitos.md` 0.3.0. «Sin RF» significa que no hay requisito para la tarea (crear anuncio y fotos, plan D-2 y D-3); no se les asignó uno por cuenta propia.
- **Estados:** pendiente, en curso, hecha.
- Las rutas de código son relativas a `Prototipo_Vehiculos_V2/automarket_v2/`.
- **Orden:** el código de Favoritos se escribió antes que este plan y estas tareas; se documentó después. No hay un commit de documentación previo al de código.

## Cómo se verificó (2026-11-29)

| Tipo | Qué cubre | Estado |
| --- | --- | --- |
| **L** · Pruebas locales | `flutter test --no-pub`: 19 pruebas de `test/favoritos/` y 12 de `test/comparison/`; suite completa 159 pasan y 1 se omite | Ejecutadas |
| **A** · Análisis | `flutter analyze --no-pub`: sin errores en los archivos nuevos; avisos preexistentes (`anonKey` obsoleto, asset `.env` ausente en el equipo) | Ejecutado |
| **S** · Contra Supabase real | Marcar, desmarcar y políticas con cuentas reales | **No ejecutado** |

Las pruebas se corrieron con un `.env` temporal copiado de `.env.example`. Un `[x]` indica evidencia L o A; ninguna demuestra que el proyecto real de Supabase esté bien configurado.

## Resumen

| ID | Tarea | Parte | Depende de | Requisitos | Estado |
| --- | --- | --- | --- | --- | --- |
| T-F06-01 | Modelo `FavoritoAnuncio` | Favoritos | — | RF-27, RF-28 | hecha |
| T-F06-02 | Interfaz `FavoritosBackend` y `ErrorFavoritos` | Favoritos | 01 | RF-27, RF-28 | hecha |
| T-F06-03 | `SupabaseFavoritosBackend` | Favoritos | 02 | RF-27, RF-28 | hecha |
| T-F06-04 | `FavoritosService` | Favoritos | 02 | RF-27, RF-28 | hecha |
| T-F06-05 | Backend falso y pruebas del servicio | Favoritos | 01, 04 | RF-27, RF-28 | hecha |
| T-F06-06 | `FavoritesPage` conectada al servicio | Favoritos | 04 | RF-27, RF-28 | hecha |
| T-F06-07 | Verificación local | Favoritos | 05, 06 | RF-27, RF-28 | hecha |
| T-F06-08 | Integración con P4 | Favoritos | 04, P4 | RF-27, RF-28 | hecha (por P5) |
| T-F06-09 | Validación con Supabase real | Favoritos | 03, P1 | RF-27, RF-28 | hecha (verificación manual) |
| T-F06-10 | Criterios de aceptación de favoritos en la spec F-06 | Favoritos | — | RF-27, RF-28 | hecha |
| T-F06-11 | Validación de 2 a 4 anuncios recibidos | Comparación | F-04 | RF-12 | hecha |
| T-F06-12 | Vista comparativa | Comparación | 11 | RF-13 (RF-10, RF-18) | hecha |
| T-F06-13 | Quitar un anuncio de la comparación | Comparación | 12 | RF-14 | hecha |
| T-F06-14 | Pruebas de comparación | Comparación | 11, 12, 13 | RF-12, RF-13, RF-14 | hecha |
| T-F06-15 | Formulario de crear anuncio conectado a `anuncios` | Crear anuncio y fotos | D-2 | Sin RF | Retirada por AD-06 |
| T-F06-16 | Galería de fotos de solo lectura (archivo nuevo) | Crear anuncio y fotos | D-3 | Sin RF | hecha (falta Supabase real) |
| T-F06-17 | Pruebas de la galería de fotos | Crear anuncio y fotos | 16 | Sin RF | hecha |

Orden de Favoritos: 01 → 02 → 03 y 04 → 05 y 06 → 07; después 08 y 09, que dependen de otras personas, y 10, que depende del equipo.

## A. Favoritos

### T-F06-01 · Modelo `FavoritoAnuncio`

- **Descripción:** modelo de una fila de `favoritos`, aparte del `Favorito` legado.
- **Archivos:** `lib/models/favorito_anuncio.dart`.
- **Requisitos:** RF-27, RF-28. Respaldo: `docs/modelo.md`.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] Tiene `usuarioId`, `anuncioId` y `creadoEn`.
  - [x] `fromMap` y `toMap` usan `usuario_id`, `anuncio_id` y `created_at`.
  - [x] Una fila incompleta lanza `FormatException` y no se rellena.
  - [x] `models/favorito.dart`, `vehiculos_service.dart` y `widget_test.dart` quedan sin cambios.
- **Notas:** evidencia L (`favoritos_service_test.dart`, grupo `FavoritoAnuncio`).

### T-F06-02 · Interfaz `FavoritosBackend` y `ErrorFavoritos`

- **Archivos:** `lib/services/favoritos_service.dart`.
- **Requisitos:** RF-27, RF-28. Respaldo: AD-02.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] `FavoritosBackend` declara `obtenerIdsFavoritos(usuarioId)`, `agregar(usuarioId, anuncioId)` y `quitar(usuarioId, anuncioId)`.
  - [x] `ErrorFavoritos` lleva un `mensaje` en español.

### T-F06-03 · `SupabaseFavoritosBackend`

- **Archivos:** `lib/services/favoritos_service.dart`.
- **Dependencias:** T-F06-02.
- **Requisitos:** RF-27, RF-28. Respaldo: AD-02, `docs/modelo.md`.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] Consulta, inserta y borra en `favoritos` con `SupabaseCliente.cliente`.
  - [x] Todo fallo sale como `ErrorFavoritos` con el mensaje de `mensajeDeError()`.
  - [x] El error 23505 al agregar se trata como éxito.
  - [ ] Probado contra el proyecto real (T-F06-09).
- **Notas:** esta clase **no tiene pruebas automáticas**.

### T-F06-04 · `FavoritosService`

- **Archivos:** `lib/services/favoritos_service.dart`.
- **Dependencias:** T-F06-02.
- **Requisitos:** RF-27, RF-28. Respaldo: contrato compartido con P4, patrón de `auth_service.dart`.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] Singleton con `factory`; `FavoritosService.conBackend(backend)` solo para pruebas.
  - [x] `obtenerIds()` devuelve `Future<Set<String>>` y `alternar(anuncioId)` devuelve `Future<void>`; la firma pactada no cambia.
  - [x] El usuario sale de `AuthService().usuarioActual`; sin sesión falla con `ErrorFavoritos`.
  - [x] Memoria de ids: una consulta; se actualiza solo si `alternar` termina bien; se descarta si cambia la cuenta.
  - [x] Las operaciones corren de a una y en orden.

### T-F06-05 · Backend falso y pruebas del servicio

- **Archivos:** `test/favoritos/fake_favoritos_backend.dart`, `test/favoritos/favoritos_service_test.dart`.
- **Dependencias:** T-F06-01, T-F06-04.
- **Requisitos:** RF-27, RF-28.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] `obtenerIds` devuelve lo esperado.
  - [x] `alternar` agrega cuando no existe y quita cuando ya existe.
  - [x] La memoria se actualiza sin nueva consulta.
  - [x] Casos de error, cambio de cuenta y llamadas sin esperar.
- **Notas:** evidencia L: 19 pruebas.

### T-F06-06 · `FavoritesPage` conectada al servicio

- **Archivos:** `lib/pages/favorites_page.dart`.
- **Dependencias:** T-F06-04.
- **Requisitos:** RF-27, RF-28.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] Llama a `FavoritosService().obtenerIds()` al cargar.
  - [x] Muestra `AppLoading` y `AppErrorView` (con «Reintentar»).
  - [x] El corazón de cada `VehicleCard` llama a `FavoritosService().alternar(id)`.
  - [x] `favoritos` y `onRemoveFavorite` son opcionales y se ignoran; la llamada de `employee_screen.dart` compila sin cambios.
  - [x] Deja `TODO(P4)` sobre la fuente de datos de `VehiculosService`.
- **Notas:** la página no tiene pruebas automáticas.

### T-F06-07 · Verificación local

- **Dependencias:** T-F06-05, T-F06-06.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] Las 19 pruebas de `test/favoritos/` pasan.
  - [x] La suite completa pasa.
  - [x] `flutter analyze --no-pub` no reporta errores en los archivos nuevos.

### T-F06-08 · Integración con P4

- **Descripción:** que P4 llame a `obtenerIds()` y `alternar(anuncioId)` desde sus pantallas cuando migre `VehiculosService` a Supabase, y que `FavoritesPage` cambie su fuente de datos (`TODO(P4)`).
- **Dependencias:** T-F06-04, P4.
- **Requisitos:** RF-27, RF-28.
- **Estado:** hecha el 2026-11-30 por P5, que asumió el trabajo de P4 (plan, 6.5).
- **Criterios de aceptación:**
  - [x] Los corazones de la lista y del detalle usan `FavoritosService`.
  - [x] `FavoritesPage` obtiene los anuncios de la misma fuente que la lista.
  - [x] Se retira el `TODO(P4)`.

### T-F06-09 · Validación con Supabase real

- **Dependencias:** T-F06-03, P1.
- **Requisitos:** RF-27, RF-28.
- **Estado:** hecha el 2026-11-30: P5 probó favoritos y comparación a mano contra el Supabase real con su `.env` (lista de 32 anuncios, «No disponible» y comparación).
- **Criterios de aceptación:**
  - [x] Marcar y desmarcar guarda y borra la fila de la cuenta.
  - [ ] Una cuenta no ve ni borra favoritos de otra.
  - [ ] Marcar dos veces el mismo anuncio no da error.
  - [ ] Una cuenta sin fila en `usuarios` recibe un mensaje claro.
- **Notas:** solo el primer criterio consta como probado a mano. Los otros tres (aislamiento entre cuentas, marcar dos veces y cuenta sin fila) no tienen registro de prueba contra el servidor real; quedan sin marcar.

### T-F06-10 · Criterios de aceptación de favoritos en la spec F-06

- **Descripción:** agregar a `docs/specs/F-06-comparar-anuncios.md` los criterios de favoritos, sin duplicarlos en otras specs (F-05 remite a F-06).
- **Archivos:** `docs/specs/F-06-comparar-anuncios.md` (0.2.0), `docs/specs/README.md`.
- **Requisitos:** RF-27, RF-28.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] La spec F-06 cita RF-27 y RF-28 y tiene los criterios CA-10 a CA-19, escritos sin nombrar tecnología.
  - [x] Los criterios de la comparación (CA-1 a CA-9) no se modificaron.
- **Notas:** CA-12 y CA-13 (persistencia y privacidad) se respaldan en la tabla y sus políticas, pero no se probaron contra el Supabase real (T-F06-09). Marcar desde la lista y la ficha depende de T-F06-08.

## B. Comparación

Spec: [F-06](../specs/F-06-comparar-anuncios.md). Diseño: sección 4 del plan. La pantalla solo recibe y muestra los anuncios; **quién los selecciona y navega hasta ella es de P4 y está por coordinar** (plan, D-8), así que RF-12 queda cubierto solo en la parte de validar el rango. Diferencias con la spec: plan, D-6 a D-8 (D-5 se resolvió corrigiendo el código).

### T-F06-11 · Validación de 2 a 4 anuncios recibidos

- **Archivos:** `lib/pages/vehicle_comparison_page.dart`.
- **Requisitos:** RF-12 (solo el rango; la selección en la lista no es de esta tarea).
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] Con menos de 2 anuncios muestra `AppErrorView` con «Marca al menos 2 anuncios para compararlos».
  - [x] Con más de 4 muestra `AppErrorView` con «Puedes comparar hasta 4 anuncios».
  - [x] Con 2, 3 o 4 muestra la comparación.
  - [ ] La pantalla de lista (P4) permite marcar de 2 a 4 y llega aquí (CA-1 y CA-4 de la spec).

### T-F06-12 · Vista comparativa

- **Archivos:** `lib/pages/vehicle_comparison_page.dart`.
- **Requisitos:** RF-13; RF-10 y RF-18 para «No disponible» y las unidades.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] Una columna por anuncio y las mismas filas para todos.
  - [x] El precio se rotula «Precio publicado» y se muestra en COP; el kilometraje, en km.
  - [x] Color, descripción y un precio de 0 se muestran «No disponible».
  - [x] 4 anuncios a 360 px no se desbordan.
  - [ ] Año, kilometraje, ciudad, transmisión y combustible ausentes se muestran «No disponible»: no es posible mientras `VehiculoAnuncio.fromMap` los rellene (plan, D-7).
  - [ ] Fila «Tipo de vehículo» de la spec: el modelo no tiene ese campo (plan, D-6).

### T-F06-13 · Quitar un anuncio de la comparación

- **Archivos:** `lib/pages/vehicle_comparison_page.dart`.
- **Requisitos:** RF-14.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] Cada columna tiene un botón «Quitar» que retira el anuncio y llama a `onRemove`.
  - [x] Con 3 o 4 anuncios, quitar uno deja la comparación con una columna menos (CA-7).
  - [x] Con 2 anuncios, quitar uno llama a `onRemove` y cierra la comparación con `onBack` (o `Navigator.maybePop` sin `onBack`), como pide la spec (A3, CA-8). Corregido; antes el botón se deshabilitaba (plan, D-5).
  - [ ] La lista de P4 recibe el aviso y deja el otro anuncio marcado (depende de P4).

### T-F06-14 · Pruebas de comparación

- **Archivos:** `test/comparison/vehicle_comparison_page_test.dart`.
- **Requisitos:** RF-12, RF-13, RF-14.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] Muestra 2 anuncios y muestra 4 anuncios.
  - [x] Quitar de 3 a 2 (CA-7); quitar uno de dos llama a `onRemove` y cierra (CA-8), con `onBack` y como ruta sin `onBack`; `onRemove` recibe los anuncios quitados.
  - [x] `AppErrorView` con 0, 1 y 5 anuncios.
  - [x] «No disponible» y 360 px.
- **Notas:** evidencia L: 12 pruebas.

## C. Crear anuncio y fotos

Sin requisitos (D-2, D-3). **Crear anuncio se retiró del alcance de P5 por AD-06** (decisión del equipo, 2026-11-30): la app solo lee anuncios. Las fotos quedan redefinidas como galería de solo lectura en un archivo nuevo; `gallery_page.dart` no se toca (lo usa `admin_screen.dart`).

- **T-F06-15 · Formulario de crear anuncio conectado a `anuncios`.** Retirada por AD-06. `vehicle_create_page.dart` se borró.
### T-F06-16 · Galería de fotos de solo lectura

- **Archivos:** `lib/services/fotos_service.dart`, `lib/pages/vehicle_photos_page.dart`; cambios mínimos en `lib/pages/vehicle_detail_page.dart` (botón «Ver fotos», callback `onVerFotos`) y `lib/screens/employee_screen.dart` (vista `fotos`).
- **Requisitos:** sin RF (D-3). La **subida** de fotos no la cubre P5 (AD-06); las fotos de prueba se cargan a mano en el panel de Supabase.
- **Estado:** hecha (código y pruebas pasan; falta la verificación con el Supabase real).
- **Criterios de aceptación:**
  - [x] `FotosBackend.obtenerRutas(anuncioId)` lee `anuncio_fotos` filtrando por `anuncio_id` y ordenando por `orden` ascendente.
  - [x] `FotosService.obtenerFotos(anuncioId)` devuelve las URLs públicas en orden; los fallos salen como `ErrorFotos` con el texto de `mensajeDeError()`.
  - [x] `VehiclePhotosPage` muestra cargando, error con «Reintentar», «Este anuncio no tiene fotos» y la galería (imagen grande y miniaturas); una imagen rota muestra un ícono.
  - [x] La ficha tiene «Ver fotos» (avisa con `onVerFotos`, sin navegar) y `EmployeeScreen` muestra la galería en el lugar de la ficha; `onBack` vuelve a la ficha. Evidencia: `flutter analyze`; la conexión en `EmployeeScreen` no tiene prueba propia.
  - [x] No se tocan `gallery_page.dart`, `storage_service.dart` ni archivos de P1; `_cerrarSesion` y la carga de datos quedan igual.
  - [ ] Verificación con el Supabase real (manual).

### T-F06-17 · Pruebas de la galería de fotos

- **Archivos:** `test/fotos/fake_fotos_backend.dart`, `test/fotos/fotos_service_test.dart`, `test/fotos/vehicle_photos_page_test.dart`.
- **Estado:** hecha.
- **Criterios de aceptación:**
  - [x] Servicio: orden por `orden`, lista vacía, error traducido.
  - [x] Pantalla: muestra fotos, estado vacío, error con «Reintentar», imagen que falla sin tumbar la página, y 360 px de ancho.
- **Notas:** evidencia L: 4 pruebas del servicio y 8 de la pantalla; suite completa 188 pasan (2026-11-30), con el `.env` real. En las pruebas toda imagen de red falla, así que la prueba de imagen rota es el caso normal; ninguna prueba descarga fotos reales.

## Historial

- 0.3.0 · 2026-11-30 · T-F06-16 y T-F06-17 detalladas (galería de solo lectura; la subida no la cubre P5, AD-06).
- 0.2.3 · 2026-11-30 · T-F06-09 hecha por verificación manual contra el Supabase real; solo el primer criterio queda marcado.
- 0.2.2 · 2026-11-30 · T-F06-08 hecha por P5. T-F06-15 retirada por AD-06; T-F06-16 y T-F06-17 redefinidas como galería de solo lectura (pendientes).
- 0.2.1 · 2026-11-29 · T-F06-13 y T-F06-14 se corrigen: quitar con 2 anuncios cierra la comparación según la spec (D-5 resuelta).
- 0.2.0 · 2026-11-29 · Comparación hecha (T-F06-11 a T-F06-14), con las diferencias con la spec anotadas.
- 0.1.2 · 2026-11-29 · T-F06-10 hecha: la spec F-06 0.2.0 tiene los criterios de favoritos.
- 0.1.1 · 2026-11-29 · Las tareas de Favoritos citan RF-27 y RF-28; T-F06-10 pasa a ser agregar los criterios a la spec F-06.
- 0.1.0 · 2026-11-29 · Primera versión. Favoritos documentado como hecho; Comparación y Crear anuncio y fotos como pendientes.
