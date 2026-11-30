// Pruebas agregadas por P5 (Emmanuel): selección para comparar en la lista
// (F-06, CA-1, CA-2, CA-4, CA-7 y CA-8).
import 'package:automarket_v2/models/vehiculo.dart';
import 'package:automarket_v2/pages/vehicle_comparison_page.dart';
import 'package:automarket_v2/pages/vehicle_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final _anuncios = [
  for (var i = 1; i <= 5; i++)
    VehiculoAnuncio(
      id: 'a$i',
      marca: 'Marca$i',
      linea: 'L$i',
      ano: 2020 + i,
      precio: 1000000.0 * i,
    ),
];

Future<void> _montar(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1600, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: VehicleListPage(
          vehiculos: _anuncios,
          favoritosIds: const [],
          searchQuery: '',
          onSearchChanged: (_) {},
          onSelectVehicle: (_) {},
          onToggleFavorite: (_) {},
        ),
      ),
    ),
  );
}

Future<void> _marcar(WidgetTester tester, int n) async {
  await tester.tap(find.byKey(ValueKey('comparar-a$n')));
  await tester.pump();
}

Future<void> _abrirComparacion(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('boton-comparar')));
  await tester.pump();
}

void main() {
  testWidgets('sin selección no hay contador ni botón', (tester) async {
    await _montar(tester);
    expect(find.byKey(const ValueKey('contador-seleccion')), findsNothing);
    expect(find.byKey(const ValueKey('boton-comparar')), findsNothing);
  });

  testWidgets('CA-1: con un anuncio no hay botón y se pide marcar al menos 2',
      (tester) async {
    await _montar(tester);
    await _marcar(tester, 1);
    expect(find.textContaining('Marca al menos 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('boton-comparar')), findsNothing);
  });

  testWidgets('CA-2: con dos aparece el botón y abre la comparación',
      (tester) async {
    await _montar(tester);
    await _marcar(tester, 1);
    await _marcar(tester, 2);
    expect(find.text('2 seleccionados (máximo 4)'), findsOneWidget);
    await _abrirComparacion(tester);
    final pagina = tester
        .widget<VehicleComparisonPage>(find.byType(VehicleComparisonPage));
    expect(pagina.anuncios.map((v) => v.id), ['a1', 'a2']);
  });

  testWidgets('CA-4: el quinto no se agrega y se avisa', (tester) async {
    await _montar(tester);
    for (var i = 1; i <= 5; i++) {
      await _marcar(tester, i);
    }
    expect(find.text('Puedes comparar hasta 4 anuncios'), findsOneWidget);
    expect(find.text('4 seleccionados (máximo 4)'), findsOneWidget);
  });

  testWidgets('desmarcar baja el contador', (tester) async {
    await _montar(tester);
    await _marcar(tester, 1);
    await _marcar(tester, 2);
    await _marcar(tester, 2);
    expect(find.textContaining('1 seleccionado'), findsOneWidget);
  });

  testWidgets('CA-8: quitar uno de dos vuelve a la lista con el otro marcado',
      (tester) async {
    await _montar(tester);
    await _marcar(tester, 1);
    await _marcar(tester, 2);
    await _abrirComparacion(tester);
    await tester.tap(find.byKey(const ValueKey('quitar-0')));
    await tester.pump();
    expect(find.byType(VehicleComparisonPage), findsNothing);
    expect(find.textContaining('1 seleccionado'), findsOneWidget);
    final casilla = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(const ValueKey('comparar-a2')),
        matching: find.byType(Icon),
      ),
    );
    expect(casilla.icon, Icons.check_box);
  });

  testWidgets('CA-7: quitar uno de tres deja dos columnas', (tester) async {
    await _montar(tester);
    for (var i = 1; i <= 3; i++) {
      await _marcar(tester, i);
    }
    await _abrirComparacion(tester);
    await tester.tap(find.byKey(const ValueKey('quitar-0')));
    await tester.pump();
    expect(find.text('Comparando 2 anuncios'), findsOneWidget);
  });

  testWidgets('volver regresa a la lista conservando la selección',
      (tester) async {
    await _montar(tester);
    await _marcar(tester, 1);
    await _marcar(tester, 2);
    await _abrirComparacion(tester);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    expect(find.byType(VehicleComparisonPage), findsNothing);
    expect(find.text('2 seleccionados (máximo 4)'), findsOneWidget);
  });
}
