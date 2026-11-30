import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:automarket_v2/models/vehiculo.dart';
import 'package:automarket_v2/models/filtros_vehiculo.dart';
import 'package:automarket_v2/pages/vehicle_list_page.dart';

void main() {
  final vehiculosPrueba = [
    const VehiculoAnuncio(
      id: 'v1',
      marca: 'Renault',
      linea: 'Logan',
      ano: 2020,
      precio: 35000000.0,
      kilometraje: 30000,
      ciudad: 'Cali',
    ),
    const VehiculoAnuncio(
      id: 'v2',
      marca: 'Renault',
      linea: 'Duster',
      ano: 2021,
      precio: 60000000.0,
      kilometraje: 25000,
      ciudad: 'Cali',
    ),
    const VehiculoAnuncio(
      id: 'v3',
      marca: 'Mazda',
      linea: '3',
      ano: 2019,
      precio: 65000000.0,
      kilometraje: 45000,
      ciudad: 'Medellín',
    ),
  ];

  Future<void> montar(
    WidgetTester tester, {
    List<VehiculoAnuncio>? vehiculos,
    FiltrosVehiculo filtros = FiltrosVehiculo.vacio,
    ValueChanged<FiltrosVehiculo>? onFiltrosChanged,
    VoidCallback? onLimpiarFiltros,
  }) async {
    tester.view.physicalSize = const Size(1400, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VehicleListPage(
            vehiculos: vehiculos ?? vehiculosPrueba,
            favoritosIds: const [],
            searchQuery: '',
            onSearchChanged: (_) {},
            onSelectVehicle: (_) {},
            onToggleFavorite: (_) {},
            filtros: filtros,
            onFiltrosChanged: onFiltrosChanged,
            onLimpiarFiltros: onLimpiarFiltros,
            todosLosVehiculos: vehiculosPrueba,
          ),
        ),
      ),
    );
  }

  testWidgets('CA-1: Muestra lista de anuncios y total de resultados visible', (tester) async {
    await montar(tester);
    expect(find.byKey(const ValueKey('contador-resultados')), findsOneWidget);
    expect(find.text('Total de resultados: 3'), findsOneWidget);
    expect(find.text('Renault Logan 2020'), findsOneWidget);
    expect(find.text('Mazda 3 2019'), findsOneWidget);
  });

  testWidgets('CA-3: Al elegir marca Renault, el filtro de modelo muestra solo modelos de Renault', (tester) async {
    await montar(tester);

    // Abrir el panel de filtros
    await tester.tap(find.byKey(const ValueKey('boton-toggle-filtros')));
    await tester.pumpAndSettle();

    // Seleccionar Marca Renault en el Dropdown
    final dropdownMarca = find.widgetWithText(DropdownButtonFormField<String>, 'Todas las marcas');
    expect(dropdownMarca, findsOneWidget);
    await tester.tap(dropdownMarca);
    await tester.pumpAndSettle();

    // Tocar la opción 'Renault'
    final itemRenault = find.text('Renault').last;
    await tester.tap(itemRenault);
    await tester.pumpAndSettle();

    // Abrir Dropdown de Modelo
    final dropdownModelo = find.widgetWithText(DropdownButtonFormField<String>, 'Todos los modelos');
    await tester.tap(dropdownModelo);
    await tester.pumpAndSettle();

    // Solo deben aparecer Logan y Duster (no Mazda 3)
    expect(find.text('Logan'), findsWidgets);
    expect(find.text('Duster'), findsWidgets);
    expect(find.text('3'), findsNothing);
  });

  testWidgets('CA-9: Cuando ningún anuncio cumple los filtros, ve «No hay anuncios con estos filtros» y botón «Quitar filtros»', (tester) async {
    bool limpiarLlamado = false;
    await montar(
      tester,
      vehiculos: const [],
      filtros: const FiltrosVehiculo(ciudad: 'Bucaramanga'),
      onLimpiarFiltros: () => limpiarLlamado = true,
    );

    expect(find.text('No hay anuncios con estos filtros'), findsOneWidget);
    final botonQuitar = find.text('Quitar filtros');
    expect(botonQuitar, findsOneWidget);

    await tester.tap(botonQuitar);
    await tester.pump();
    expect(limpiarLlamado, isTrue);
  });

  testWidgets('CA-10: Los filtros activos muestran chips y se pueden quitar individualmente', (tester) async {
    FiltrosVehiculo? actualizados;
    await montar(
      tester,
      filtros: const FiltrosVehiculo(marca: 'Renault', ciudad: 'Cali'),
      onFiltrosChanged: (f) => actualizados = f,
    );

    expect(find.text('Marca: Renault'), findsOneWidget);
    expect(find.text('Ciudad: Cali'), findsOneWidget);

    // Quitar chip de ciudad
    final iconCerrarCiudad = find.descendant(
      of: find.widgetWithText(Chip, 'Ciudad: Cali'),
      matching: find.byIcon(Icons.close),
    );
    await tester.tap(iconCerrarCiudad);
    await tester.pump();

    expect(actualizados, isNotNull);
    expect(actualizados!.ciudad, isNull);
    expect(actualizados!.marca, 'Renault');
  });

  testWidgets('CA-11: Rango de año inválido muestra «El rango no es válido»', (tester) async {
    await montar(tester);

    // Abrir panel
    await tester.tap(find.byKey(const ValueKey('boton-toggle-filtros')));
    await tester.pumpAndSettle();

    // Escribir año min 2022 y año max 2018
    await tester.enterText(find.widgetWithText(TextField, 'Año Mínimo'), '2022');
    await tester.enterText(find.widgetWithText(TextField, 'Año Máximo'), '2018');
    await tester.pump();

    // Pulsar Aplicar
    await tester.tap(find.text('Aplicar Filtros'));
    await tester.pumpAndSettle();

    expect(find.text('El rango no es válido'), findsOneWidget);
  });
}
