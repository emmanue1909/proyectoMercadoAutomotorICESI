---
documento: tasks
spec: F-05
plan: docs/plans/F-05-plan.md
version: 0.1.0
fecha: 2026-11-30
estado: terminada
responsable: Juan Fernando Devia (P4)
---

# Tareas F-05 · Ver la ficha de un anuncio

Estado: `[x]` terminada.

## Modelo y atributos
- [x] T-F05-01 · Agregar getters en `VehiculoAnuncio` (`lib/models/vehiculo.dart`) para trazabilidad (`portalOrigenTexto`, `tipoVehiculoTexto`) y datos del publicador (`publicadorDisplay`).
- [x] T-F05-02 · Asegurar que los datos faltantes retornen «No disponible» y kilometraje ausente no muestre 0 km (RF-10, CA-4).

## Interfaz de la ficha técnica
- [x] T-F05-03 · `VehicleDetailPage`: agregar rótulo explícito «Precio publicado» antes del valor en COP (CA-2).
- [x] T-F05-04 · `VehicleDetailPage`: mostrar el nombre del publicador si existe (CA-3), o «Publicador: No disponible» si está ausente (CA-5).
- [x] T-F05-05 · `VehicleDetailPage`: añadir fila de especificaciones para Tipo de Vehículo, Portal de Origen y Fecha de Obtención.
- [x] T-F05-06 · `VehicleDetailPage`: añadir botón «Ver anuncio original» con callback `onOpenOriginal` (CA-6).
- [x] T-F05-07 · `EmployeeScreen`: conectar `_onOpenOriginal` para gestionar el enlace original.
- [x] T-F05-08 · `EmployeeScreen`: implementar vista de anuncio no disponible («Este anuncio ya no está disponible») con botón para volver a la lista (CA-8).

## Verificación y pruebas
- [x] T-F05-09 · Escribir pruebas de widgets en `test/vehiculos/f05_ficha_detalle_test.dart` (CA-1, CA-2, CA-3, CA-4, CA-5, CA-6).
