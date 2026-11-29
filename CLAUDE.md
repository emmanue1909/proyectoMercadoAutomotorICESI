# CLAUDE.md

Guía para Claude Code en este repositorio. Fuente: los documentos de `docs/`. La propuesta original (`Statement_y_solucion_enfoque_usuario_experiencia (1).docx`) no está en el repositorio. El alcance del MVP lo fija `docs/prd.md`; si este archivo y los documentos difieren, prevalecen los documentos y se avisa al usuario.

## Qué es la app

**Plataforma inteligente para el análisis del mercado automotor colombiano** (proyecto de seminario).

Plataforma web que integra anuncios de vehículos y motocicletas de portales colombianos de compraventa (Mercado Libre, TuCarro, VendeTuNave, MotoYa y otros), los unifica bajo una estructura común y facilita su consulta. El problema: la información está dispersa en varios portales, con estructuras distintas y datos faltantes o duplicados, y tener muchos anuncios no equivale a tener información útil para decidir.

**MVP (primera versión, entrega el 30 de noviembre de 2026, equipo de 5):**

- Dos perfiles: **empleado** (usuario principal: busca, filtra, ve fichas y compara anuncios; prioridad en celular) y **administrador** (crea y gestiona cuentas de empleados; no gestiona portales, extracciones ni modelos).
- Obtención automática de anuncios de **un solo portal externo** (propuesto: Mercado Libre Colombia, sujeto a una prueba técnica de acceso, campos y condiciones de uso).
- Búsqueda y filtros, ficha del anuncio (con precio publicado y datos del publicador), comparación de 2 a 4 anuncios, inicio de sesión.
- **Fuera del MVP:** modelos de machine learning, estimación de precios, precios de referencia y tendencias, histórico de precios, varios portales a la vez.
- Perfiles futuros (no del MVP): comprador, vendedor, comerciante y analista.

## Estado actual del repositorio

Actualizado el 2026-11-29.

- Repositorio git. F-01 se trabaja en `feature/p2-auth`, que ya integró `dev` (base de datos y configuración de P1).
- App Flutter en `Prototipo_Vehiculos_V2/automarket_v2/`. Usa `supabase_flutter` y `flutter_dotenv`; el SQL está en `supabase/`. Anuncios, favoritos y trabajadores aún se guardan localmente con `shared_preferences`.
- La configuración se lee de `.env` (ignorado por git; plantilla en `.env.example`). Solo va la publishable key. El `.env` se empaqueta con la app.
- Hay plataformas `web/` y `windows/`; no hay `android/`.
- Comandos, desde la carpeta de la app: `flutter test`, `flutter analyze --no-pub`, `flutter build web`.
- El stack está en `docs/architectural_spine.md` (`borrador`): no agregues paquetes ni servicios sin preguntar.
- Actualiza este archivo cuando se tomen decisiones técnicas o cambie el código.

**No incluir en commits:** las carpetas `.vscode/` (raíz y app) ni los cambios que Flutter genera solo en `windows/flutter/generated_plugin_registrant.cc`, `generated_plugin_registrant.h` y `generated_plugins.cmake` (`pub get`, `test` o `analyze` pueden tocarlos, salvo que el cambio sea el objetivo). Nunca `.env`. En `pubspec.lock`, no incluyas cambios accidentales generados por comandos o pruebas, ni modificaciones ajenas a la tarea. Si agregas, eliminas o actualizas dependencias a propósito, revisa el cambio en `pubspec.lock` y versiónalo cuando corresponda; no lo descartes automáticamente si hace parte de ese cambio.

## F-01 · Autenticación y sesión (P2)

**F-01 no está completada:** faltan el cierre de sesión en dos pantallas y la validación final contra Supabase real. El detalle por tarea está en `docs/tasks/F-01-sesion.md`; el plan, en `docs/plans/F-01-sesion.md` (0.1.0, sin actualizar).

### Integración con Supabase

- `SupabaseAuthBackend` (en `services/auth_service.dart`) es el backend por defecto: login con correo y contraseña, lectura de la fila de `usuarios` por el `uuid` de Auth, sesión guardada (renueva la vencida), cierre y errores tipados. `FakeAuthBackend` es solo de pruebas.
- Solo hay acceso si la fila existe, el `id` coincide, `activo` es verdadero y `rol` es `empleado` o `administrador`.
- `main.dart` inicializa Supabase (P1) y usa `AppGate` como `home`. En el commit `562b5da` (`feat: AppGate como pantalla inicial`, identificado como CM en `docs/tasks/F-01-sesion.md`), en `main.dart` también se reemplazó el `import` de `screens/login_screen.dart` por el de `screens/app_gate.dart`; falta avisar a P1.

### Cambios de sesión del SDK

- `AuthService` escucha `sesionTerminada` (evento `signedOut` sin sesión actual). Aunque el cierre no pase por él, retira usuario y rol, y `AppGate` cierra rutas y diálogos y muestra el login.
- Si la sesión termina mientras se valida la cuenta, no concede acceso.
- No detecta que una cuenta se desactive en la tabla mientras la sesión sigue abierta. No hay límite de tiempo propio para las peticiones.

### Bug de cierre de sesión (pendiente de P3 y P4)

- En `employee_screen.dart` (P4) y `admin_screen.dart` (P3), «Cerrar Sesión» solo hace `pushReplacement` a `LoginScreen`: **no cierra la sesión**. Al volver a cargar la app (Atrás y Adelante, o recargar después), `AppGate` restaura la sesión, que sigue válida.
- **Pendiente:** en ambas, `onLogout` debe llamar a `await AuthService().cerrarSesion()` sin navegar, capturar `ErrorAutenticacion` y quitar el `import` de `login_screen.dart`. El cambio propuesto está en las notas de T-F01-11. No edites esas pantallas sin autorización.
- `test/auth/cierre_desde_pantallas_test.dart` reproduce el bug y está omitida. Se activa con `--dart-define=CIERRE_INTEGRADO=true`; al integrar la corrección, quitar el `skip`.

### Pruebas (2026-11-28)

| Entorno | Qué se probó | Resultado |
| --- | --- | --- |
| Repositorio, sin Supabase real | `flutter test` | 128 pasan, 1 omitida (`test/auth`: 123 y 1) |
| Repositorio | `flutter analyze --no-pub` | 0 errores y advertencias; 29 avisos `info` de APIs obsoletas |
| Repositorio | Reproducción activada | Falla: el empleado sigue autenticado |
| Copia temporal con la corrección | Suite con la reproducción activada y compilación web | 129 pasan; compila |
| Copia con **servidor Supabase falso**, Chromium de Playwright | Bug reproducido sin la corrección; con ella: cierre, Adelante, recarga y segunda pestaña, como empleado | Con la corrección no se recupera el acceso |
| **Supabase real** (prueba manual reportada por P2) | Login de empleado y bug de cierre | El login funcionó; el cierre falló |

El asistente no probó contra Supabase real. Sin validar allí: administrador y roles de ambas cuentas, credenciales incorrectas, cuenta desactivada, persistencia, cierre corregido y políticas. No se probó en Edge como verificación aparte.

### Riesgos pendientes

- **Políticas RLS** (leídas en `supabase/policies.sql`, no comprobadas en el proyecto real): cualquier cuenta autenticada lee todas las filas de `usuarios` y puede crear, editar y borrar `anuncios`; las de `anuncios` no miran rol ni `activo`.
- **Registro libre:** P1 anotó en `docs/tasks/F-03-tasks.md` que quedó abierto. Si sigue así, una cuenta autorregistrada tendría esos permisos, aunque la app le niegue el acceso.
- **Cuentas desactivadas:** la app las rechaza al iniciar o recuperar la sesión, no con la sesión ya abierta (D-5).
- **Validación de roles:** `AppGate` y `GuardiaRol` solo controlan la interfaz; no protegen el backend. «Publicar Vehículo» solo está protegido por la interfaz y hoy guarda localmente.

## Estructura actual de `lib/`

Rutas relativas a `Prototipo_Vehiculos_V2/automarket_v2/lib/`.

- `main.dart`: inicializa Supabase; `home:` es `AppGate`.
- `core/`: configuración por entorno, cliente de Supabase y traductor de errores (P1).
- `screens/`: `app_gate` (`AppGate`, `GuardiaRol`), `login_screen`, `employee_screen`, `admin_screen`.
- `pages/`: vistas (login, lista, ficha, creación, favoritos, galería y trabajadores).
- `services/`: `auth_service`, `storage_service`, `vehiculos_service`, `trabajadores_service`.
- `models/`: modelos de datos.
- `widgets/`: componentes reutilizables; `widgets.dart` los exporta.

Las pruebas de F-01 están en `test/auth/`; las generales, en `test/widget_test.dart`.

## Documentos

`docs/` contiene el PRD, los requisitos, la spine y las specs:

- `docs/prd.md`: PRD (problema, usuarios, objetivos O-01…O-06, alcance).
- `docs/requisitos.md`: requisitos funcionales (RF) y no funcionales (RNF), cada uno ligado a un objetivo, con prioridad.
- `docs/architectural_spine.md`: spine de arquitectura (invariantes AD-01…AD-09).
- `docs/specs/`: specs funcionales (F-01…F-06), con su `README.md` de índice y el `reporte.md` de la crítica.

También están `docs/modelo.md` (modelo de datos y políticas), `docs/plans/` y `docs/tasks/`.

El PRD, los requisitos, la spine y las specs están en `borrador`. Se hicieron en el orden PRD, requisitos, arquitectura, specs y crítica; las skills `sdd-*` usadas para ello no están en el repositorio. Reglas: los ids no se renumeran ni se reusan; al cambiar un documento se sube su versión y se anota en *Historial*; requisitos y specs no nombran tecnología; lo que no se sepa va en *Preguntas abiertas*.

## Convenciones

- Interfaz y textos en **español (Colombia)**; precios en **COP** y kilometraje en **km**, con la unidad visible.
- Un atributo sin valor se muestra «No disponible», nunca 0 ni un valor supuesto.
- Hay que distinguir siempre el **precio publicado** del anuncio (no hay estimaciones en el MVP).
- No hay registro libre: las cuentas las crea el administrador.
- Cada anuncio conserva su portal de origen, su identificador en el portal y la fecha de obtención; un anuncio obtenido de nuevo se actualiza, no se repite.
- Mantén separadas las capas (obtención de anuncios, datos, servicios de la app, pantallas) y probables por separado.

## Advertencias

- Los perfiles y funciones son una propuesta; no hay pruebas con usuarios. No los presentes como hallazgos.
- Antes de implementar la obtención de anuncios, confirma el portal, el método de acceso y sus términos de uso, y qué datos del publicador se pueden mostrar y guardar (protección de datos personales).
- Quedan abiertas, entre otras: cómo crea el administrador las cuentas sin exponer la secret key, el alcance de la seguridad por filas (la spine la dejaba fuera; P1 la activó, ver `docs/modelo.md`), si hay fotos de perfil y si el MVP incluye motos. Pregúntalas, no las inventes.
- Los datos bibliográficos del docx (Putrama y Martinek 2024, Sun y Shen 2022, Fayyaz et al. 2025, Cui et al. 2022, Domínguez et al. 2024) deben verificarse en las fuentes originales antes de una entrega académica; no completes DOI, revista ni páginas.
