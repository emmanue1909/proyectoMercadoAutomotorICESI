---
documento: plan
spec: F-05
titulo: Plan de implementación · Ver la ficha de un anuncio
version: 0.1.0
fecha: 2026-11-30
estado: implementado
requisitos: [RF-07, RF-08, RF-09, RF-10, RF-11]
responsable: Juan Fernando Devia (P4)
---

# Plan F-05 · Ver la ficha de un anuncio

## 1. Alcance

Completar la información y presentación de la ficha técnica de un anuncio según la spec F-05 y los requisitos RF-07 al RF-11:
- Visualización de la ficha técnica con todos los atributos disponibles del vehículo (marca, modelo, año, kilometraje en km, ciudad, transmisión, combustible, color, descripción).
- Rótulo formal «Precio publicado» acompañado de la cifra en COP (RF-08, CA-2).
- Visualización de los datos del publicador: nombre del publicador (`publicadorNombre`), tipo de publicador, o «Publicador: No disponible» si no hay datos (RF-09, CA-3, CA-5).
- Trazabilidad del portal de origen: portal de procedencia (`portalOrigen`), tipo de vehículo (`tipoVehiculo`) y fecha de obtención (`fechaObtencion`).
- Botón de acción «Ver anuncio original» para abrir el enlace en el portal externo (`urlOriginal`, RF-11, CA-6).
- Tratamiento de atributos ausentes mostrando «No disponible» sin inventar valores supuestos (RF-10, CA-4).
- Manejo de estados cuando el anuncio ya no está disponible con opción de regresar a la lista (CA-8).

## 2. Enfoque técnico

### Modelo de vehículo (`lib/models/vehiculo.dart`)
- Se agregan getters y utilitarios para atributos de trazabilidad y publicador: `tienePublicador`, `tienePublicadorNombre`, `tienePortalOrigen`, `tieneTipoVehiculo`, `tieneUrlOriginal`, `portalOrigenTexto`, `tipoVehiculoTexto`, `publicadorNombreTexto`, y `publicadorDisplay`.

### Vista de ficha técnica (`lib/pages/vehicle_detail_page.dart`)
- En la barra de acciones superior se agrega el botón «Ver anuncio original» (`Icons.open_in_new`) con callback `onOpenOriginal` (CA-6).
- En la tarjeta principal de resumen:
  - Se incorpora el rótulo «Precio publicado» sobre el valor formateado en COP (CA-2).
  - Se añade indicador con ícono y texto para el publicador, reflejando su nombre o «Publicador: No disponible» (CA-3, CA-5).
- En la cuadrícula de especificaciones técnicas:
  - Se completa la visualización estructurada agregando una fila de trazabilidad con Tipo de Vehículo, Portal de Origen y Fecha de Obtención.
  - Se utiliza `publicadorDisplay` para mostrar el nombre del publicador o su categoría.

### Pantalla anfitriona (`lib/screens/employee_screen.dart`)
- Se implementa el callback `_onOpenOriginal` para notificar la apertura del enlace externo.
- Se implementa la vista de estado para anuncios inexistentes o retirados con el mensaje «Este anuncio ya no está disponible» y botón para volver a la lista (CA-8).

## 3. Pruebas y verificación
- Pruebas de widgets en `test/vehiculos/f05_ficha_detalle_test.dart` cubriendo CA-1, CA-2, CA-3, CA-4, CA-5 y CA-6.
