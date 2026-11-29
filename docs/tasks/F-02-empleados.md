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

- [ ] T-03 · `lib/models/trabajador.dart`: dejar los campos de la tabla `usuarios` y quitar `cedula` y `fechaIngreso`. (AD-03)
- [ ] T-04 · `TrabajadoresService.listar()`: leer `usuarios` desde Supabase, ordenados por nombre. (RF-20)
- [ ] T-05 · `TrabajadoresService`: retirar `shared_preferences` y los trabajadores de ejemplo.
- [ ] T-06 · `TrabajadoresService.crear()`: cuenta en Auth con un cliente aparte y fila en `usuarios` con el mismo `uuid`. (RF-19, AD-03)
- [ ] T-07 · `TrabajadoresService.crear()`: avisar cuando el correo ya tiene cuenta, sin crear nada. (CA-3)
- [ ] T-08 · `TrabajadoresService.editar()`: actualizar nombre, teléfono, sede y rol. (RF-21, CA-5)
- [ ] T-09 · `TrabajadoresService.cambiarEstado()`: activar y desactivar la cuenta. (RF-21, CA-6)

## Pantalla del administrador

- [ ] T-10 · `admin_screen.dart`: cargar la lista desde el servicio con `AppLoading` y `AppErrorView`. (CA-9)
- [ ] T-11 · `admin_screen.dart`: modal de crear con contraseña de mínimo 8 caracteres y selección de rol. (CA-1, CA-4)
- [ ] T-12 · `admin_screen.dart`: modal de editar con el correo de solo lectura. (CA-5)
- [ ] T-13 · `admin_screen.dart`: confirmación para desactivar y para volver a activar, sin borrar. (CA-6)
- [ ] T-14 · `admin_screen.dart`: impedir que el administrador desactive su propia cuenta. (CA-10)
- [ ] T-15 · `admin_screen.dart`: `onLogout` llama a `AuthService().cerrarSesion()` y no navega. (T-F01-11)
- [ ] T-16 · `admin_screen.dart`: comprobar `mounted` después de cada `await`.
- [ ] T-17 · `worker_list_page.dart` y `worker_card.dart`: estado de la cuenta, acciones y texto de lista vacía. (CA-8)
- [ ] T-18 · Búsqueda por nombre, correo, rol y sede.

## Verificación

- [ ] T-19 · `flutter analyze --no-pub` sin errores ni advertencias.
- [ ] T-20 · Crear un empleado y comprobar que aparece en la lista como «Activa» al recargar el módulo. (CA-1)
- [ ] T-21 · Entrar con la cuenta nueva y llegar a la búsqueda de anuncios. (CA-2, T-F01-12)
- [ ] T-22 · Desactivarla y comprobar que al entrar ve «Tu cuenta está desactivada». (CA-6, T-F01-12)
- [ ] T-23 · Repetir un correo y probar una contraseña de 6 caracteres, y comprobar los dos avisos. (CA-3, CA-4)
- [ ] T-24 · Cerrar sesión como administrador y comprobar con Atrás, Adelante y recarga que no vuelve a entrar. (T-F01-11)
- [ ] T-25 · Con el cierre de P4 listo: activar `cierre_desde_pantallas_test.dart`, quitar el `skip` y correr `flutter test`. (T-F01-11)
- [ ] T-26 · Entrar como empleado e intentar abrir el módulo de gestión: «No tienes permiso para ver esta sección». (CA-7)

## Historial

- 0.1.0 · 2026-11-29 · Primera versión.