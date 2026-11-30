import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:automarket_v2/models/vehiculo.dart';
import 'package:automarket_v2/pages/vehicle_detail_page.dart';

void main() {
  testWidgets('F-05: Ficha técnica completa, Precio publicado, Publicador y Enlace Original', (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    bool originalLlamado = false;

    final vehiculoCompleto = VehiculoAnuncio(
      id: 'v_comp',
      marca: 'Mazda',
      linea: '3 Grand Touring',
      ano: 2021,
      precio: 75000000.0,
      kilometraje: 32000,
      ciudad: 'Cali',
      publicadorNombre: 'Autos de la Sabana',
      publicador: 'Concesionario',
      tipoVehiculo: 'Automóvil',
      portalOrigen: 'TuCarro',
      urlOriginal: 'https://tucarro.com.co/v_comp',
      fechaObtencion: DateTime(2026, 11, 20),
      transmision: 'Automática',
      combustible: 'Gasolina',
      color: 'Rojo',
      descripcion: 'Vehículo en perfecto estado, único dueño.',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VehicleDetailPage(
            vehiculo: vehiculoCompleto,
            isFavorite: false,
            onToggleFavorite: () {},
            onBack: () {},
            onOpenOriginal: () => originalLlamado = true,
          ),
        ),
      ),
    );

    // CA-1: Título y datos principales
    expect(find.text('Mazda 3 Grand Touring 2021'), findsOneWidget);
    expect(find.text('Cali'), findsOneWidget);

    // CA-2: Rótulo "Precio publicado" y valor en COP
    expect(find.text('Precio publicado'), findsOneWidget);
    expect(find.text('\$ 75.000.000 COP'), findsOneWidget);

    // CA-3: Nombre del publicador visible
    expect(find.text('Publicador: Autos de la Sabana'), findsOneWidget);
    expect(find.text('Autos de la Sabana'), findsWidgets);

    // Trazabilidad de origen (portal, tipo, fecha)
    expect(find.text('Automóvil'), findsOneWidget);
    expect(find.text('TuCarro'), findsOneWidget);
    expect(find.text('20/11/2026'), findsOneWidget);

    // CA-6: Ver anuncio original
    final btnOriginal = find.text('Ver anuncio original');
    expect(btnOriginal, findsOneWidget);
    await tester.tap(btnOriginal);
    await tester.pump();
    expect(originalLlamado, isTrue);
  });

  testWidgets('CA-4 y CA-5: Anuncio sin kilometraje y sin publicador muestra «No disponible»', (tester) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    const vehiculoIncompleto = VehiculoAnuncio(
      id: 'v_inc',
      marca: 'Chevrolet',
      linea: 'Onix',
      // sin ano
      // sin precio
      // sin kilometraje
      // sin datos de publicador
      ciudad: 'Medellín',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VehicleDetailPage(
            vehiculo: vehiculoIncompleto,
            isFavorite: false,
            onToggleFavorite: () {},
            onBack: () {},
          ),
        ),
      ),
    );

    // CA-4: Kilometraje dice No disponible y no 0 km
    expect(find.text('0 km'), findsNothing);
    expect(find.text('0'), findsNothing);

    // CA-5: Publicador dice No disponible
    expect(find.text('Publicador: No disponible'), findsOneWidget);
  });
}
