import 'package:automarket_v2/models/vehiculo.dart';
import 'package:automarket_v2/pages/vehicle_photos_page.dart';
import 'package:automarket_v2/services/fotos_service.dart';
import 'package:automarket_v2/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_fotos_backend.dart';

const _anuncio = VehiculoAnuncio(
  id: 'a1',
  marca: 'Mazda',
  linea: '3',
  ano: 2020,
  precio: 50000000,
  kilometraje: 10000,
  ciudad: 'Cali',
  idVendedor: 'usr_part_01',
  publicador: 'Particular',
  transmision: 'Automática',
  combustible: 'Gasolina',
  color: 'Rojo',
  descripcion: 'Buen estado',
);

FotosService _servicio(FakeFotosBackend backend) => FotosService.conBackend(
      backend,
      // Una URL que nunca carga: las pruebas no usan la red.
      armarUrl: (ruta) => 'https://fotos.invalid/$ruta',
    );

Future<void> _montar(
  WidgetTester tester,
  FakeFotosBackend backend, {
  VoidCallback? onBack,
  Size tamano = const Size(1200, 900),
}) async {
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: VehiclePhotosPage(
            vehiculo: _anuncio,
            servicio: _servicio(backend),
            onBack: onBack,
          ),
        ),
      ),
    ),
  );
}

FakeFotosBackend _conFotos(int n) => FakeFotosBackend(filas: [
      for (var i = 0; i < n; i++) FilaFoto('a1', 'a1/foto$i.jpg', i),
    ]);

void main() {
  testWidgets('muestra el título, una imagen grande y una miniatura por foto',
      (tester) async {
    await _montar(tester, _conFotos(3));
    expect(find.byType(AppLoading), findsOneWidget);

    await tester.pumpAndSettle();

    expect(find.text(_anuncio.titulo), findsOneWidget);
    expect(find.byKey(const Key('foto-grande')), findsOneWidget);
    expect(find.byKey(const Key('miniatura-0')), findsOneWidget);
    expect(find.byKey(const Key('miniatura-2')), findsOneWidget);
    expect(find.text('Foto 1 de 3'), findsOneWidget);

    await tester.tap(find.byKey(const Key('miniatura-2')));
    await tester.pumpAndSettle();
    expect(find.text('Foto 3 de 3'), findsOneWidget);
  });

  testWidgets('sin fotos muestra «Este anuncio no tiene fotos»',
      (tester) async {
    await _montar(tester, FakeFotosBackend());
    await tester.pumpAndSettle();

    expect(find.text('Este anuncio no tiene fotos'), findsOneWidget);
    expect(find.byKey(const Key('foto-grande')), findsNothing);
    expect(find.text('Reintentar'), findsNothing);
  });

  testWidgets('un error muestra el mensaje y «Reintentar» vuelve a consultar',
      (tester) async {
    final backend = _conFotos(1)..errorAlConsultar = Exception('sin red');
    await _montar(tester, backend);
    await tester.pumpAndSettle();

    expect(find.byType(AppErrorView), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.byKey(const Key('foto-grande')), findsNothing);

    backend.errorAlConsultar = null;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(backend.consultas, 2);
    expect(find.byType(AppErrorView), findsNothing);
    expect(find.byKey(const Key('foto-grande')), findsOneWidget);
  });

  testWidgets('una imagen que falla muestra un ícono y no tumba la página',
      (tester) async {
    // En las pruebas toda imagen de red falla (HTTP 400): es el caso buscado.
    await _montar(tester, _conFotos(2));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.broken_image_outlined), findsWidgets);
    expect(find.text(_anuncio.titulo), findsOneWidget);
  });

  testWidgets('el botón de volver avisa con onBack', (tester) async {
    var volvio = 0;
    await _montar(tester, _conFotos(1), onBack: () => volvio++);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back).first);
    expect(volvio, 1);
  });

  testWidgets('sin onBack cierra la ruta con maybePop', (tester) async {
    final backend = _conFotos(1);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => Scaffold(
                  body: VehiclePhotosPage(
                    vehiculo: _anuncio,
                    servicio: _servicio(backend),
                  ),
                ),
              )),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
    expect(find.byType(VehiclePhotosPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back).first);
    await tester.pumpAndSettle();
    expect(find.byType(VehiclePhotosPage), findsNothing);
  });

  testWidgets('se ve sin desbordes a 360 px de ancho', (tester) async {
    await _montar(tester, _conFotos(6), tamano: const Size(360, 640));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('foto-grande')), findsOneWidget);
    expect(find.byKey(const Key('miniatura-0')), findsOneWidget);
  });

  testWidgets('el estado vacío y el de error caben en 360 px', (tester) async {
    await _montar(tester, FakeFotosBackend()..errorAlConsultar = Exception('x'),
        tamano: const Size(360, 640));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
