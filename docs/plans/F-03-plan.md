---
documento: plan
spec: F-03
titulo: Plan de implementación · Base de datos, configuración y almacenamiento
version: 0.1.0
fecha: 2026-11-28
estado: borrador
requisitos: [RF-15, RF-17, RF-18, RF-24, RF-26]
responsable: Felipe Cuadros
---

# Plan F-03 · Base de datos, configuración y almacenamiento

## Alcance

Dejar lista la base sobre la que trabajan las demás áreas: el esquema de la base de
datos con sus políticas, datos de prueba, el bucket de fotos, el cliente de Supabase
configurado por entorno, y los dos widgets de estado que reusan todas las pantallas.

No cubre las pantallas ni los servicios de anuncios, sesión, empleados o favoritos:
esos son de P2 a P5.

## Enfoque técnico

### Base de datos

Cuatro tablas (`usuarios`, `anuncios`, `favoritos`, `anuncio_fotos`) según
`docs/modelo.md`. Se escriben como archivos SQL en `supabase/`, versionados en el
repositorio, y se ejecutan en el SQL Editor del proyecto. Se dividen en cuatro
archivos para poder volver a correr uno solo:

- `supabase/schema.sql`: tablas, llaves, restricciones e índices.
- `supabase/policies.sql`: seguridad por filas y políticas.
- `supabase/storage.sql`: bucket `anuncios-fotos` y sus políticas.
- `supabase/seed.sql`: datos de prueba.

La unicidad de (`portal_origen`, `id_portal`) es lo que permite que la importación
haga `upsert` y no duplique anuncios (RF-26).

### Configuración

`supabase_flutter` se inicializa una sola vez al arrancar la app. La URL y la
publishable key se leen de un archivo `.env` local que git ignora; el repositorio solo
lleva `.env.example` con los nombres de las variables (AD-09). Se agrega
`flutter_dotenv` como dependencia y el `.env` se declara como asset.

`lib/core/` queda con tres archivos: la lectura de la configuración, el arranque del
cliente, y el traductor de errores de Supabase a mensajes en español.

### Almacenamiento

`StorageService` con dos métodos, según el contrato del equipo: `subirFoto` recibe el
id del anuncio, los bytes y el nombre del archivo, y devuelve la ruta; `urlPublica`
convierte una ruta en una URL que la interfaz puede mostrar. El bucket es público en
lectura para no tener que firmar cada URL.

### Datos de prueba

Un empleado y un administrador creados en Auth, con su fila en `usuarios` usando el
mismo `uuid`. Unos 30 anuncios realistas, varios con atributos nulos a propósito para
que P4 pueda probar «No disponible» (RF-10) sin inventarse casos.

### Importación de anuncios

Un script en `tool/`, fuera de la app, que lee un archivo de anuncios y los sube con
`upsert` sobre (`portal_origen`, `id_portal`). Cubre la estructura única (RF-17) y el
no duplicar (RF-26). La obtención real desde el portal externo queda fuera del MVP
según el PRD; el script es el punto donde se conectaría.

### Widgets de estado

`AppLoading` y `AppErrorView`, en `lib/widgets/`, exportados desde `widgets.dart`.
Todas las pantallas los usan para los estados de carga y error que pide el enunciado,
en lugar de que cada una resuelva lo suyo.

### Retiro de la IA

`gemini_page` y `ai_estimation_card` salen: la estimación de precios está fuera del
MVP y los datos que muestran son simulados. `employee_screen.dart` los usa, así que el
cambio se acuerda con P4.

## Componentes afectados

| Componente | Cambio |
| --- | --- |
| `supabase/` | nuevo, cuatro archivos SQL |
| `lib/core/` | nuevo: configuración, cliente y errores |
| `lib/services/storage_service.dart` | nuevo |
| `lib/widgets/` | dos widgets nuevos, y un export que se retira |
| `pubspec.yaml` | `supabase_flutter` y `flutter_dotenv` |
| `main.dart` | una línea: inicializar Supabase antes de `runApp` |
| `.env.example` | nuevo |
| `tool/` | nuevo: script de importación |
| `docs/` | este plan, las tareas y el modelo de datos |

## Riesgos

- **Bloqueo al equipo:** nadie prueba contra Supabase hasta que el esquema y el cliente
  estén en `main`. Mitigación: subirlos el primer día, antes que todo lo demás.
- **Choque en `main.dart` y `widgets.dart`:** son compartidos. Mitigación: tocar solo
  las líneas propias (la inicialización y el export) y avisar en el grupo.
- **Los roles del prototipo están capitalizados.** Mitigación: avisar a P2 y P3 antes de
  que escriban la comparación del rol.

## Historial

- 0.1.0 · 2026-11-28 · Primera versión.