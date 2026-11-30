import 'package:automarket_v2/models/vehiculo.dart';
import 'package:automarket_v2/pages/vehicle_comparison_page.dart';
import 'package:automarket_v2/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

VehiculoAnuncio _anuncio(
  int n, {
  double precio = 50000000,
  String? color = 'Rojo',
  String? descripcion = 'Buen estado',
}) {
  return VehiculoAnuncio(
    id: 'a$n',
    marca: 'Marca$n',
    linea: 'Linea$n',
    ano: 2015 + n,
    precio: precio,
    kilometraje: 10000 * n,
    ciudad: 'Ciudad$n',
    idVendedor: 'usr_part_01',
    publicador: 'Particular',
    transmision: 'Automática',
    combustible: 'Gasolina',
    color: color,
    descripcion: descripcion,
  );
}

List<VehiculoAnuncio> _lista(int cuantos) =>
    [for (var i = 1; i <= cuantos; i++) _anuncio(i)];

Future<void> _montar(
  WidgetTester tester,
  List<VehiculoAnuncio> anuncios, {
  ValueChanged<VehiculoAnuncio>? onRemove,
  VoidCallback? onBack,
  Size tamano = const Size(1600, 1000),
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: VehicleComparisonPage(
            anuncios: anuncios,
            onRemove: onRemove,
            onBack: onBack,
          ),
        ),
      ),
    ),
  );
}

AppButton _quitar(WidgetTester tester, int indice) =>
    tester.widget<AppButton>(find.byKey(ValueKey('quitar-$indice')));

void main() {
  group('Rango válido', () {
    testWidgets('muestra 2 anuncios con los mismos atributos', (tester) async {
      await _montar(tester, _lista(2));

      expect(find.byType(AppErrorView), findsNothing);
      expect(find.text('Comparando 2 anuncios'), findsOneWidget);
      expect(find.text('Marca1 Linea1 2016'), findsOneWidget);
      expect(find.text('Marca2 Linea2 2017'), findsOneWidget);

      for (final rotulo in [
        'Marca',
        'Modelo',
        'Año',
        'Precio publicado',
        'Kilometraje',
        'Ciudad',
        'Publicador',
        'Transmisión',
        'Combustible',
        'Color',
        'Descripción',
      ]) {
        expect(find.text(rotulo), findsOneWidget, reason: rotulo);
      }

      // Una celda por anuncio y por fila, con las unidades visibles.
      expect(find.text(r'$ 50.000.000 COP'), findsNWidgets(2));
      expect(find.text('10.000 km'), findsOneWidget);
      expect(find.text('20.000 km'), findsOneWidget);
      expect(find.text('Ciudad1'), findsOneWidget);
      expect(find.text('Ciudad2'), findsOneWidget);
    });

    testWidgets('muestra 4 anuncios', (tester) async {
      await _montar(tester, _lista(4));

      expect(find.byType(AppErrorView), findsNothing);
      expect(find.text('Comparando 4 anuncios'), findsOneWidget);
      for (var i = 1; i <= 4; i++) {
        expect(find.text('Marca$i Linea$i ${2015 + i}'), findsOneWidget);
        expect(find.text('Ciudad$i'), findsOneWidget);
      }
      expect(find.text('Quitar'), findsNWidgets(4));
      for (var i = 0; i < 4; i++) {
        expect(_quitar(tester, i).onPressed, isNotNull);
      }
    });

    testWidgets('lo que falta se muestra «No disponible», no un valor supuesto',
        (tester) async {
      await _montar(tester, [
        _anuncio(1, precio: 0, color: null, descripcion: ''),
        _anuncio(2),
      ]);

      // Precio, color y descripción del primer anuncio.
      expect(find.text('No disponible'), findsNWidgets(3));
      expect(find.text(r'$ 0 COP'), findsNothing);
      expect(find.text('Gris'), findsNothing);
    });
  });

  group('Quitar', () {
    testWidgets('CA-7: de 3 a 2 anuncios queda la comparación de 2 columnas',
        (tester) async {
      final quitados = <String>[];
      var volvio = false;
      await _montar(
        tester,
        _lista(3),
        onRemove: (v) => quitados.add(v.id),
        onBack: () => volvio = true,
      );

      await tester.tap(find.byKey(const ValueKey('quitar-1')));
      await tester.pump();

      expect(find.text('Comparando 2 anuncios'), findsOneWidget);
      expect(find.text('Marca2 Linea2 2017'), findsNothing);
      expect(find.text('Marca1 Linea1 2016'), findsOneWidget);
      expect(find.text('Marca3 Linea3 2018'), findsOneWidget);
      expect(find.byType(AppErrorView), findsNothing);
      expect(quitados, ['a2']);
      expect(volvio, isFalse);
    });

    testWidgets('con 2 anuncios «Quitar» sigue habilitado', (tester) async {
      await _montar(tester, _lista(2));

      expect(_quitar(tester, 0).onPressed, isNotNull);
      expect(_quitar(tester, 1).onPressed, isNotNull);
    });

    testWidgets('CA-8: al quitar uno de dos vuelve a la pantalla anterior',
        (tester) async {
      final quitados = <String>[];
      var volvio = 0;
      await _montar(
        tester,
        _lista(2),
        onRemove: (v) => quitados.add(v.id),
        onBack: () => volvio++,
      );

      await tester.tap(find.byKey(const ValueKey('quitar-0')));
      await tester.pump();

      // Avisa cuál se quitó y que hay que volver, una sola vez.
      expect(quitados, ['a1']);
      expect(volvio, 1);
      // La vista no queda con un solo anuncio ni en error.
      expect(find.byType(AppErrorView), findsNothing);
      expect(find.text('Comparando 2 anuncios'), findsOneWidget);
    });

    testWidgets('CA-8: abierta como ruta, sin onBack, se cierra', (tester) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final quitados = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      body: VehicleComparisonPage(
                        anuncios: _lista(2),
                        onRemove: (v) => quitados.add(v.id),
                      ),
                    ),
                  ),
                ),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleComparisonPage), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('quitar-1')));
      await tester.pumpAndSettle();

      expect(find.byType(VehicleComparisonPage), findsNothing);
      expect(find.text('Abrir'), findsOneWidget);
      expect(quitados, ['a2']);
    });

    testWidgets('de 4 a 2 se quita de a uno y recién al quitar el penúltimo cierra',
        (tester) async {
      var volvio = 0;
      await _montar(tester, _lista(4), onBack: () => volvio++);

      await tester.tap(find.byKey(const ValueKey('quitar-3')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('quitar-0')));
      await tester.pump();
      expect(find.text('Comparando 2 anuncios'), findsOneWidget);
      expect(volvio, 0);

      await tester.tap(find.byKey(const ValueKey('quitar-0')));
      await tester.pump();
      expect(volvio, 1);
    });
  });

  group('Fuera del rango 2 a 4', () {
    testWidgets('con 1 anuncio muestra AppErrorView', (tester) async {
      await _montar(tester, _lista(1));

      expect(find.byType(AppErrorView), findsOneWidget);
      expect(
          find.text('Marca al menos 2 anuncios para compararlos'), findsOneWidget);
      expect(find.text('Quitar'), findsNothing);
    });

    testWidgets('sin anuncios muestra AppErrorView', (tester) async {
      await _montar(tester, const []);

      expect(find.byType(AppErrorView), findsOneWidget);
    });

    testWidgets('con 5 anuncios muestra AppErrorView', (tester) async {
      await _montar(tester, _lista(5));

      expect(find.byType(AppErrorView), findsOneWidget);
      expect(find.text('Puedes comparar hasta 4 anuncios'), findsOneWidget);
      expect(find.text('Quitar'), findsNothing);
    });
  });

  group('Pantalla de celular', () {
    testWidgets('RNF-02: 4 anuncios a 360 px no se desbordan', (tester) async {
      await _montar(tester, _lista(4), tamano: const Size(360, 800));

      expect(tester.takeException(), isNull);
      expect(find.text('Quitar'), findsNWidgets(4));
    });
  });
}
