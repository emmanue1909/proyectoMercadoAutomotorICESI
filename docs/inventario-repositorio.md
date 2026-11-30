---
documento: inventario-repositorio
proyecto: Plataforma inteligente para el análisis del mercado automotor colombiano
version: 0.1.0
fecha: 2026-11-29
estado: borrador
rama: parte5 (commit c934913)
---

# Inventario del repositorio, por módulo

Este documento describe qué hay en el repositorio al 2026-11-29, módulo por módulo. Se hizo leyendo los archivos; **no se ejecutó** `flutter test`, `flutter analyze` ni la app, así que los números de pruebas y los resultados que se citan vienen de `CLAUDE.md` y `docs/tasks/`, no de una corrida nueva. Los enlaces entre módulos y los hallazgos de la sección 15 sí salen de leer el código.

## 1. Vista general

| Ruta | Qué es | Archivos |
| --- | --- | --- |
| `README.md`, `AGENTS.md`, `CLAUDE.md` | Presentación, reglas del agente, guía de trabajo | 3 |
| `docs/` | PRD, requisitos, spine, modelo, specs, planes, tareas, contexto y MER | 23 archivos |
| `supabase/` | SQL de la base de datos (esquema, políticas, bucket, datos de prueba) | 4 |
| `Prototipo_Vehiculos_V2/automarket_v2/` | App Flutter (web y Windows) | `lib/` 38, `test/` 8, `tool/` 2, más plataformas |
| `.agents/skills/mer-svg/` | Skill para generar el MER en notación Barker | 1 |
| Raíz | Un video de recorrido (≈19 MB, `.mp4`) con el nombre de los 5 integrantes | 1 |

**Equipo:** Emmanuel Muñoz, Felipe Cuadros, Juan Diego Dominguez, Isabella Sandoval y Juan Fernando Devia. Los documentos de `docs/` los reparten como P1 (base de datos, Felipe Cuadros), P2 (sesión, Juan Diego Dominguez), P3 (administrador), P4 (empleado) y P5. El reparto de P3 a P5 con nombre propio no aparece en el repositorio (`docs/reparto-trabajo.pdf` se cita pero no existe).

**Historial git (más reciente primero):** `c934913` merge de `dev` en `parte5` · `56216dc` mejora de sesión y pruebas de Supabase · `1ade647` merge `dev` en `feature/p2-auth` · `185e3df` F-03-tasks · `8a6aea4` StorageService, script de importación, retiro de la IA · `ca1e835` traductor de errores y widgets de carga/error · `a7454ef` cliente Supabase y configuración · `97e0566` SQL · `b80719f` modelo y plan de F-03 · `562b5da` AppGate · `cfea4d0` control de sesión y rol · `3f92beb` AuthService y login · `dc6ab52` plan/tareas F-01 · `fde1eac` specs y CLAUDE.md · `9a66891` integrantes · `e72c35c` merge PR #1 · `5d88be0` mejoras del prototipo · `853303b` primer prototipo · `9d75119` primera documentación · `bbfb9bb` commit inicial.

## 2. Raíz del repositorio

### `README.md`
Solo el título y la lista de cinco integrantes. No dice qué es el proyecto ni cómo ejecutarlo.

### `AGENTS.md`
Reglas para agentes. **Describe un proyecto distinto al del MVP**: dice que el sistema debe consolidar, limpiar, deduplicar y *predecir* el mercado a partir de **5 portales** (OLX, TuCarro/Mercado Libre, VendeTuNave, MotoYa, Sergio Sierra Motos), con ETL batch, NextiaDI, HierMatcher, análisis de algoritmos de predicción y un Data Warehouse en 3FN. Exige notación Barker, 3FN, entidades en singular y mayúsculas, y actualizar a la vez el SVG y el documento de justificaciones del MER. Cita rutas que ya no existen (`docs/contexto-reto8-mer.md`, `docs/mercadoAutomotorMER-justificaciones-diseno.md`; hoy están en `docs/contexto/` y `docs/mer/`).

### `CLAUDE.md`
Guía de trabajo para Claude Code: qué es la app, alcance del MVP, estado de F-01, convenciones (español de Colombia, COP, km, «No disponible», sin registro libre, procedencia del anuncio), qué no incluir en commits y advertencias. Fija que, si difiere de los documentos, prevalecen los documentos.

### Video
`video recorrido EmmanuelMuñoz, FelipeCuadros, JuanDiegoDominguez, IsabelasSandoval, JuanDevia.mp4`. No se abrió; solo se confirmó que existe y su tamaño.

## 3. App Flutter: configuración (`Prototipo_Vehiculos_V2/automarket_v2/`)

| Archivo | Contenido |
| --- | --- |
| `pubspec.yaml` | `automarket_v2` 1.0.0+1, SDK `>=3.0.0 <4.0.0`. Dependencias: `cupertino_icons`, `shared_preferences ^2.5.6`, `supabase_flutter ^2.18.3`, `flutter_dotenv ^6.0.2`. Dev: `flutter_test`, `flutter_lints ^2.0.0`, `supabase ^2.16.5` (la usa el script de `tool/`). Declara `.env` como asset. |
| `.env.example` | Plantilla con `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY`. Aclara que la secret key no va en la app. |
| `.env` | Ignorado por git (comprobado con `git check-ignore`). Se empaqueta con la app: cualquiera que reciba el build puede leer la URL y la publishable key. |
| `analysis_options.yaml` | Reglas de lint (34 líneas). |
| `README.md` | Plantilla por defecto de Flutter, sin información del proyecto. |
| `web/`, `windows/` | Plataformas habilitadas. **No hay `android/`**, aunque la spine dice «web y Android». |

## 4. Módulo `core/` (P1)

Configuración y utilidades de Supabase. `core.dart` exporta los tres archivos.

- **`entorno.dart` · `Entorno`**: carga el `.env` con `flutter_dotenv` y expone `supabaseUrl` y `supabasePublishableKey`. Si falta una variable o está vacía lanza un `StateError` que dice qué hacer. Implementa AD-09.
- **`supabase_cliente.dart` · `SupabaseCliente`**: `inicializar()` carga el entorno y llama a `Supabase.initialize`; `cliente` entrega el cliente. Es el único punto de acceso (AD-01, AD-02).
- **`errores_supabase.dart` · `mensajeDeError(Object)`**: traduce a español los errores de `AuthException` (credenciales, correo sin confirmar, usuario existente, contraseña débil, límite de peticiones, proveedor desactivado), `PostgrestException` (23505, 23503, 23514, 42501, PGRST116), `StorageException` (404, 413) y fallos de red por texto. Cualquier otro: «Ocurrió un error inesperado».

**Uso real:** `main.dart` usa `SupabaseCliente`; `auth_service.dart` y `storage_service.dart` también. **Nadie llama a `mensajeDeError`** (ni siquiera `auth_service`, que tiene su propio `TipoErrorAuth`).

## 5. Módulo `models/`

`models.dart` exporta los cuatro modelos.

| Modelo | Campos | Observaciones |
| --- | --- | --- |
| `VehiculoAnuncio` | `id`, `marca`, `linea`, `ano`, `precio` (double), `kilometraje` (int), `ciudad`, `idVendedor`, `publicador`, `transmision`, `combustible`, `color?`, `descripcion?` | Getters `titulo`, `ubicacion`, `precioFormateado` («$ 65.000.000 COP») y `kilometrajeFormateado` («48.500 km»). `fromMap` acepta formatos antiguos (precio o km como texto, `titulo` que se separa en marca y línea) y **rellena por defecto**: precio 0, km 0, año 2020, marca «General», línea «Vehículo», ciudad «Cali, Valle del Cauca», transmisión «Automática», combustible «Gasolina». Eso contradice AD-05 y RF-10. |
| `Usuario` | `id`, `nombre`, `correo`, `rol`, `telefono?`, `sucursal?`, `activo` | El comentario del rol sigue siendo `'Empleado' \| 'Administrador' \| 'Particular' \| 'Concesionario'`. `fromMap` asume rol «Empleado» y `activo = true` si faltan (por eso `AuthService` valida la fila antes). Trae `usuariosSimulados` (4 usuarios de ejemplo). |
| `Trabajador` | `id`, `nombre`, `cedula`, `correo`, `telefono`, `rol`, `sucursal`, `fechaIngreso` (texto) | Modelo del prototipo de gestión de personal. No coincide con la tabla `usuarios` (no tiene `activo`, agrega `cedula` y `fechaIngreso`). |
| `Favorito` | `id`, `idUsuario`, `idVehiculo`, `fechaAgregado` | Relación N:M del prototipo, con ids de texto. La tabla real usa `usuario_id`/`anuncio_id` (uuid). |

**Brecha con la base de datos:** los modelos usan nombres en camelCase y `ciudad`/`publicador` como texto libre; la tabla `anuncios` usa `snake_case`, `publicador_tipo` en minúscula, `url_original`, `portal_origen`, `id_portal`, `fecha_obtencion` y `tipo_vehiculo`, que `VehiculoAnuncio` no tiene.

## 6. Módulo `services/`

### `auth_service.dart` (P2) · el módulo más trabajado
- **Tipos:** `RolUsuario` (empleado, administrador), `EstadoSesion` (sinSesion, autenticado), `TipoErrorAuth` (credencialesIncorrectas, cuentaDesactivada, sinConexion, sinAcceso, cancelado, inesperado) y `ErrorAutenticacion`.
- **`AuthBackend`** (interfaz): `iniciarSesion`, `obtenerFilaUsuario`, `idSesionActual`, `cerrarSesion`, `sesionTerminada`.
- **`SupabaseAuthBackend`**: `signInWithPassword`, lectura de `usuarios` por `uuid` con `maybeSingle`, `getSession` (renueva si venció), `signOut`, y un flujo `sesionTerminada` basado en `onAuthStateChange` que solo cuenta `signedOut` sin sesión actual. Traduce errores a `ErrorAutenticacion` (`AuthRetryableFetchException` sin código HTTP = sin conexión).
- **`AuthService`** (singleton; `AuthService.conBackend` para pruebas): `iniciarSesion`, `restaurarSesion`, `cerrarSesion`, `usuarioActual`, `rolActual`, `estadoSesion`, `cambiosSesion`. Ejecuta las operaciones **en turnos** para que no se crucen, cancela un inicio si se pidió un cierre después, valida la fila (existe, `id` coincide, `activo == true`, rol reconocido en minúscula) y descarta la sesión del proveedor si la cuenta no puede entrar.
- **Límites conocidos:** no detecta que una cuenta se desactive con la sesión abierta (D-5); no hay tiempo máximo para las peticiones; no hay cierre por inactividad (RNF-12, tarea T-F01-13 sin hacer).

### `storage_service.dart` (P1)
`StorageService` (singleton) con `subirFoto(anuncioId, bytes, nombre)` (ruta `<anuncioId>/<marca de tiempo>_<nombre limpio>`, tipo MIME por extensión), `urlPublica(ruta)` y `eliminarFoto(ruta)`. Bucket `anuncios-fotos`. **No lo usa ninguna pantalla.**

### `vehiculos_service.dart` (prototipo, P4)
Singleton con `shared_preferences`. Trae 10 vehículos de ejemplo (ids `v1`…`v10`) y los guarda en la clave `automarket_vehiculos_v3`. Métodos: `obtenerVehiculos`, `agregarVehiculo`, `eliminarVehiculo`, `obtenerRelacionesFavoritos`, `obtenerFavoritosIds`, `guardarFavoritosIds`. El usuario de favoritos está fijo en `usr_emp_01`. **No usa Supabase**: la lista que ve el empleado no es la tabla `anuncios`.

### `trabajadores_service.dart` (prototipo, P3)
Singleton con `shared_preferences` (`automarket_trabajadores_v1`), con dos trabajadores de ejemplo. Métodos: `obtenerTrabajadores`, `agregarTrabajador`, `eliminarTrabajador`. **No crea cuentas de Auth ni toca `usuarios`**: F-02 no está implementada.

## 7. Módulo `screens/`

| Pantalla | Rol | Qué hace |
| --- | --- | --- |
| `app_gate.dart` (P2) | Ambos | `AppGate` es la pantalla inicial. Al abrir muestra un indicador mientras `AuthService.restaurarSesion()` verifica la sesión; sin sesión muestra el login; con sesión muestra la pantalla del rol dentro de `GuardiaRol`. Cambia su contenido sin abrir rutas (volver atrás no recupera pantallas protegidas), cierra rutas, diálogos y avisos cuando la sesión termina, y ofrece «Reintentar» si no se pudo verificar. `GuardiaRol` solo construye el módulo si el rol coincide; si no, «No tienes permiso para ver esta sección». Es control de interfaz, no de backend. |
| `login_screen.dart` (P2) | Ninguno | Estado del formulario (correo, contraseña, cargando, mensaje) y llamada a `AuthService`. Mensajes: «Correo o contraseña incorrectos», «Tu cuenta está desactivada», conexión, y «No se pudo iniciar sesión» (provisional, D-6) para los demás. No navega. |
| `employee_screen.dart` (P4) | Empleado | Barra lateral con «Explorar (Scraping)» y «Favoritos». Pestaña 0: lista con buscador de texto, detalle y formulario «Publicar vehículo». Pestaña 1: favoritos. Diálogo «Contactar Anunciante» que muestra «Mensaje enviado» sin enviar nada. Usa `VehiculosService` (datos locales). |
| `admin_screen.dart` (P3) | Administrador | Barra lateral con «Gestión Empleados» y «Galería de Widgets». Lista de trabajadores con búsqueda, diálogo para agregar (nombre, cédula, teléfono, correo, cargo, sede) y confirmación para eliminar. Usa `TrabajadoresService` (datos locales). |

**Defecto abierto (documentado):** en `employee_screen.dart` y `admin_screen.dart`, «Cerrar Sesión» solo hace `pushReplacement` a `LoginScreen` y **no cierra la sesión** de Supabase. `CLAUDE.md` pide no editarlas sin autorización. Ambas siguen importando `login_screen.dart`.

## 8. Módulo `pages/`

Vistas de presentación; reciben datos y callbacks por constructor.

| Página | Contenido |
| --- | --- |
| `login_page.dart` | Tarjeta con ícono, «AutoMarket V2», campos de correo y contraseña (oculta), mensaje de error en rojo y botón «Iniciar sesión» / «Ingresando…». Sin registro ni recuperar contraseña. |
| `vehicle_list_page.dart` | Título «Explorador de Anuncios (Tu Carro Ya)», contador, insignia **«Scraping Activo»** (fija, no refleja nada real), botón «Publicar Vehículo», buscador y lista de `VehicleCard`. Vacío: «No hay vehículos registrados» o «No se encontraron vehículos para "…"». |
| `vehicle_detail_page.dart` | Ficha con título, precio, ciudad, publicador, kilometraje, transmisión, combustible, año, color y descripción; botones favorito y «Contactar Vendedor». Si no hay color muestra «Gris»; si no hay descripción muestra un texto inventado («Vehículo en óptimas condiciones…»). No tiene «Ver anuncio original» ni fotos. |
| `vehicle_create_page.dart` | Formulario para publicar un anuncio: marca, línea, precio, km, ciudad, tipo de publicador, transmisión, combustible, año (1950–2030), color, descripción. Todo se valida como obligatorio salvo color y descripción; si falta color pone «Gris»; `idVendedor` es `usr_dealer_01` o `usr_part_01`. |
| `favorites_page.dart` | Lista de favoritos o estado vacío con «Explorar Anuncios». |
| `worker_list_page.dart` | Lista de `WorkerCard` con buscador (nombre, cédula, cargo, correo), «Agregar Trabajador» y estado vacío. |
| `gallery_page.dart` | Catálogo de los componentes reutilizables (botones, campos, badges, tarjetas, specs). Es una pestaña del administrador. |

## 9. Módulo `widgets/`

`widgets.dart` exporta todos. Colores base: azul oscuro `#0F2041`, fondo `#F5F6F8`.

- **`buttons/app_button.dart`**: `AppButton` (variantes primary, secondary, outlined, danger, ghost; `icon`, `isLoading`, `isFullWidth`) y `AppIconButton`.
- **`inputs/`**: `AppTextField` (validador, teclado, `obscureText`, `maxLines`, `onFieldSubmitted`), `AppDropdownField<T>` y `AppSearchField` (con limpiar).
- **`cards/`**: `AppCard`, `VehicleCard` (anuncio con favorito) y `WorkerCard` (con eliminar).
- **`bars/`**: `AppSidebar` + `SidebarItemData` (con insignia y «Cerrar sesión»), `AppTopBar` (título, subtítulo, volver, acciones) y `AppStatusBadge` (variantes info, success, danger, purple, warning, neutral).
- **`custom/`**: `VehicleSpecTile`, `AppLoading` y `AppErrorView` (mensaje y «Reintentar»). Estos dos últimos son de P1 y **no los usa ninguna pantalla** todavía (solo `app_gate` y la pantalla de error propia).
- **Sin tema responsivo:** las pantallas usan `Row` con una barra lateral de 250 px, lo que no sirve a 360 px (RNF-02), aunque las pruebas de login y del error de `AppGate` sí verifican 360 px.

## 10. Módulo `supabase/` (P1)

Se ejecutan en este orden en el SQL Editor: `schema.sql`, `policies.sql`, `storage.sql`, `seed.sql`.

- **`schema.sql`**: tablas `usuarios` (uuid de Auth, `rol` ∈ {empleado, administrador}, `activo`), `anuncios` (procedencia obligatoria + atributos opcionales, restricciones de año/precio/km, único `(portal_origen, id_portal)`), `favoritos` (PK compuesta) y `anuncio_fotos` (único `(anuncio_id, orden)`), con 6 índices.
- **`policies.sql`**: función `es_administrador()` (`security definer`), RLS en las cuatro tablas. `usuarios`: lee cualquiera con sesión; crea y edita solo el administrador; no hay borrado. `anuncios` y `anuncio_fotos`: **cualquier cuenta con sesión lee, crea, edita y borra**. `favoritos`: solo las propias.
- **`storage.sql`**: bucket público `anuncios-fotos`; lectura abierta, subir/reemplazar/borrar con sesión.
- **`seed.sql`**: crea las filas de `usuarios` de `empleado@automarket.com` y `admin@automarket.com` (deben existir antes en Auth) y 30 anuncios de Mercado Libre (`MCO-1001`…`MCO-1030`). Incluye casos nulos a propósito (según las notas de ejecución: 2 sin precio, 2 sin km, 2 sin año y 2 sin ciudad); también uno sin URL, uno sin línea, uno sin publicador, uno sin transmisión/combustible y uno casi vacío. Hay 2 motocicletas.

## 11. Carpeta `tool/`

- **`importar_anuncios.dart`**: script de Dart puro. Uso: `dart run tool/importar_anuncios.dart <archivo.json> <correo> <contrasena>`. Lee el `.env`, inicia sesión con la cuenta dada, convierte cada anuncio a una fila (vacíos a `null`, descarta los que no traen `portal_origen` e `id_portal`) y hace `upsert` por `portal_origen,id_portal`. Sella `fecha_obtencion` con la hora actual. Es el punto donde se conectaría la obtención real.
- **`anuncios_ejemplo.json`**: tres anuncios (`MCO-2001`, `MCO-1001` con precio modificado para probar la actualización, y `MCO-2002` casi vacío). Según las notas, la prueba dejó 32 anuncios y repetirla no duplicó.

**No existe** ningún módulo que obtenga anuncios del portal (F-03 «obtener automáticamente»): solo esta importación manual.

## 12. Pruebas (`test/`)

Según `CLAUDE.md` (2026-11-28): 128 pasan y 1 omitida, 0 errores en `flutter analyze` y 29 avisos informativos. No se volvió a correr.

| Archivo | Qué cubre |
| --- | --- |
| `auth/auth_service_test.dart` (494 líneas) | Inicio de sesión, filas no válidas, errores del backend, carreras entre inicio y cierre, cierre. |
| `auth/restaurar_sesion_test.dart` | CP-1…CP-5: recuperar la sesión, cuenta que no puede entrar, fallos de verificación, carreras. |
| `auth/supabase_auth_backend_test.dart` | El backend real contra un cliente de Supabase simulado (sin llamadas de registro, renovación, errores 500, cierre sin conexión). |
| `auth/app_gate_test.dart` (498 líneas) | Arranque, login a través de `AppGate`, cierre, `GuardiaRol`, 360 px. |
| `auth/login_screen_test.dart` | Formulario, mensajes, «Ingresando…», contraseña oculta. |
| `auth/cierre_desde_pantallas_test.dart` | Reproduce el bug del cierre en las pantallas; **omitida** salvo con `--dart-define=CIERRE_INTEGRADO=true`. |
| `auth/fake_auth_backend.dart` | Backend falso de pruebas. |
| `widget_test.dart` | Recorrido del prototipo: coherencia del modelo, login, lista, detalle y creación. |

**Sin pruebas:** `core/`, `StorageService`, `VehiculosService`, `TrabajadoresService`, `tool/` y el SQL.

## 13. Documentación (`docs/`)

Versiones y estado según el encabezado de cada archivo; todos están en `borrador`.

| Documento | Versión | Qué contiene |
| --- | --- | --- |
| `prd.md` | 0.1.0 | Problema, usuarios (empleado, administrador), objetivos O-01…O-06, alcance, restricciones (30-nov-2026, 5 personas, una fuente) y 7 preguntas abiertas. |
| `requisitos.md` | 0.2.0 | RF-01…RF-26 y RNF-01…RNF-13, cada uno ligado a un objetivo, con prioridad Debe/Debería/Podría. |
| `architectural_spine.md` | 0.1.1 | Stack (Flutter y Supabase), diagrama y AD-01…AD-09; lo diferido (obtención, creación de cuentas, RLS, fotos de perfil). |
| `modelo.md` | 0.1.0 | Las 4 tablas, el bucket, reglas, políticas y decisiones (se agrega `tipo_vehiculo`, roles en minúscula, RLS activada, la app escribe `anuncios`). |
| `specs/F-01 … F-06` + `README.md` + `reporte.md` | 0.1.0–0.2.0 | Seis specs con 55 criterios de aceptación; el reporte de la crítica marca todo en verde y 17 preguntas abiertas. Avance declarado: 0 implementadas, 0 aprobadas. |
| `plans/F-01-sesion.md` | 0.1.0 | Plan de P2: alcance, arquitectura, flujos, 12 decisiones D-1…D-12 (muchas siguen abiertas). |
| `plans/F-03-plan.md` | 0.1.0 | Plan de P1: base, configuración, almacenamiento, datos de prueba, importación y retiro de la IA. |
| `tasks/F-01-sesion.md` | 0.2.1 | T-F01-01…T-F01-13: hechas 02–07 y 09; en curso 01 y 08; **pendientes 10, 11, 12, 13**. |
| `tasks/F-03-tasks.md` | 0.2.0 | T-01…T-38, todas marcadas hechas, con notas de ejecución. |
| `contexto/contexto_mer_plataforma_automotor.md` (+ `.docx`) | — | Contexto del MER: naturaleza de la plataforma, problema, solución, roles, entidades por bloque, decisiones y sustento en la literatura. |
| `contexto/contexto-reto8-mer.md` | — | Versión corta con las preguntas por confirmar antes de modelar. |
| `mer/mercadoAutomotorMER-barker.svg` y `…-version2.0.svg` | v1 y v2 | Diagramas Barker. |
| `mer/…justificaciones-diseno.md` y `…version2.0.md` | v1 y v2 | Justificaciones de cada entidad, 3FN, matriz de relaciones y supuestos. La v2.0 agrega `USUARIO` con subtipos `ADMIN`/`EMPLEADO`, `FAVORITO`, `HISTORIAL_BUSQUEDA`, `HISTORIAL_PRECIO`, `LOG_EJECUCION_MODELO`, `PREDICCION_MERCADO` y elimina `VENDEDOR`. |

### Estado de las specs frente al código

| Spec | Qué pide | Estado en el código |
| --- | --- | --- |
| F-01 Sesión | Entrar, salir, sin sesión no hay anuncios | **Casi hecha**: login, rol, persistencia y pruebas; falta el cierre de sesión en las dos pantallas y la validación con Supabase real. Sin cierre por inactividad. |
| F-02 Cuentas de empleados | Crear, listar, editar, desactivar | **No implementada**: la pantalla del administrador trabaja con `Trabajador` local, sin Auth, sin contraseña, sin estado «Activa/Desactivada» y con «Eliminar» (la spec dice que no se borra). |
| F-03 Obtener anuncios | Obtención automática ≥ 1 vez al día | **Parcial**: tabla, procedencia, `upsert` y script manual. No hay obtención automática ni portal elegido. |
| F-04 Buscar y filtrar | Texto, marca, modelo, año, precio, km, ciudad, total, quitar filtros | **Parcial**: solo un buscador de texto sobre datos locales; sin filtros ni rangos. |
| F-05 Ficha | Atributos, «Precio publicado», publicador, «No disponible», anuncio original | **Parcial**: hay ficha pero con datos locales, sin «No disponible», sin enlace original, con valores por defecto inventados. |
| F-06 Comparar | 2 a 4 anuncios lado a lado | **No existe**. |

## 14. Cobertura de los objetivos del PRD (resumen)

O-01 buscar: parcial. O-02 ficha: parcial. O-03 comparar: sin empezar. O-04 centralizar con un portal: solo importación manual. O-05 información organizada: base lista, pantallas sin conectar. O-06 administrador gestiona empleados: sin empezar (solo maqueta).

## 15. Hallazgos y riesgos

1. **La app no usa la base de datos.** Lista, detalle, favoritos, creación y trabajadores se guardan en `shared_preferences`; solo la sesión usa Supabase.
2. **Incumplen AD-05/RF-10:** `VehiculoAnuncio.fromMap` y las pantallas sustituyen ausentes por 0, «Gris», «Cali», «Automática», «Gasolina» o un texto de descripción. Hay que cambiar eso antes de conectar la tabla.
3. **El cierre de sesión de empleado y administrador no cierra sesión** (documentado; cambio propuesto en las notas de T-F01-11).
4. **Políticas RLS demasiado abiertas:** cualquier cuenta autenticada puede crear, editar y borrar anuncios y fotos, y leer todos los usuarios. Además, el **registro libre sigue abierto** en Auth (nota de `F-03-tasks.md`): una cuenta autorregistrada podría escribir anuncios, aunque la app le niegue la entrada.
5. **«Publicar Vehículo»** contradice AD-06 («la app solo lee») y el PRD no lo pide; `modelo.md` lo justifica como decisión de P1.
6. **Textos fuera de lugar:** «Explorar (Scraping)», «Scraping Activo» y «Tu Carro Ya» sugieren una obtención en vivo que no existe. «Contactar Vendedor» muestra un éxito falso; F-05 lo deja fuera de alcance.
7. **Trabajadores vs. cuentas:** `Trabajador` no encaja con `usuarios`; hay roles de cargo («Asesor Comercial»…) que no existen en el modelo, y F-02 aún no puede decidir cómo crear cuentas sin exponer la secret key.
8. **Módulos sin usar:** `StorageService`, `mensajeDeError`, `AppLoading`, `AppErrorView`; sin fotos en ninguna pantalla.
9. **Plataformas:** no hay `android/`, aunque la spine y RNF-02 priorizan celular; la interfaz usa barra lateral fija de 250 px.
10. **Documentos que se contradicen:** `AGENTS.md` y el MER v2.0 describen cinco portales, predicción, ML y un Data Warehouse con muchas entidades, mientras el PRD los deja fuera del MVP y la base real tiene cuatro tablas. `CLAUDE.md` indica que prevalecen los documentos del MVP. La spine dice «RLS no se usa», `modelo.md` dice que se activó.
11. **Referencias rotas:** `docs/reparto-trabajo.pdf` (citado en el plan de F-01) y las skills `sdd-*` no están en el repositorio; `AGENTS.md` apunta a rutas viejas; `docs/specs/README.md` dice «Implementadas: 0 de 6» y no se actualizó.
12. **Pendiente de F-01:** validar con Supabase real al administrador y los roles, credenciales incorrectas, cuenta desactivada, persistencia y políticas. El cambio del `import` en `main.dart` (commit `562b5da`) falta avisarlo a P1.
13. **Fecha:** hoy es 2026-11-29 y la entrega del MVP es el 2026-11-30.

## 16. Qué no se revisó

No se ejecutaron las pruebas ni la app, no se abrió el video, el `.docx`, los dos SVG ni `pubspec.lock`, y no se consultó el proyecto real de Supabase. Las carpetas `web/` y `windows/` se listaron, no se leyeron a fondo.

## Historial

- 0.1.0 · 2026-11-29 · Primera versión: inventario por módulo del repositorio en la rama `parte5`.
