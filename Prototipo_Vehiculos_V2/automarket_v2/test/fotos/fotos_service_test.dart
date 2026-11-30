import 'package:automarket_v2/services/fotos_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_fotos_backend.dart';

String _url(String ruta) => 'https://storage.test/$ruta';

void main() {
  test('devuelve las URLs en el orden de «orden»', () async {
    final backend = FakeFotosBackend(filas: const [
      FilaFoto('a1', 'a1/tercera.jpg', 3),
      FilaFoto('a1', 'a1/primera.jpg', 0),
      FilaFoto('a2', 'a2/ajena.jpg', 0),
      FilaFoto('a1', 'a1/segunda.jpg', 1),
    ]);
    final servicio = FotosService.conBackend(backend, armarUrl: _url);

    expect(await servicio.obtenerFotos('a1'), [
      'https://storage.test/a1/primera.jpg',
      'https://storage.test/a1/segunda.jpg',
      'https://storage.test/a1/tercera.jpg',
    ]);
  });

  test('un anuncio sin fotos devuelve una lista vacía', () async {
    final servicio =
        FotosService.conBackend(FakeFotosBackend(), armarUrl: _url);

    expect(await servicio.obtenerFotos('a1'), isEmpty);
  });

  test('un fallo del backend sale como ErrorFotos con texto en español',
      () async {
    final backend = FakeFotosBackend()..errorAlConsultar = Exception('boom');
    final servicio = FotosService.conBackend(backend, armarUrl: _url);

    await expectLater(
      servicio.obtenerFotos('a1'),
      throwsA(isA<ErrorFotos>().having((e) => e.mensaje, 'mensaje', isNotEmpty)),
    );
  });

  test('un ErrorFotos del backend se conserva tal cual', () async {
    final backend = FakeFotosBackend()
      ..errorAlConsultar = const ErrorFotos('Sin permiso');
    final servicio = FotosService.conBackend(backend, armarUrl: _url);

    await expectLater(
      servicio.obtenerFotos('a1'),
      throwsA(isA<ErrorFotos>().having((e) => e.mensaje, 'mensaje', 'Sin permiso')),
    );
  });
}
