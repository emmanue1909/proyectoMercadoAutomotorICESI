---
documento: tasks
spec: F-02
plan: docs/plans/F-02-empleados.md
version: 0.1.0
fecha: 2026-11-29
estado: en progreso
responsable: Isabella Sandoval (P3)
---

# Tareas F-02 · Administración de empleados

Estado: `[ ]` pendiente, `[x]` hecha.

## Acuerdos previos

- [x] T-01 · Confirmar con P1 que en el proyecto queda la confirmación de correo desactivada y el registro por correo habilitado, y anotarlo como limitación del MVP. (RF-19)
- [x] T-02 · Escribir el plan y esta lista de tareas, y ajustar la spec F-02 a lo que se va a implementar.

## Modelo y servicio

- [x] T-03 · `lib/models/trabajador.dart`: dejar los campos de la tabla `usuarios` y quitar `cedula` y `fechaIngreso`. (AD-03)
- [x] T-04 · `TrabajadoresService.listar()`: leer `usuarios` desde Supabase, ordenados por nombre. (RF-20)
- [x] T-05 · `TrabajadoresService`: retirar `shared_preferences` y los trabajadores de ejemplo.
- [x] T-06 · `TrabajadoresService.crear()`: cuenta en Auth con un cliente aparte y fila en `usuarios` con el mismo `uuid`. (RF-19, AD-03)
- [x] T-07 · `TrabajadoresService.crear()`: avisar cuando el correo ya tiene cuenta, sin crear nada. (CA-3)
- [x] T-08 · `TrabajadoresService.editar()`: actualizar nombre, teléfono, sede y rol. (RF-21, CA-5)
- [x] T-09 · `TrabajadoresService.cambiarEstado()`: activar y desactivar la cuenta. (RF-21, CA-6)

## Pantalla del administrador

- [x] T-10 · `admin_screen.dart`: cargar la lista desde el servicio con `AppLoading` y `AppErrorView`. (CA-9)
- [x] T-11 · `admin_screen.dart`: modal de crear con contraseña de mínimo 8 caracteres y selección de rol. (CA-1, CA-4)
- [x] T-12 · `admin_screen.dart`: modal de editar con el correo de solo lectura. (CA-5)
- [x] T-13 · `admin_screen.dart`: confirmación para desactivar y para volver a activar, sin borrar. (CA-6)
- [x] T-14 · `admin_screen.dart`: impedir que el administrador desactive su propia cuenta. (CA-10)
- [x] T-15 · `admin_screen.dart`: `onLogout` llama a `AuthService().cerrarSesion()` y no navega. (T-F01-11)
- [x] T-16 · `admin_screen.dart`: comprobar `mounted` después de cada `await`.
- [x] T-17 · `worker_list_page.dart` y `worker_card.dart`: estado de la cuenta, acciones y texto de lista vacía. (CA-8)
- [x] T-18 · Búsqueda por nombre, correo, rol y sede.

## Verificación

- [x] T-19 · `flutter analyze --no-pub` sin errores ni advertencias.
- [x] T-20 · Crear un empleado y comprobar que aparece en la lista como «Activa» al recargar el módulo. (CA-1)
- [X] T-21 · Entrar con la cuenta nueva y llegar a la búsqueda de anuncios. (CA-2, T-F01-12)
- [x] T-22 · Desactivarla y comprobar que al entrar ve «Tu cuenta está desactivada». (CA-6, T-F01-12)
- [x] T-23 · Repetir un correo y probar una contraseña de 6 caracteres, y comprobar los dos avisos. (CA-3, CA-4)
- [x] T-24 · Cerrar sesión como administrador y comprobar con Atrás, Adelante y recarga que no vuelve a entrar. (T-F01-11)
- [x] T-25 · Con el cierre de P4 listo: activar `cierre_desde_pantallas_test.dart`, quitar el `skip` y correr `flutter test`. (T-F01-11)
- [x] T-26 · Entrar como empleado e intentar abrir el módulo de gestión: «No tienes permiso para ver esta sección». (CA-7)

## Cómo se verificó

Pruebas manuales contra el Supabase real, el 29 de noviembre de 2026, en Chrome,
sobre `flutter run -d web-server --web-port 5000`. Se usó un puerto fijo y una
ventana normal, no de incógnito, para que la sesión guardada sea la misma entre
recargas.

| Prueba | Resultado |
| --- | --- |
| La lista carga las cuentas desde `usuarios` | Pasa. Ya no hay datos en memoria ni en `shared_preferences` |
| Crear empleado (CA-1) | Pasa. Queda la cuenta en Auth y su fila en `usuarios` con el mismo uuid |
| Correo repetido (CA-3) | Pasa. Avisa dentro del modal y conserva lo escrito |
| Contraseña de 6 caracteres (CA-4) | Pasa. No se crea nada |
| Editar nombre (CA-5) | Pasa. El correo se muestra fijo y no editable |
| Desactivar y volver a activar (CA-6) | Pasa. La cuenta queda «Desactivada» y sigue en la lista |
| Entrar con una cuenta desactivada | Pasa. El empleado ve «Tu cuenta está desactivada» |
| Desactivar la cuenta propia (CA-10) | Pasa. El botón está deshabilitado |
| Cerrar sesión, con Atrás, Adelante y recarga | Pasa. Se queda en el login en los tres casos |
| Reabrir estando autenticado | Pasa. Entra sin pedir credenciales |
| Empleado y módulo de gestión (CA-7) | Pasa. `GuardiaRol` lo enruta a su propio módulo |

CA-2 con una cuenta recién creada no se verifica en esta entrega. El equipo
decidió dejar activada la confirmación de correo del proyecto, así que las
cuentas que crea el administrador quedan creadas y visibles en la lista pero no
pueden iniciar sesión hasta confirmar el correo, que es el flujo alterno A6 de
la spec. El ciclo de desactivar, intentar entrar y reactivar sí se comprobó, con
la cuenta de empleado del seed.

Comprobaciones automáticas, el mismo día:

- `flutter analyze`: 0 errores y 0 advertencias. Queda 1 *info* por el uso de
  `anonKey` en `lib/core/supabase_cliente.dart`, que es un archivo de P1 y no se
  modificó.
- `flutter test`: 128 pasan y 1 omitida. La omitida es
  `cierre_desde_pantallas_test.dart`, bloqueada hasta que P4 corrija el cierre de
  sesión de su pantalla (T-25).

Comprobación con todo integrado, el 30 de noviembre de 2026, sobre `dev` con las
partes de P4 y P5 ya mezcladas:

- `flutter analyze`: 0 errores y 0 advertencias. Quedan 4 avisos informativos: 1
  en `lib/core/supabase_cliente.dart`, de P1, y 3 en
  `lib/pages/vehicle_list_page.dart`, de P4. Ninguno en archivos de P3.
- `flutter test`: 201 pruebas, todas pasan y ninguna omitida. Con el cierre de
  sesión de P4 ya corregido, `cierre_desde_pantallas_test.dart` quedó activo y en
  verde (T-25, T-F01-11).

## Historial

- 0.1.0 · 2026-11-29 · Primera versión.
- 0.2.0 · 2026-11-30 · Se registra la verificación con las partes integradas, se cierra T-25 y se deja constancia de la decisión del equipo sobre la confirmación de correo.