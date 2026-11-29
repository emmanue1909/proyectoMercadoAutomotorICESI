-- ============================================================
-- AutoMarket · Datos de prueba
-- Ejecutar de último. Requiere que los dos usuarios ya existan
-- en Authentication → Users.
-- Varios anuncios traen atributos nulos a propósito, para poder
-- probar «No disponible» (RF-10, AD-05).
-- ============================================================

-- ------------------------------------------------------------
-- Los dos usuarios de prueba. El uuid se toma de auth.users
-- buscando por correo, para no pegarlo a mano (AD-03).
-- ------------------------------------------------------------
insert into public.usuarios (id, nombre, correo, rol, telefono, sucursal, activo)
select u.id, 'Carlos Rodríguez', u.email, 'empleado', '3128901234', 'Sede Cali Norte', true
from auth.users u
where u.email = 'empleado@automarket.com'
on conflict (id) do nothing;

insert into public.usuarios (id, nombre, correo, rol, telefono, sucursal, activo)
select u.id, 'Administrador del Sistema', u.email, 'administrador', '3104567890', 'Sede Principal', true
from auth.users u
where u.email = 'admin@automarket.com'
on conflict (id) do nothing;

-- ------------------------------------------------------------
-- 30 anuncios
-- ------------------------------------------------------------
insert into public.anuncios
  (portal_origen, id_portal, url_original, tipo_vehiculo, marca, linea, ano, precio,
   kilometraje, ciudad, publicador_tipo, publicador_nombre, transmision, combustible, color, descripcion)
values
  ('MercadoLibre', 'MCO-1001', 'https://articulo.mercadolibre.com.co/MCO-1001', 'automóvil', 'Mazda', '3 Grand Touring', 2019, 65000000, 48500, 'Cali', 'particular', 'Juan Camilo Pérez', 'Automática', 'Gasolina', 'Rojo', 'Único dueño, mantenimientos al día en concesionario.'),
  ('MercadoLibre', 'MCO-1002', 'https://articulo.mercadolibre.com.co/MCO-1002', 'camioneta', 'Chevrolet', 'Tracker Premier Turbo', 2021, 72000000, 36200, 'Cali', 'concesionario', 'Madiautos Cali', 'Automática', 'Gasolina', 'Gris', 'Full equipo con techo panorámico y pantalla táctil.'),
  ('MercadoLibre', 'MCO-1003', 'https://articulo.mercadolibre.com.co/MCO-1003', 'camioneta', 'Renault', 'Duster Zen 1.6', 2020, 58500000, 52000, 'Medellín', 'particular', 'Andrés Gómez', 'Mecánica', 'Gasolina', 'Blanco', 'Lista para traspaso, sin gravámenes.'),
  ('MercadoLibre', 'MCO-1004', 'https://articulo.mercadolibre.com.co/MCO-1004', 'camioneta', 'Toyota', 'Corolla Cross XEI', 2022, 98000000, 29000, 'Bogotá', 'concesionario', 'Distoyota', 'CVT', 'Híbrido', 'Plata', 'Exenta de pico y placa en varias ciudades.'),
  ('MercadoLibre', 'MCO-1005', 'https://articulo.mercadolibre.com.co/MCO-1005', 'automóvil', 'Kia', 'Picanto GT-Line', 2021, 44500000, 39800, 'Cali', 'particular', 'Laura Restrepo', 'Mecánica', 'Gasolina', 'Rojo', 'Rines de lujo, mandos al volante, luces LED.'),
  ('MercadoLibre', 'MCO-1006', 'https://articulo.mercadolibre.com.co/MCO-1006', 'automóvil', 'Volkswagen', 'Gol Trendline', 2018, 37000000, 64000, 'Palmira', 'particular', null, 'Mecánica', 'Gasolina', 'Plata', 'Económico y confiable. Impuestos al día.'),
  ('MercadoLibre', 'MCO-1007', 'https://articulo.mercadolibre.com.co/MCO-1007', 'pickup', 'Nissan', 'Frontier NP300', 2020, 92000000, 58000, 'Pereira', 'concesionario', 'Autoniza', 'Mecánica', 'Diésel', 'Gris', 'Doble cabina 4x4, mantenimiento recién hecho.'),
  ('MercadoLibre', 'MCO-1008', 'https://articulo.mercadolibre.com.co/MCO-1008', 'camioneta', 'Ford', 'EcoSport Titanium', 2019, 54000000, 55300, 'Cali', 'particular', 'Diana Valencia', 'Automática', 'Gasolina', 'Azul', 'Tope de gama, tapizado en cuero y sunroof.'),
  ('MercadoLibre', 'MCO-1009', 'https://articulo.mercadolibre.com.co/MCO-1009', 'camioneta', 'Hyundai', 'Tucson Limited 4WD', 2021, 86000000, 41000, 'Bogotá', 'concesionario', 'Praco Didacol', 'Automática', 'Gasolina', 'Negro', 'Tracción total, sensores 360.'),
  ('MercadoLibre', 'MCO-1010', 'https://articulo.mercadolibre.com.co/MCO-1010', 'automóvil', 'Suzuki', 'Swift GLX', 2023, 62000000, 18200, 'Cali', 'particular', 'Mateo Salazar', 'Mecánica', 'Híbrido', 'Azul', 'Casi nuevo, garantía vigente.'),
  ('MercadoLibre', 'MCO-1011', 'https://articulo.mercadolibre.com.co/MCO-1011', 'automóvil', 'Chevrolet', 'Spark GT', 2017, 32000000, null, 'Cali', 'particular', 'Sandra Ospina', 'Mecánica', 'Gasolina', 'Blanco', 'El vendedor no reportó el kilometraje.'),
  ('MercadoLibre', 'MCO-1012', 'https://articulo.mercadolibre.com.co/MCO-1012', 'camioneta', 'Mazda', 'CX-30 Touring', 2022, 105000000, 22000, 'Bogotá', 'concesionario', 'Casa Toro', 'Automática', 'Gasolina', null, 'Poco recorrido, garantía de fábrica vigente.'),
  ('MercadoLibre', 'MCO-1013', 'https://articulo.mercadolibre.com.co/MCO-1013', 'automóvil', 'Renault', 'Logan Life', 2019, 38500000, 71000, 'Bucaramanga', 'particular', 'Felipe Ardila', 'Mecánica', 'Gasolina', 'Gris', null),
  ('MercadoLibre', 'MCO-1014', 'https://articulo.mercadolibre.com.co/MCO-1014', 'pickup', 'Toyota', 'Hilux SRV 4x4', 2020, 165000000, 89000, 'Villavicencio', 'concesionario', 'Autollanos', 'Automática', 'Diésel', 'Blanco', 'Trabajo pesado, revisión técnica al día.'),
  ('MercadoLibre', 'MCO-1015', 'https://articulo.mercadolibre.com.co/MCO-1015', 'camioneta', 'Kia', 'Sportage Zenith', 2022, 112000000, 31000, 'Medellín', 'concesionario', 'Metrokia', 'Automática', 'Gasolina', 'Negro', 'Versión full, cámara de reversa y sensores.'),
  ('MercadoLibre', 'MCO-1016', 'https://articulo.mercadolibre.com.co/MCO-1016', 'camioneta', 'Honda', 'CR-V EXL', 2019, 95000000, 62000, 'Cali', 'particular', 'Ricardo Mejía', 'Automática', 'Gasolina', 'Plata', 'Siete puestos, un solo dueño.'),
  ('MercadoLibre', 'MCO-1017', 'https://articulo.mercadolibre.com.co/MCO-1017', 'camioneta', 'Nissan', 'Kicks Advance', 2021, 68000000, 34500, 'Bogotá', 'concesionario', 'Distribuidora Nissan', 'CVT', 'Gasolina', 'Naranja', 'Bajo consumo, ideal para ciudad.'),
  ('MercadoLibre', 'MCO-1018', 'https://articulo.mercadolibre.com.co/MCO-1018', 'automóvil', 'Chevrolet', 'Onix Turbo RS', 2022, 59000000, 25800, 'Cali', 'concesionario', 'Madiautos Cali', 'Automática', 'Gasolina', 'Rojo', 'Versión deportiva, poco recorrido.'),
  ('MercadoLibre', 'MCO-1019', 'https://articulo.mercadolibre.com.co/MCO-1019', 'automóvil', 'Mazda', '2 Sport Grand Touring', 2018, 46000000, 68000, 'Pasto', 'particular', 'Carolina Benavides', 'Automática', 'Gasolina', 'Azul', 'Documentos al día, listo para traspaso.'),
  ('MercadoLibre', 'MCO-1020', 'https://articulo.mercadolibre.com.co/MCO-1020', 'camioneta', 'Volkswagen', 'T-Cross Highline', 2021, 78000000, 37000, 'Bogotá', 'concesionario', 'Autogermana', 'Automática', 'Gasolina', 'Blanco', 'Tablero digital, control crucero adaptativo.'),
  ('MercadoLibre', 'MCO-1021', 'https://articulo.mercadolibre.com.co/MCO-1021', 'camioneta', 'Ford', 'Escape SE', 2017, null, 94000, 'Cali', 'particular', 'Óscar Ramírez', 'Automática', 'Gasolina', 'Gris', 'El anuncio no publica precio; el vendedor recibe ofertas.'),
  ('MercadoLibre', 'MCO-1022', 'https://articulo.mercadolibre.com.co/MCO-1022', 'automóvil', 'Renault', 'Sandero Stepway', null, 42000000, 58000, 'Armenia', 'particular', 'Jhon Cardona', 'Mecánica', 'Gasolina', 'Naranja', 'El anuncio no indica el modelo del vehículo.'),
  ('MercadoLibre', 'MCO-1023', 'https://articulo.mercadolibre.com.co/MCO-1023', 'automóvil', 'Hyundai', 'Accent Advance', 2019, 48000000, 61000, null, 'particular', 'Paula Zuluaga', 'Mecánica', 'Gasolina', 'Blanco', 'El anuncio no indica la ciudad.'),
  ('MercadoLibre', 'MCO-1024', 'https://articulo.mercadolibre.com.co/MCO-1024', 'camioneta', 'Chevrolet', 'Captiva Sport', 2016, 41000000, 103000, 'Cali', 'particular', 'Hernán Lozano', null, null, 'Negro', 'Ficha incompleta: sin transmisión ni combustible.'),
  ('MercadoLibre', 'MCO-1025', 'https://articulo.mercadolibre.com.co/MCO-1025', 'camioneta', 'Toyota', 'Prado TXL', 2018, 189000000, 97000, 'Bogotá', null, null, 'Automática', 'Diésel', 'Plata', 'El portal no entrega datos del publicador.'),
  ('MercadoLibre', 'MCO-1026', 'https://articulo.mercadolibre.com.co/MCO-1026', 'motocicleta', 'Yamaha', 'FZ 2.0', 2021, 9800000, 12400, 'Cali', 'particular', 'Sebastián Marín', 'Mecánica', 'Gasolina', 'Negro', 'Papeles al día, soat y tecnomecánica vigentes.'),
  ('MercadoLibre', 'MCO-1027', 'https://articulo.mercadolibre.com.co/MCO-1027', 'motocicleta', 'Bajaj', 'Pulsar NS 200', 2022, 11500000, 8900, 'Medellín', 'particular', 'Daniel Agudelo', 'Mecánica', 'Gasolina', 'Blanco', 'Poco uso, siempre en garaje.'),
  ('MercadoLibre', 'MCO-1028', null, 'camioneta', 'Suzuki', 'Vitara Live', 2020, 71000000, 44000, 'Cali', 'concesionario', 'Suzuki Motor', 'Mecánica', 'Gasolina', 'Verde', 'El anuncio no tiene enlace directo disponible.'),
  ('MercadoLibre', 'MCO-1029', 'https://articulo.mercadolibre.com.co/MCO-1029', 'automóvil', 'BMW', null, 2019, 135000000, 52000, 'Bogotá', 'concesionario', 'Autogermana', 'Automática', 'Gasolina', 'Azul', 'El anuncio no especifica la línea.'),
  ('MercadoLibre', 'MCO-1030', 'https://articulo.mercadolibre.com.co/MCO-1030', null, 'Chevrolet', null, null, null, null, null, null, null, null, null, null, 'Anuncio con casi toda la ficha incompleta.')
on conflict (portal_origen, id_portal) do nothing;