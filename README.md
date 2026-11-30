# AutoMarket

Aplicación en Flutter para consultar y comparar anuncios del mercado automotor colombiano, con cuentas de empleado y de administrador sobre Supabase.

Proyecto de seminario (Universidad Icesi). Repositorio: `proyectoMercadoAutomotorICESI`.

> [!IMPORTANT]
> Al 2026-11-30, la versión final está en la rama **`dev`**. La rama por defecto, `main`, es anterior y no la contiene. Después de clonar, cambia a `dev` (ver [Instalación](#instalación)).

## Contenido

- [Descripción](#descripción)
- [Funcionalidades](#funcionalidades)
- [Tecnologías](#tecnologías)
- [Arquitectura](#arquitectura)
- [Estructura del repositorio](#estructura-del-repositorio)
- [Instalación](#instalación)
- [Configuración](#configuración)
- [Ejecución](#ejecución)
- [Pruebas y análisis](#pruebas-y-análisis)
- [Backend y base de datos](#backend-y-base-de-datos)
- [Estado del proyecto](#estado-del-proyecto)
- [Documentación](#documentación)
- [Equipo](#equipo)
- [Licencia](#licencia)

## Descripción

La información sobre vehículos y motocicletas en venta en Colombia está repartida en varios portales, con estructuras distintas y datos incompletos o repetidos. AutoMarket propone reunir esos anuncios bajo una sola estructura para que sea más fácil consultarlos y compararlos.

En esta versión, los anuncios se guardan en Supabase y se cargan con datos de prueba (SQL) o con un script de importación desde un archivo JSON. **La aplicación no se conecta a ningún portal ni obtiene anuncios de forma automática.**

Hay dos perfiles:

- **Empleado:** consulta anuncios, abre su ficha y sus fotos, guarda favoritos y compara.
- **Administrador:** gestiona las cuentas de la plataforma.

## Funcionalidades

La lista sale de revisar el código. Las pruebas automáticas usan servidores o servicios simulados y no cubren todos los módulos (ver [Pruebas y análisis](#pruebas-y-análisis)).

### Usuarios y sesión

- Inicio de sesión con correo y contraseña (Supabase Auth). No hay pantalla de registro.
- La sesión guardada se recupera al abrir la aplicación, y se renueva si está vencida.
- El acceso exige una fila en `usuarios`, activa y con rol `empleado` o `administrador`.
- La interfaz muestra el módulo que corresponde al rol.
- Cierre de sesión en ambos módulos.
- Mensajes para credenciales incorrectas, cuenta desactivada y falta de conexión.

### Anuncios (empleado)

- Lista de anuncios leída de Supabase, con los obtenidos más recientemente primero y el total en pantalla.
- Búsqueda por texto en marca, línea, título, ciudad, tipo de publicador y combustible.
- Filtros estructurados por marca, modelo dependiente, rango de año, rango de precio en COP, rango de kilometraje en km, y ciudad, con chips de filtros activos y opción de limpiarlos (F-04).
- Ficha técnica completa con rótulo formal «Precio publicado» en COP, datos y nombre del publicador, tipo de vehículo, portal de origen, fecha de obtención, especificaciones (km, transmisión, combustible, año, color, descripción) y enlace al anuncio original («Ver anuncio original») (F-05).
- Un dato ausente se muestra como «No disponible».
- Galería de fotos de solo lectura, desde Supabase Storage.

### Favoritos

- Marcar y desmarcar anuncios desde la lista, la ficha o la pestaña de favoritos.
- Se guardan por cuenta en la tabla `favoritos`.

### Comparación

- Selección de 2 a 4 anuncios en la lista de exploración.
- Vista lado a lado con marca, modelo, año, precio publicado, kilometraje, ciudad, tipo de publicador, transmisión, combustible, color y descripción.
- Se puede quitar un anuncio; si quedarían menos de 2, vuelve a la lista.

### Administración de cuentas (administrador)

- Lista de cuentas y búsqueda por nombre, correo, rol o sede.
- Creación de cuentas de empleado o administrador, con contraseña inicial de mínimo 8 caracteres.
- Edición de nombre, teléfono, sede y rol. El correo no se edita.
- Activación y desactivación de cuentas. La interfaz no permite desactivar la propia.

### Herramientas

- Script de importación de anuncios desde JSON, que actualiza por portal e identificador en vez de duplicar.
- «Galería de Widgets», una pestaña del módulo administrativo que muestra los componentes de la interfaz con datos de ejemplo.

### Elementos que son solo visuales

| Elemento en pantalla | Qué hace en realidad |
| --- | --- |
| «Contactar Vendedor» y «Enviar Mensaje» | Muestra «Mensaje de contacto enviado al vendedor.», pero **no envía ni guarda nada** |
| «Explorar (Scraping)», «Scraping Activo», «en tiempo real» | Textos fijos. No hay *scraping*, sincronización ni actualización en tiempo real |
| «Explorador de Anuncios (Tu Carro Ya)» | Texto fijo. No hay integración con ese ni con otro portal |

La aplicación no incluye inteligencia artificial, modelos predictivos ni estimación de precios.

## Tecnologías

| Tecnología | Versión | Uso |
| --- | --- | --- |
| Flutter / Dart | Verificado con Flutter 3.50.0 y Dart 3.14.0. `pubspec.lock` exige Flutter ≥ 3.44.0 y Dart ≥ 3.13.0 | Aplicación (Material) |
| `supabase_flutter` | 2.18.3 | Auth, base de datos y Storage |
| `flutter_dotenv` | 6.0.2 | Lectura del archivo `.env` |
| `supabase` (desarrollo) | 2.16.5 | Script de importación |
| `flutter_lints` (desarrollo) | 2.0.3 | Análisis estático |
| `flutter_test` | Incluido en Flutter | Pruebas |
| Supabase (PostgreSQL) | Servicio externo | Autenticación, datos, políticas por filas y archivos |

Las versiones de los paquetes son las fijadas en `pubspec.lock`. `shared_preferences` y `cupertino_icons` figuran en `pubspec.yaml`; el código de `lib/` no importa `shared_preferences` directamente.

El estado se maneja con `StatefulWidget`, `setState` y *streams*. No se usa un paquete de gestión de estado ni de rutas.

## Arquitectura

No hay un servidor propio: la aplicación habla directamente con Supabase a través de una capa de servicios.

```mermaid
flowchart TD
    main["main.dart"] --> gate["AppGate: decide según sesión y rol"]
    gate --> login["LoginScreen"]
    gate --> emp["EmployeeScreen"]
    gate --> adm["AdminScreen"]

    emp --> vistas["pages: lista, ficha, fotos, favoritos, comparación"]
    adm --> vistasAdm["pages: lista de cuentas, galería de widgets"]

    login --> authS["AuthService"]
    gate --> authS
    emp --> authS
    emp --> vehS["VehiculosService"]
    emp --> favS["FavoritosService"]
    vistas --> favS
    vistas --> vehS
    vistas --> fotS["FotosService"]
    adm --> authS
    adm --> traS["TrabajadoresService"]
    fotS --> stoS["StorageService"]

    authS --> auth[("Supabase Auth")]
    authS --> db[("PostgreSQL con RLS")]
    vehS --> db
    favS --> db
    fotS --> db
    traS --> auth
    traS --> db
    stoS --> storage[("Storage: anuncios-fotos")]

    script["tool/importar_anuncios.dart"] --> auth
    script --> db
```

Puntos principales:

- **Entrada.** `main.dart` carga `.env`, inicializa Supabase y abre `AppGate`.
- **Navegación.** `AppGate` cambia de contenido según la sesión sin abrir rutas. Dentro de cada módulo, las vistas se intercambian con estado local; las rutas de `Navigator` se usan principalmente para diálogos.
- **`screens/` y `pages/`.** Las *screens* guardan el estado de cada módulo y las *pages* son sus vistas. Algunas *pages* (favoritos y fotos) cargan sus propios datos mediante servicios.
- **Servicios.** Autenticación, anuncios, favoritos y fotos separan una interfaz *backend* de su implementación con Supabase, lo que permite sustituirla en las pruebas.
- **Roles.** El control de rol de la interfaz no protege los datos. Esa protección depende de las políticas de Supabase (ver [Seguridad](#seguridad)).

## Estructura del repositorio

```text
.
├── README.md
├── CLAUDE.md                      Guía para trabajar con Claude Code
├── AGENTS.md                      Reglas para agentes sobre el modelo académico (MER)
├── .agents/skills/                Instrucciones para generar el MER
├── docs/                          PRD, requisitos, arquitectura, specs, planes y tareas
├── supabase/                      SQL: esquema, políticas, Storage y datos de prueba
└── Prototipo_Vehiculos_V2/
    └── automarket_v2/             Aplicación Flutter
        ├── lib/
        │   ├── main.dart
        │   ├── core/              Entorno, cliente de Supabase y mensajes de error
        │   ├── models/            Modelos de datos
        │   ├── services/          Acceso a datos y sesión
        │   ├── screens/           Control de acceso y módulos por rol
        │   ├── pages/             Vistas
        │   └── widgets/           Componentes reutilizables
        ├── test/                  Pruebas
        ├── tool/                  Importación de anuncios y archivo de ejemplo
        ├── web/
        ├── windows/
        ├── .env.example
        └── pubspec.yaml
```

La raíz también conserva un video de recorrido (`.mp4`) agregado el 2026-11-08, anterior a la integración con Supabase: no representa la versión actual.

El `README.md` dentro de `automarket_v2/` es la plantilla que genera Flutter; la documentación del proyecto es este archivo.

## Instalación

### Prerrequisitos

- Git.
- Flutter 3.44.0 o posterior (verificado con 3.50.0).
- Para web: Chrome o Edge.
- Para Windows: las herramientas de compilación de escritorio que pide `flutter doctor` y el **Modo de desarrollador** de Windows activado (los *plugins* necesitan enlaces simbólicos).
- Un proyecto de Supabase: el del equipo (pide sus datos a quien lo administra) o uno propio, preparado como indica [Backend y base de datos](#backend-y-base-de-datos).

### Pasos

1. Clona el repositorio y cambia a `dev`:

   ```bash
   git clone https://github.com/emmanue1909/proyectoMercadoAutomotorICESI.git
   cd proyectoMercadoAutomotorICESI
   git switch dev
   ```

2. Entra a la carpeta de la aplicación. **Los comandos de Flutter y Dart se ejecutan desde aquí:**

   ```bash
   cd Prototipo_Vehiculos_V2/automarket_v2
   ```

3. Instala las dependencias:

   ```bash
   flutter pub get
   ```

   Según tu versión de Flutter, este comando puede modificar `pubspec.lock` y los archivos generados de `windows/flutter/`. Si no estás cambiando dependencias a propósito, no incluyas esos cambios en un commit. Con Flutter 3.50.0, `flutter pub get --enforce-lockfile` falla porque el archivo de bloqueo no coincide con esa versión.

4. Crea el archivo `.env` como se explica en [Configuración](#configuración).

5. [Ejecuta](#ejecución) la aplicación.

## Configuración

Crea tu `.env` a partir de la plantilla.

PowerShell:

```powershell
Copy-Item .env.example .env
```

Bash:

```bash
cp .env.example .env
```

| Variable | Valor |
| --- | --- |
| `SUPABASE_URL` | URL del proyecto, con la forma `https://<id-del-proyecto>.supabase.co` |
| `SUPABASE_PUBLISHABLE_KEY` | *Publishable key* del proyecto (`sb_publishable_...`) |

Ambos valores están en Supabase, en *Project Settings → API keys*.

- El archivo debe existir: `pubspec.yaml` lo declara como *asset*.
- Con los valores de ejemplo no hay conexión con un proyecto real.
- `.env` está ignorado por Git. No lo subas.
- **`.env` se empaqueta con la aplicación.** Quien reciba una compilación puede leer su contenido. Pon únicamente la URL y la *publishable key*.
- **Nunca** pongas en la aplicación ni en el repositorio la *secret key* o `service_role`.

## Ejecución

Desde `Prototipo_Vehiculos_V2/automarket_v2/`:

```bash
# Web
flutter run -d chrome
flutter run -d edge

# Web servida en un puerto fijo
flutter run -d web-server --web-port 5000

# Escritorio Windows
flutter run -d windows

# Compilación web (salida en build/web)
flutter build web
```

| Plataforma | Estado |
| --- | --- |
| Web | La compilación se verificó el 2026-11-30 (`flutter build web --no-pub`). El equipo registró pruebas manuales en Chrome |
| Windows | El proyecto incluye la plataforma, pero **su compilación no está verificada**: en el equipo de la revisión faltaba el Modo de desarrollador |
| Android / iOS | El repositorio no incluye esas plataformas |

La interfaz está pensada para pantallas anchas: la barra lateral mide 250 px fijos y no hay un diseño alterno para celular.

## Pruebas y análisis

Desde la carpeta de la aplicación, con un `.env` presente:

```bash
flutter test
flutter analyze
```

Resultados del 2026-11-30 con Flutter 3.50.0, ejecutados con `--no-pub`:

| Verificación | Resultado |
| --- | --- |
| `flutter test --no-pub` | 188 pruebas pasan; ninguna omitida |
| `flutter analyze --no-pub` | 34 avisos de nivel `info`, sin errores ni advertencias: APIs obsoletas y una sugerencia de `const`. `flutter analyze` termina con código distinto de cero cuando hay avisos `info`; con `--no-fatal-infos` no los trata como fallo |
| `flutter build web --no-pub` | Compila |

| Carpeta o archivo en `test/` | Qué cubre |
| --- | --- |
| `auth/` | Servicio de sesión, *backend* de Supabase contra un servidor simulado, login, `AppGate`, restauración y cierre desde ambos módulos |
| `vehiculos/` | Modelo, servicio con *backend* falso y selección para comparar |
| `favoritos/` | Modelo y servicio con *backend* falso |
| `comparison/` | Vista comparativa |
| `fotos/` | Servicio y galería |
| `widget_test.dart` | Modelos, arranque, lista y ficha |

Son pruebas unitarias y de *widgets*; **no usan el proyecto real de Supabase**. No hay pruebas propias de `TrabajadoresService`, `StorageService`, `FavoritesPage`, el script de importación ni las implementaciones de Supabase de anuncios, favoritos y fotos. La pantalla de administración solo se ejercita en la prueba de cierre de sesión. Las políticas SQL no tienen pruebas automáticas.

## Backend y base de datos

El *backend* es Supabase: Auth, PostgreSQL (mediante la API del SDK) y Storage. El modelo está descrito en [`docs/modelo.md`](docs/modelo.md); para el esquema vigente, la referencia es [`supabase/schema.sql`](supabase/schema.sql).

| Tabla | Contenido |
| --- | --- |
| `usuarios` | Perfil, rol y estado de cada cuenta; su `id` es el de Auth |
| `anuncios` | Anuncios, únicos por `portal_origen` e `id_portal` |
| `favoritos` | Relación entre cuenta y anuncio |
| `anuncio_fotos` | Ruta y orden de las fotos de cada anuncio |

Storage usa el bucket `anuncios-fotos`, de **lectura pública**.

### Preparar un proyecto de Supabase propio

No hay migraciones automáticas ni configuración de Supabase CLI: los scripts se ejecutan a mano en el *SQL Editor*.

1. Crea el proyecto.
2. Ejecuta, en este orden:
   1. [`supabase/schema.sql`](supabase/schema.sql): tablas e índices.
   2. [`supabase/policies.sql`](supabase/policies.sql): función `es_administrador()` y seguridad por filas.
   3. [`supabase/storage.sql`](supabase/storage.sql): bucket y sus políticas.
3. En *Authentication → Users*, crea y confirma `empleado@automarket.com` y `admin@automarket.com`, con contraseñas que tú elijas. El repositorio no contiene contraseñas.
4. Ejecuta [`supabase/seed.sql`](supabase/seed.sql): crea las dos filas de `usuarios` y 30 anuncios de prueba, varios con datos ausentes. Son datos ficticios para pruebas, no anuncios obtenidos de un portal.

Para que el administrador pueda **crear cuentas desde la aplicación**, el registro por correo debe estar habilitado en Auth. Si además la confirmación de correo está activada, la cuenta se crea, pero no puede entrar hasta confirmarla. Antes de configurar esto, lee [Seguridad](#seguridad).

### Importar anuncios

```bash
dart run tool/importar_anuncios.dart tool/anuncios_ejemplo.json <correo> <contraseña>
```

- **Escribe en el proyecto configurado en `.env`.** El archivo de ejemplo agrega anuncios y modifica uno de los datos de prueba (`MCO-1001`).
- El archivo es una lista JSON; `portal_origen` e `id_portal` son obligatorios.
- Un anuncio existente se actualiza. **Cada campo que no venga en el archivo queda nulo**, aunque antes tuviera valor.
- La contraseña va como argumento y puede quedar en el historial de la terminal.

### Fotos

La aplicación solo las lee. Para cargarlas desde el panel de Supabase:

1. Sube el archivo al bucket `anuncios-fotos`, por ejemplo como `<id-del-anuncio>/<nombre>`.
2. Crea una fila en `anuncio_fotos` con `anuncio_id`, `storage_path` (la ruta dentro del bucket) y `orden` (sin repetir en el mismo anuncio).

`StorageService` tiene métodos para subir y borrar archivos, pero ninguna pantalla los usa.

### Seguridad

La seguridad por filas está definida en `policies.sql`. Esto es lo que permiten **los archivos del repositorio**; la configuración desplegada puede ser distinta y no se auditó.

| Recurso | Leer | Escribir |
| --- | --- | --- |
| `usuarios` | Cualquier cuenta autenticada | Crear y editar: solo un administrador activo. Sin política de borrado |
| `anuncios` | Cualquier cuenta autenticada | **Cualquier cuenta autenticada** puede crear, editar y borrar |
| `anuncio_fotos` | Cualquier cuenta autenticada | **Cualquier cuenta autenticada** puede crear y borrar |
| `favoritos` | Solo los propios | Crear y borrar, solo los propios |
| Bucket `anuncios-fotos` | Pública | **Cualquier cuenta autenticada** puede subir, reemplazar y borrar |

> [!WARNING]
> **No uses esta configuración con datos reales sin endurecerla.** Salvo en la escritura de `usuarios`, las políticas no revisan el rol ni si la cuenta está activa. La creación de cuentas desde la aplicación requiere el registro por correo habilitado, y la *publishable key* viaja con la aplicación. Con el registro abierto, una cuenta ajena a la plataforma podría obtener los permisos de «cualquier cuenta autenticada», incluida la lectura de nombres, correos y teléfonos de `usuarios`, aunque la interfaz le niegue el acceso.

Otras limitaciones:

- Una cuenta desactivada se rechaza al iniciar o recuperar la sesión; no se la expulsa si ya la tiene abierta.
- El mínimo de 8 caracteres de la contraseña lo valida la aplicación; revisa también la configuración de Auth.
- La interfaz impide al administrador desactivar su cuenta, pero **no cambiar su propio rol**. Si es el único administrador y lo hace, podría quedar sin acceso al módulo.

## Estado del proyecto

Versión de entrega académica (2026-11-30), con el trabajo del equipo integrado en `dev`. Funcionan los flujos descritos en [Funcionalidades](#funcionalidades), con las siguientes diferencias frente al [PRD](docs/prd.md), los [requisitos](docs/requisitos.md) y las [specs](docs/specs/README.md).

| Área | Limitación |
| --- | --- |
| Obtención de anuncios | No es automática ni consulta un portal (RF-15, RNF-07). Hay importación manual desde JSON |
| Búsqueda | Búsqueda por texto y filtros estructurados (marca, modelo, año, precio, kilometraje, ciudad) implementados en el cliente (RF-01 a RF-06) |
| Ficha | Ficha completa con «Precio publicado», publicador, trazabilidad (tipo de vehículo, portal, fecha de obtención) y enlace al anuncio original (RF-07 a RF-11) |
| Comparación | No incluye el tipo de vehículo ni el nombre del publicador. Solo se inicia desde «Explorar»; la selección se pierde al abrir una ficha o cambiar de pestaña |
| Sesión | No hay cierre por inactividad (RNF-12) |
| Cuentas | No se puede cambiar el correo, reiniciar la contraseña ni borrar cuentas desde la aplicación. Si falla el guardado del perfil, puede quedar una cuenta de Auth sin fila en `usuarios` |
| Celular | No hay diseño adaptado a 360 px para los módulos principales (RNF-02) |
| Seguridad | Ver [Seguridad](#seguridad) |

Los requisitos de rendimiento, escala (1.000 anuncios) y la prueba de uso con personas no tienen evidencia de medición en el repositorio.

### Verificación contra Supabase real

Las pruebas automáticas no la sustituyen. Según los registros del equipo en `docs/tasks/` y en los traspasos no versionados (no se repitieron al escribir este README):

- **Registrado:** ejecución del SQL, importación sin duplicados, gestión de cuentas, cierre de sesión del administrador (incluidos Atrás, Adelante y recarga), lista de anuncios, «No disponible», favoritos (se conservan al salir y volver a entrar como empleado), comparación y galería de un anuncio sin fotos.
- **Sin registro claro:** galería con fotos cargadas, aislamiento de favoritos entre cuentas, cierre de sesión del empleado comprobando Atrás, Adelante y recarga contra el proyecto real, e inicio de sesión con una cuenta recién creada desde la aplicación.

## Documentación

| Documento | Contenido |
| --- | --- |
| [`docs/prd.md`](docs/prd.md) | Problema, usuarios, objetivos y alcance |
| [`docs/requisitos.md`](docs/requisitos.md) | Requisitos funcionales y no funcionales |
| [`docs/architectural_spine.md`](docs/architectural_spine.md) | Decisiones de arquitectura (AD-01 a AD-09) |
| [`docs/modelo.md`](docs/modelo.md) | Modelo de datos implementado |
| [`docs/specs/`](docs/specs/README.md) | Specs funcionales F-01 a F-06 |
| `docs/plans/`, `docs/tasks/` | Planes, tareas y evidencia de cada etapa |
| `docs/contexto/`, `docs/mer/` | Contexto académico y modelo entidad-relación. Describen un alcance mayor que la base implementada |

Varios documentos están en borrador y conservan estados de fechas anteriores (tareas pendientes que el código ya resolvió, contadores de avance y de pruebas). Son el registro del proceso: para saber qué hace hoy la aplicación, la referencia es el código.

## Equipo

Integrantes: Emmanuel Muñoz, Felipe Cuadros, Juan Diego Dominguez, Isabella Sandoval y Juan Fernando Devia.

### Reparto inicial y asignaciones posteriores

Esta sección separa lo que se **asignó** de lo que cada persona **implementó**. Lo que **existe hoy** en la aplicación está en [Funcionalidades](#funcionalidades) y [Estado del proyecto](#estado-del-proyecto).

El equipo dividió el trabajo en cinco partes. **Las siglas P1 a P5 identifican esa división; no son roles de usuario ni módulos de la aplicación.**

| Parte | Área asignada en el reparto inicial | Responsable |
| --- | --- | --- |
| P1 | Base de datos, configuración y utilidades compartidas | Felipe Cuadros |
| P2 | Autenticación y sesión, y README | Juan Diego Dominguez |
| P3 | Administración de empleados | Isabella Sandoval |
| P4 | Anuncios: lista, filtros y ficha | Juan Fernando Devia |
| P5 | Favoritos, comparación, creación de anuncios y fotografías | Emmanuel Muñoz |

Las áreas vienen del documento de reparto (`reparto-trabajo.pdf`, no versionado en `dev`). Ese documento nombra a los responsables de P1 y P2 y deja P3 a P5 por asignar; los nombres de P3 y P5 constan en sus documentos de traspaso (no versionados) y en el repositorio. La asignación de P4 se confirmó después, el 2026-11-30.

La tabla muestra asignaciones: no indica qué se llegó a implementar ni quién escribió cada cambio.

### Contribuciones según la evidencia disponible

No es un registro completo de autoría y puede incluir trabajo fuera del área asignada.

| Integrante | Contribución | Evidencia |
| --- | --- | --- |
| Felipe Cuadros | Base de datos, políticas, Storage, configuración de Supabase, utilidades compartidas e importación de anuncios | Plan y tareas de F-03; traspaso de P1 |
| Juan Diego Dominguez | Autenticación, sesión y control de acceso por rol | Plan y tareas de F-01; traspaso de P2 |
| Isabella Sandoval | Administración de cuentas | Spec, plan y tareas de F-02; traspaso de P3 |
| Isabella Sandoval | Primera versión del prototipo | Solo Git (`853303b`); autoría inferida |
| Emmanuel Muñoz | Favoritos, comparación y galería de fotos; migración mínima de la lectura de anuncios a Supabase y selección en la lista, en archivos asignados a P4 | Traspaso de P5; plan y tareas de F-06; comentarios del código |
| Juan Fernando Devia | Búsqueda y filtros estructurados (F-04), ficha técnica completa (F-05), pruebas de anuncios y cierre de sesión en `employee_screen.dart` | Plan y tareas de F-04 y F-05; pruebas en `test/vehiculos/`; Git (`5d88be0`, `3892d16`) |

Los traspasos no están versionados. «Autoría inferida» significa que el autor de Git se relacionó con el integrante por los datos de sus commits; no es una confirmación. Los nombres de los integrantes salen de la lista del repositorio.

## Licencia

El repositorio no incluye un archivo de licencia.
