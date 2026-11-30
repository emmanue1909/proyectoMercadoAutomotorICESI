---
documento: plan
spec: F-04
titulo: Plan de implementación · Buscar y filtrar anuncios
version: 0.1.0
fecha: 2026-11-30
estado: implementado
requisitos: [RF-01, RF-02, RF-03, RF-04, RF-05, RF-06]
responsable: Juan Fernando Devia (P4)
---

# Plan F-04 · Buscar y filtrar anuncios

## 1. Alcance

Implementar la búsqueda y el filtrado estructurado de anuncios en la plataforma para el rol empleado, cumpliendo con los criterios de aceptación CA-1 a CA-12 de la spec F-04 y los requisitos RF-01 al RF-06:
- Búsqueda en texto libre por término (marca, modelo, combustible o ciudad).
- Filtrado por atributos estructurados: marca, modelo dependiente de la marca, rangos de año, rangos de precio en COP, rangos de kilometraje en km, y ciudad.
- Visualización de filtros activos mediante chips con opción de remoción individual o total.
- Contador dinámico de resultados totales.
- Validación de rangos numéricos inconsistentes (min > max).
- Mensajes y estados vacíos específicos («No hay anuncios con estos filtros» con botón «Quitar filtros»).

## 2. Enfoque técnico

### Modelo de filtros (`lib/models/filtros_vehiculo.dart`)
- Se crea la clase inmutable `FiltrosVehiculo` que encapsula los criterios: `marca`, `modelo`, `anoMin`, `anoMax`, `precioMin`, `precioMax`, `kmMin`, `kmMax`, `ciudad`.
- Método `cumple(VehiculoAnuncio v)` que aplica la conjunción de reglas: un anuncio sin valor en un atributo filtrado es excluido de ese filtro (Regla 4 y CA-8).
- Métodos utilitarios `removerFiltro(String tipo)`, `copyWith` y `totalFiltrosActivos`.

### Servicio de vehículos (`lib/services/vehiculos_service.dart`)
- Se actualiza `obtenerVehiculos({FiltrosVehiculo? filtros})` para permitir la aplicación opcional de filtros estructurados conservando compatibilidad con llamadas sin parámetros.

### Interfaz de usuario (`lib/pages/vehicle_list_page.dart` y `lib/screens/employee_screen.dart`)
- `VehicleListPage` integra un panel desplegable de filtros (`_panelFiltros`) con controles para marca, modelo (filtrado según la marca seleccionada, CA-3), rangos numéricos de año, precio y kilometraje, y ciudad.
- Validación interactiva: si un rango inicial es superior al final, se despliega una alerta («El rango no es válido», CA-11) y se previene su aplicación.
- Chips interactivos para filtros activos con botón de eliminación individual (`onDeleted`, CA-10).
- Contador visible de resultados totales (`contador-resultados`, CA-1).
- Vista vacía condicional: si hay filtros activos y ningún resultado coincide, se muestra «No hay anuncios con estos filtros» junto al botón «Quitar filtros» (CA-9).
- En `EmployeeScreen`, el estado de búsqueda y filtros se conserva al navegar entre vistas (CA-7).

## 3. Pruebas y verificación
- Suite de pruebas unitarias del modelo: `test/vehiculos/filtros_vehiculo_test.dart`.
- Suite de pruebas de widgets de la interfaz: `test/vehiculos/f04_buscar_filtrar_test.dart`.
