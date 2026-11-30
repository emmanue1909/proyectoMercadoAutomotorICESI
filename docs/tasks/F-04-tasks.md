---
documento: tasks
spec: F-04
plan: docs/plans/F-04-plan.md
version: 0.1.0
fecha: 2026-11-30
estado: terminada
responsable: Juan Fernando Devia (P4)
---

# Tareas F-04 · Buscar y filtrar anuncios

Estado: `[x]` terminada.

## Modelo de datos
- [x] T-F04-01 · Crear `lib/models/filtros_vehiculo.dart` con la clase `FiltrosVehiculo` y sus métodos de validación (`cumple`, `hayFiltrosActivos`, `removerFiltro`).
- [x] T-F04-02 · Exportar `filtros_vehiculo.dart` en `lib/models/models.dart`.
- [x] T-F04-03 · Actualizar `VehiculosService.obtenerVehiculos({FiltrosVehiculo? filtros})` en `lib/services/vehiculos_service.dart`.

## Interfaz de lista y filtros
- [x] T-F04-04 · `VehicleListPage`: agregar botón de despliegue y panel de filtros interactivo (`_panelFiltros`).
- [x] T-F04-05 · `VehicleListPage`: implementar selector dependiente de modelos según la marca elegida (CA-3).
- [x] T-F04-06 · `VehicleListPage`: validar rangos de año, precio y kilometraje; mostrar «El rango no es válido» si min > max (CA-11).
- [x] T-F04-07 · `VehicleListPage`: agregar barra con el total de resultados visible (CA-1, RF-05).
- [x] T-F04-08 · `VehicleListPage`: incorporar chips de filtros activos con opción de eliminación individual (CA-10) y botón para limpiar todos (RF-06).
- [x] T-F04-09 · `VehicleListPage`: implementar estado vacío con «No hay anuncios con estos filtros» y botón «Quitar filtros» (CA-9).
- [x] T-F04-10 · `EmployeeScreen`: conectar el estado de filtros y conservarlo al navegar hacia la ficha y volver (CA-7).

## Verificación y pruebas
- [x] T-F04-11 · Escribir pruebas unitarias en `test/vehiculos/filtros_vehiculo_test.dart` (CA-4, CA-5, CA-6, CA-8, CA-10).
- [x] T-F04-12 · Escribir pruebas de widgets en `test/vehiculos/f04_buscar_filtrar_test.dart` (CA-1, CA-3, CA-9, CA-10, CA-11).
