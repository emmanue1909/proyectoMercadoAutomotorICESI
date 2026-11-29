---
documento: plan
spec: F-02
titulo: Plan de implementación · Administración de empleados
version: 0.1.0
fecha: 2026-11-29
estado: borrador
requisitos: [RF-19, RF-20, RF-21, RF-25]
responsable: Isabella Sandoval  (P3)
basado_en: [F-02 0.2.0, architectural_spine 0.1.1, reparto-trabajo, traspaso P1, traspaso P2]
---

# Plan F-02 · Administración de empleados

Spec: [F-02](../specs/F-02-gestion-empleados.md). Tareas: [`docs/tasks/F-02-empleados.md`](../tasks/F-02-empleados.md).

## Alcance

El módulo del administrador lista, crea, edita y desactiva cuentas de empleados
contra Supabase (RF-19, RF-20, RF-21). Incluye el cierre real de sesión en la
pantalla del administrador, que hoy solo navega al login y deja la sesión viva.

No cubre el login ni la restauración de sesión (F-01, de P2), ni el bloqueo del
módulo por rol, que ya hace `GuardiaRol` de P2 (RF-25). Tampoco cubre borrar
cuentas: una cuenta se desactiva, no se elimina.

## Enfoque técnico

### Dónde viven los datos

La tabla `usuarios` ya existe en `supabase/schema.sql` con el `uuid` de Auth como
llave primaria (AD-03) y las columnas `nombre`, `correo`, `rol`, `telefono`,
`sucursal` y `activo`. El módulo trabaja contra esa tabla. Se retira
`shared_preferences` de `TrabajadoresService`, junto con los dos trabajadores de
ejemplo que traía el prototipo.

Las políticas de `supabase/policies.sql` ya dejan el reparto como se necesita:
cualquier sesión lee `usuarios`, y solo `es_administrador()` inserta y actualiza.
No hay política de borrado, a propósito.

Del modelo del prototipo salen `cedula` y `fechaIngreso`: la tabla no tiene esas
columnas y el contrato del equipo no se cambia sin avisar.

### Crear la cuenta sin perder la sesión del administrador

Crear un empleado son dos escrituras: la cuenta en Auth y su fila en `usuarios`
con el mismo `uuid`.

La clave secreta no puede ir en la aplicación, así que no se usa la API de
administración de Auth. La cuenta se crea con `signUp`, pero no con el cliente
compartido: si se usara ese, el SDK adoptaría la sesión de la cuenta nueva y el
administrador quedaría operando con los permisos del empleado. Es el riesgo que
anotó P2 y que el plan de F-01 ya pedía evitar (D-2).

En su lugar, `TrabajadoresService` levanta un `SupabaseClient` aparte solo para
esa llamada, con `AuthFlowType.implicit` y sin refresco automático, y lo descarta
al terminar. Ese cliente guarda la sesión únicamente en memoria: la persistencia
en disco la agrega `supabase_flutter` sobre el cliente que inicializa
`main.dart`. Así la sesión del administrador no se toca.

El flujo `implicit` es necesario, no una preferencia: con el flujo `pkce`, que es
el que traen los clientes por defecto, `signUp` con correo exige un
almacenamiento para el verificador y falla en modo depuración si no se entrega.

La fila de `usuarios` se inserta después con el cliente compartido, es decir con
la sesión del administrador, porque la política `usuarios_crear` exige
`es_administrador()`.

Consecuencia: el registro por correo tiene que seguir habilitado en el proyecto,
y la confirmación de correo desactivada para que el empleado pueda entrar de
inmediato (CA-2). Queda como limitación conocida del MVP: alguien con la
publishable key puede registrarse por su cuenta, aunque sin fila en `usuarios`
la aplicación le niega el acceso.

### Editar y desactivar

Editar actualiza `nombre`, `telefono`, `sucursal` y `rol` con el cliente
compartido. El correo queda de solo lectura, porque cambiarlo exige cambiarlo
también en Auth y eso necesita la clave secreta (A3).

Desactivar y volver a activar es `activo = false` o `true` sobre la fila. El
administrador no puede desactivar su propia cuenta, para que no se quede sin
acceso (CA-10).

### Errores y estados

Los servicios lanzan la excepción y la pantalla la traduce con `mensajeDeError`
de P1, mostrándola con `AppErrorView`, y usa `AppLoading` mientras carga. Nunca
se muestra la excepción cruda. El error más probable es el 42501 de las
políticas, que llega como «No tienes permiso para hacer esto con tu cuenta».

### Cierre de sesión

`onLogout` llama a `AuthService().cerrarSesion()` y no navega: `AppGate` muestra
el login cuando cambia el estado de la sesión. Si el cierre falla, se avisa y el
administrador sigue dentro. Con este cambio y el equivalente de P4 se puede
activar `test/auth/cierre_desde_pantallas_test.dart` (T-F01-11).

## Componentes afectados

| Archivo | Cambio |
| --- | --- |
| `lib/models/trabajador.dart` | Se ajusta a las columnas de `usuarios`: salen `cedula` y `fechaIngreso`, entra `activo` |
| `lib/services/trabajadores_service.dart` | Se reescribe contra Supabase: `listar`, `crear`, `editar`, `cambiarEstado` |
| `lib/screens/admin_screen.dart` | Lista desde el servicio, estados de carga y error, modales de crear y editar, activar/desactivar y cierre de sesión real |
| `lib/pages/worker_list_page.dart` | Estado de la cuenta, acciones de editar y activar/desactivar, lista vacía según la spec |
| `lib/widgets/cards/worker_card.dart` | Muestra correo, teléfono, sede, rol y estado; ya no cédula |
| `docs/specs/F-02-gestion-empleados.md` | Se ajusta a lo implementado (0.2.0) |

`pubspec.yaml` no se toca: `SupabaseClient` y `AuthFlowType` llegan por el
`export` que hace `supabase_flutter`.

## Riesgos

- Que la confirmación de correo quede activada en el proyecto, que administra P1:
  la cuenta se crea pero el empleado no puede entrar y CA-2 falla. El servicio lo
  detecta —`signUp` devuelve la cuenta sin sesión— y la pantalla lo informa en
  lugar de dar la creación por completa (A6).
- Cuenta en Auth sin fila en `usuarios`: si `signUp` funciona y la inserción
  falla, queda una cuenta que autentica pero no accede, y no se puede borrar sin
  la clave secreta. El servicio revisa el correo antes de crear y avisa con
  claridad si ocurre.
- `lib/pages/gallery_page.dart` es de P5 y la segunda pestaña del administrador
  lo usa. Si P5 lo convierte en la galería de fotos de un anuncio, hay que
  ajustar esa pestaña.
- `admin_screen.dart` es solo de P3. El cierre de sesión de P4 va en
  `employee_screen.dart`, no aquí.

## Historial

- 0.1.0 · 2026-11-29 · Primera versión.