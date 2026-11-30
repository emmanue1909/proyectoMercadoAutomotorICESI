# CLAUDE.md

Guía de trabajo para Claude Code en este repositorio. Describe el estado del código al **2026-11-30**. La presentación, la instalación y la preparación de Supabase están en [`README.md`](README.md).

## Fuentes de verdad

- **Qué hace hoy la aplicación:** el código, el SQL y las pruebas.
- **Qué debería hacer:** el alcance lo fija `docs/prd.md`; también `docs/requisitos.md`, las specs y la spine.
- Si el código, este archivo y los documentos difieren, **avisa al usuario**. No cambies el código para ajustarlo a un documento sin que te lo pidan, ni presentes un requisito como implementado.
- `docs/tasks/`, `docs/plans/`, `docs/inventario-repositorio.md`, `docs/specs/README.md` y `docs/specs/reporte.md` son registros con fecha. Un «pendiente» escrito allí puede estar resuelto: compruébalo en el código.
- `AGENTS.md`, `.agents/`, `docs/contexto/` y `docs/mer/` corresponden al entregable académico del modelo de datos (cinco portales, predicción, *Data Warehouse*, notación Barker). **No describen la aplicación ni la base implementada.** Aplican si la tarea es sobre el MER; las rutas que cita `AGENTS.md` no incluyen las subcarpetas actuales `docs/contexto/` y `docs/mer/`.

## Contexto

**AutoMarket** (proyecto de seminario, equipo de cinco, entrega el 30 de noviembre de 2026): aplicación Flutter para consultar y comparar anuncios del mercado automotor colombiano, sobre Supabase. Los usuarios de la aplicación tienen uno de dos roles: `empleado` o `administrador`. El trabajo del equipo está integrado en `dev`.

El MVP del PRD incluye cosas que **no** están en el código:

- Obtención automática desde un portal (solo hay SQL de prueba e importación manual desde JSON).
- Filtros de búsqueda (solo texto, en memoria).
- En la ficha: nombre del publicador, tipo de vehículo, portal, fecha de obtención, rótulo «Precio publicado» y enlace al original.
- Diseño para celular y cierre por inactividad.

Fuera del MVP: *machine learning*, estimación de precios, tendencias, histórico y varios portales a la vez. La IA del prototipo se retiró; no la reintroduzcas.

**Solo visual, no hay lógica detrás:** «Contactar Vendedor»/«Enviar Mensaje» (muestra éxito sin enviar nada), «Explorar (Scraping)», «Scraping Activo», «tiempo real» y «Tu Carro Ya».

## Reparto inicial y asignaciones posteriores

**P1 a P5 son referencias al reparto de trabajo del equipo. No son roles de usuario, módulos del sistema ni capas de la arquitectura.** Aparecen en comentarios y documentos. No deduzcas el área de una parte a partir del nombre de una pantalla o de un rol.

Fuente de las áreas: `reparto-trabajo.pdf` («Reparto de trabajo · Entrega Supabase»). No está versionado en `dev`; los documentos lo citan como `docs/reparto-trabajo.pdf`. Los traspasos de cada parte tampoco están versionados: describen estados intermedios, no el código final.

Distingue tres cosas: **qué se asignó** (esta tabla), **quién implementó qué** (según la evidencia citada más abajo) y **qué existe hoy** (el código).

### Qué se asignó

Las áreas son las del reparto inicial. Los responsables combinan los que ese documento nombra (P1 y P2) con asignaciones que constan después.

| Parte | Área asignada en el reparto inicial | Responsable | Dónde consta el nombre |
| --- | --- | --- | --- |
| P1 | Base de datos, configuración y utilidades compartidas | Felipe Cuadros | Reparto, traspaso de P1, plan y tareas de F-03 |
| P2 | Autenticación y sesión, y README | Juan Diego Dominguez | Reparto, traspaso de P2, plan y tareas de F-01 |
| P3 | Administración de empleados | Isabella Sandoval | Traspaso de P3; spec, plan y tareas de F-02  |
| P4 | Anuncios: lista, filtros y ficha | Juan Fernando Devia | Confirmación del usuario del repositorio el 2026-11-30  |
| P5 | Favoritos, comparación, creación de anuncios y fotografías | Emmanuel Muñoz | Traspaso de P5; comentarios «P5 (Emmanuel)» en el código  |

El traspaso de P4 titula a esa parte «Módulo de Empleado» porque trata del cierre de sesión de esa pantalla. El área asignada es la de la tabla.

La tabla no prueba quién escribió cada archivo ni qué se llegó a implementar. El traspaso de P2 encargó además a P3 y a P4 una tarea de integración: conectar el cierre de sesión en `admin_screen.dart` y `employee_screen.dart`. Eso no cambia sus áreas; la de P4 sigue siendo anuncios.

### Quién implementó qué

No hay un registro completo de autoría por archivo. Estos son los cruces respecto de la asignación que conviene conocer, con su fuente:

- Según el plan de F-06 (sección 6), el traspaso de P5 y comentarios del código, P5 hizo la migración mínima de anuncios a Supabase en archivos asignados a P4.
- El cierre de sesión de `employee_screen.dart` está en el commit `3892d16` (rama `parte4`), con autor de Git «Duvias». El traspaso de P4 describe ese cambio, sin nombrar a una persona.

Relacionar un autor de Git con un integrante es una **inferencia** a partir de los datos del commit. La confirmación de quién tenía P4 no prueba quién escribió un cambio concreto. No presentes una autoría inferida como un hecho.

### Qué existe hoy

Lo determina el código, descrito en las demás secciones de este archivo. No todo lo asignado está: faltan los filtros (área de P4) y la ficha está incompleta (P4); la creación de anuncios (P5) se retiró por AD-06 y la aplicación no sube fotos, solo las muestra. Las siglas indican a qué área pertenece cada punto, no quién causó la diferencia.

Además:

- **La arquitectura no se divide por partes:** es la que describe [Arquitectura](#arquitectura). `EmployeeScreen` y `AdminScreen` se llaman así por el rol de usuario al que atienden.
- Los números F-01 a F-06 identifican specs, no partes.

## Tecnologías

Flutter y Dart (verificado con Flutter 3.50.0 / Dart 3.14.0), Material, `supabase_flutter` 2.18.3, `flutter_dotenv` 6.0.2; en desarrollo, `supabase`, `flutter_lints` y `flutter_test`. `shared_preferences` está declarado, pero `lib/` no lo importa (las pruebas sí lo usan para simular el almacenamiento). La sesión la persiste el SDK.

Plataformas: `web/` y `windows/`. No hay `android/` ni `ios/`, aunque la spine menciona Android.

## Arquitectura

Rutas relativas a `Prototipo_Vehiculos_V2/automarket_v2/`.

**Entrada:** `lib/main.dart` → `SupabaseCliente.inicializar()` (carga `.env`) → `AutoMarketApp` → `home: AppGate`.

**Flujo:** `screens` (estado del módulo) → `pages` (vistas) → `widgets`; los datos pasan por `services` → Supabase. No hay servidor propio, paquete de estado ni rutas con nombre: se usa `setState`, *streams* y *singletons* con `factory`.

**Navegación:**

- `AppGate` cambia su hijo según la sesión, sin abrir rutas. Debe seguir siendo la primera ruta. Al perder la sesión, cierra diálogos y rutas y limpia los *SnackBar*.
- **No navegues a mano a `LoginScreen`** ni a los módulos. Cerrar sesión es llamar a `AuthService().cerrarSesion()`, capturar `ErrorAutenticacion` y dejar que `AppGate` reaccione. Hacerlo con `pushReplacement` dejaba la sesión viva.
- `EmployeeScreen` alterna `lista`, `detalle` y `fotos` (`MainFlowView`) y las pestañas Explorar y Favoritos. `VehicleListPage` muestra la comparación en su propio lugar.
- `AdminScreen` tiene «Gestión Empleados» y «Galería de Widgets» (`GalleryPage`, catálogo de componentes; no es la galería de fotos).
- Las *pages* avisan con *callbacks* (`onBack`, `onSelectVehicle`, etc.).

### Estructura

| Ruta | Contenido |
| --- | --- |
| `lib/core/` | `Entorno`, `SupabaseCliente`, `mensajeDeError()` |
| `lib/screens/` | `app_gate` (`AppGate`, `GuardiaRol`), `login_screen`, `employee_screen`, `admin_screen` |
| `lib/pages/` | `login`, `vehicle_list`, `vehicle_detail`, `vehicle_photos`, `vehicle_comparison`, `favorites`, `worker_list`, `gallery` |
| `lib/services/` | Ver tabla siguiente |
| `lib/models/` | `VehiculoAnuncio`, `Trabajador`, `Usuario`, `FavoritoAnuncio`, `Favorito` (heredado) |
| `lib/widgets/` | Componentes `App*`, `VehicleCard`, `WorkerCard`, `VehicleSpecTile`; `widgets.dart` los exporta |
| `test/` | `auth/`, `vehiculos/`, `favoritos/`, `comparison/`, `fotos/`, `widget_test.dart` |
| `tool/` | `importar_anuncios.dart` y `anuncios_ejemplo.json` |
| `../../supabase/` | `schema.sql`, `policies.sql`, `storage.sql`, `seed.sql` |

| Servicio | Responsabilidad | Para pruebas |
| --- | --- | --- |
| `AuthService` | Sesión, rol y cierre | `AuthBackend`, `conBackend` |
| `VehiculosService` | Leer `anuncios` (`obtenerVehiculos`, `obtenerPorId`) | `VehiculosBackend`, `conBackend` |
| `FavoritosService` | `obtenerIds()`, `alternar(anuncioId)` sobre `favoritos` | `FavoritosBackend`, `conBackend` |
| `FotosService` | Leer `anuncio_fotos` y armar URLs | `FotosBackend`, `conBackend` |
| `TrabajadoresService` | `listar`, `crear`, `editar`, `cambiarEstado` | Sin interfaz inyectable ni pruebas propias |
| `StorageService` | `urlPublica` (en uso); `subirFoto` y `eliminarFoto` sin uso en pantallas | — |

## Contratos y comportamientos que no se deben romper

### Sesión

- Solo hay acceso si la fila de `usuarios` existe, su `id` coincide con el de Auth, `activo` es `true` y `rol` es exactamente `empleado` o `administrador`.
- `AuthService` ejecuta sus operaciones de a una; un cierre pedido durante un inicio o una restauración impide conceder acceso. No metas `await` entre las comprobaciones de vigencia y `_publicar`.
- Escucha el cierre que haga el SDK por fuera (`sesionTerminada`) y retira el acceso.
- Si no se puede verificar la sesión (por ejemplo, sin conexión), no da acceso, pero conserva la sesión para reintentar.
- Valida la fila **antes** de `Usuario.fromMap`, que asume empleado activo si faltan `rol` o `activo`.

### Anuncios

- `VehiculoAnuncio.fromMap` **no inventa datos**. Los textos ausentes se leen como «No disponible»; `precio`, `kilometraje` y `ano` quedan nulos y se muestran con `precioFormateado`, `kilometrajeFormateado` y `anoTexto`. Para saber si hay valor existen `tieneMarca`, `tieneLinea`, `tieneCiudad`, `tieneColor` y `tieneDescripcion`.
- `publicador` es el **tipo** (`Particular`/`Concesionario`); el nombre es `publicadorNombre`.
- **La interfaz solo lee anuncios** (AD-06). «Publicar Vehículo» se retiró a propósito. El SQL todavía permite escribir y el script de `tool/` lo usa. `docs/modelo.md` aún dice que la app crea anuncios: está desactualizado.

### Favoritos y comparación

- Los favoritos van solo por `FavoritosService`; no vuelvas a guardarlos localmente. Conserva las firmas `obtenerIds()` y `alternar()`. La interfaz cambia solo si la operación termina bien. La memoria de ids se descarta al consultar con otra cuenta.
- La comparación admite de 2 a 4. La selección vive en el estado de `VehicleListPage` y se pierde al desmontarla (abrir una ficha o cambiar de pestaña).

### Cuentas

- Los campos de `Trabajador` corresponden a las columnas de `usuarios`; el rol va en minúscula.
- `TrabajadoresService.crear()` usa un **`SupabaseClient` aislado** con flujo `implicit` y sin refresco automático. No lo reemplaces por el cliente compartido: la sesión de la cuenta nueva sustituiría la del administrador. La fila se inserta después con el cliente compartido.
- Si falla ese `insert`, queda una cuenta de Auth sin perfil que la aplicación no puede borrar.

### Datos y errores

- Solo los servicios (y `core/`) usan Supabase (AD-02). Las pantallas pueden importar `mensajeDeError()`.
- No muestres excepciones crudas. Usa los errores tipados de cada servicio o `mensajeDeError()`, y `AppLoading` / `AppErrorView`.
- Comprueba `mounted` después de cada `await` antes de usar el estado o el contexto.
- Columnas y tablas se escriben a mano en los servicios, modelos y el script: un cambio de esquema exige revisar `supabase/`, esos archivos, las pruebas y `docs/modelo.md`.

### Código heredado

`models/favorito.dart` y `Usuario.usuariosSimulados` vienen del prototipo; la aplicación no usa esos datos simulados. `Favorito` sigue exportado y usado en `test/widget_test.dart`. No lo confundas con `FavoritoAnuncio` ni lo borres sin que te lo pidan. `VehiculoAnuncio.idVendedor` no existe en la tabla.

## Reglas para Claude Code

**Antes de cambiar**

- Revisa `git status` y la rama. Puede haber archivos sin versionar del usuario: no los toques.
- Lee el código relacionado, sus llamadores y sus pruebas antes de editar o reemplazar algo.
- Busca el servicio, modelo o widget existente antes de crear otro.

**Al cambiar**

- Haz solo lo pedido. Sin *refactors* masivos no solicitados.
- Respeta interfaces, contratos y arquitectura. No elimines funcionalidades existentes.
- No inventes APIs, tablas, columnas, roles, comandos ni datos.
- No agregues, quites ni actualices paquetes o servicios sin preguntar. No toques configuración sin necesidad.
- No modifiques trabajo ajeno sin autorización. Si el usuario trabaja una parte concreta y la tarea toca archivos que el reparto inicial asignó a otra, dilo antes. Esas asignaciones son una referencia histórica: confirma con el usuario quién responde hoy por esos archivos.
- No cambies SQL o políticas sin explicar las consecuencias (por ejemplo, el efecto sobre la creación de cuentas, la importación y las fotos). Editar un archivo SQL no cambia el proyecto desplegado, y ejecutar SQL allí requiere autorización.
- No ejecutes contra el Supabase real nada que escriba (script de importación, SQL, alta de cuentas) sin autorización expresa.

**Antes de terminar**

- Ejecuta las pruebas pertinentes y, cuando sea viable, la suite completa y el análisis. Compila para web si el cambio puede afectarlo.
- No debilites, omitas ni borres pruebas solo para que pasen.
- Revisa `git diff`, `git diff --check` y `git status`.
- Explica qué archivos cambiaste. Reporta con exactitud errores, limitaciones y lo que no pudiste ejecutar. No des por probado contra Supabase real lo que solo pasó con un *backend* simulado.
- Si cambias el comportamiento, la arquitectura o los comandos, actualiza `README.md` y este archivo.

## Git

Lo observado en el historial:

- Remoto en GitHub. `dev` es la rama de integración y tiene la versión final. `main` es la rama por defecto y, al 2026-11-30, está atrás de `dev`.
- El trabajo se hizo en ramas propias (`feature/...`, `parte4`, `parte5`) y se integró a `dev` con *merge* y, en parte, con *pull requests*. También hay un *pull request* inicial anterior.
- Mensajes en español, en su mayoría con prefijos tipo *Conventional Commits* (`feat:`, `fix(auth):`, `docs:`). No es uniforme en todo el historial.

Reglas:

- **No hagas commit, push, merge, PR ni crees ramas** si el usuario no lo pide.
- No trabajes ni hagas commit directamente en `main`. Para cambios nuevos, parte de `dev`, en una rama propia, y propone integrarlos allí. Llevar `dev` a `main` es decisión del equipo.
- No reescribas historial compartido ni resuelvas conflictos descartando trabajo ajeno sin preguntar.
- Incluye en el commit solo los archivos de la tarea.

**No incluir en commits:**

- `.env`, secretos ni credenciales.
- Las carpetas `.vscode/` (raíz y aplicación).
- Los cambios que Flutter genera solo en `windows/flutter/generated_plugin_registrant.cc`, `generated_plugin_registrant.h` y `generated_plugins.cmake`, salvo que sean el objetivo.
- Cambios accidentales en `pubspec.lock`. Si cambias dependencias a propósito, revisa ese cambio y versiónalo.
- Archivos sin versionar que no pertenezcan a la tarea.
- **Los documentos de reparto, traspaso y sustentación** (`.pdf` o `.docx`), aunque estén en la raíz. Según el traspaso de P2 y su propio aviso, **el de P1 contiene configuración real y contraseñas**, y el repositorio es público. No uses `git add .` ni `git add -A`, y no copies datos de esos archivos a ningún archivo versionado.

## Ejecución y pruebas

Desde `Prototipo_Vehiculos_V2/automarket_v2/`. Debe existir `.env` (el *asset* está declarado); si falta, créalo copiando `.env.example`. Nunca sobrescribas uno existente.

```bash
flutter pub get
flutter test --no-pub
flutter analyze --no-pub
flutter build web --no-pub
flutter run -d chrome
flutter run -d web-server --web-port 5000
flutter run -d windows
```

Estado el 2026-11-30 con Flutter 3.50.0:

| Comando | Resultado |
| --- | --- |
| `flutter test --no-pub` | 188 pasan, ninguna omitida |
| `flutter analyze --no-pub` | 34 `info` (APIs obsoletas, incluidos `anonKey` y el *import* de Material, y un `const`), 0 errores y advertencias. Sale con código distinto de cero; `--no-fatal-infos` no trata los `info` como fallo |
| `flutter build web --no-pub` | Compila |
| `flutter pub get --enforce-lockfile` | Falla: resolver con esta versión cambiaría `pubspec.lock` |
| `flutter build windows --no-pub` | No verificado: faltaba el Modo de desarrollador de Windows |

- `--no-pub` evita que el comando resuelva dependencias; requiere un `flutter pub get` previo en el equipo. `flutter pub get` puede modificar `pubspec.lock`: revisa `git status` después.
- No corrijas los avisos obsoletos como parte de otra tarea.
- Las pruebas simulan Supabase y no validan el proyecto real ni las políticas.
- Sin pruebas propias: `TrabajadoresService`, `StorageService`, `FavoritesPage`, el script de importación y las implementaciones de Supabase de anuncios, favoritos y fotos. Si los cambias, agrega pruebas o di cómo verificaste.
- `test/auth/cierre_desde_pantallas_test.dart` usa las pantallas y el SDK reales con un servidor HTTP simulado. Si una pantalla agrega una consulta al abrirse, revisa sus rutas.
- Importación (escribe en el proyecto de `.env`): `dart run tool/importar_anuncios.dart <archivo.json> <correo> <contraseña>`. El *upsert* deja nulos los campos ausentes del archivo.

## Seguridad

### Secretos

- La configuración es `.env` con `SUPABASE_URL` y `SUPABASE_PUBLISHABLE_KEY`. Plantilla: `.env.example`.
- No imprimas ni copies los valores de `.env`, y no lo modifiques sin que te lo pidan.
- `.env` se empaqueta en la aplicación: **nunca** pongas allí ni en el código la *secret key* o `service_role`. No escribas credenciales en código, pruebas o documentos.

### Frontend y backend

- `AppGate`, `GuardiaRol`, los botones deshabilitados y las validaciones de formulario **solo controlan la interfaz**. No son seguridad.
- El control real son las políticas de Supabase y la configuración de Auth.

### Estado según el SQL del repositorio

El proyecto desplegado no se ha auditado.

- RLS activa en las cuatro tablas. La spine la daba por diferida; se activó después.
- `usuarios`: toda cuenta autenticada lee todas las filas; solo un administrador activo (`es_administrador()`, `security definer`) crea y edita. Sin política de borrado.
- `favoritos`: cada cuenta lee, crea y borra solo los suyos.
- `anuncios`: toda cuenta autenticada lee, crea, edita y borra.
- `anuncio_fotos`: toda cuenta autenticada lee, crea y borra.
- Bucket `anuncios-fotos`: lectura pública; toda cuenta autenticada sube, reemplaza y borra.

### Limitaciones conocidas

- Las políticas de anuncios, fotos y Storage no miran rol ni `activo`. La creación de cuentas desde la app necesita el registro por correo habilitado, así que una cuenta autorregistrada tendría esos permisos y podría leer los datos de `usuarios`, aunque la interfaz la rechace. Resolverlo exige decidir juntos políticas, registro y alta de cuentas (por ejemplo, en un componente de servidor); no está decidido.
- La confirmación de correo del proyecto real tiene registros contradictorios en `docs/tasks/F-02-empleados.md` (T-01 la da por desactivada; las notas de verificación, por activada). Confírmalo antes de asumirlo.
- Una desactivación no afecta una sesión ya abierta.
- El mínimo de 8 caracteres se valida en la aplicación; la configuración de Auth no está en el repositorio.
- El administrador puede cambiar su propio rol desde el formulario y, si es el único, perder el acceso al módulo.
- No hay límite de tiempo propio para las peticiones ni cierre por inactividad.
- Se guarda `publicador_nombre` aunque la ficha no lo muestra (ver RNF-13). Antes de usar datos reales, revisa la protección de datos personales.

## Convenciones

- Interfaz y mensajes en **español (Colombia)**; precios en **COP** y kilometraje en **km**, con la unidad visible.
- Un atributo sin valor se guarda como nulo y se muestra «No disponible», nunca 0 ni un valor supuesto.
- Distingue el **precio publicado**; no hay estimaciones.
- No hay registro libre desde la interfaz: las cuentas las crea el administrador.
- Cada anuncio conserva portal, identificador y fecha de obtención; al obtenerlo de nuevo se actualiza, no se repite.
- Mantén separadas y probables por separado la obtención de anuncios, los datos, los servicios y las pantallas.

## Documentos

- Los identificadores (O-, RF-, RNF-, AD-, F-, CA-, T-) no se renumeran ni se reusan.
- Al cambiar un documento versionado de `docs/`, sube su versión y anótalo en *Historial*.
- Requisitos y specs no nombran tecnología; lo desconocido va en *Preguntas abiertas*.
- Los perfiles y funciones son una propuesta sin pruebas con usuarios: no los presentes como hallazgos.
- Antes de implementar la obtención desde un portal, confirma portal, método de acceso, términos de uso y qué datos del publicador se pueden guardar y mostrar. Mercado Libre Colombia es solo una propuesta del PRD; los datos del *seed* son de prueba.
- Los datos bibliográficos de la propuesta original (un `.docx` que no está en el repositorio: Putrama y Martinek 2024, Sun y Shen 2022, Fayyaz et al. 2025, Cui et al. 2022, Domínguez et al. 2024) deben verificarse en las fuentes originales antes de una entrega académica; no completes DOI, revista ni páginas.
- Siguen abiertas, entre otras: la obtención automática y su portal, cómo crear cuentas sin dejar el registro abierto, el endurecimiento de las políticas y el tratamiento de anuncios retirados. Pregúntalas, no las inventes.
