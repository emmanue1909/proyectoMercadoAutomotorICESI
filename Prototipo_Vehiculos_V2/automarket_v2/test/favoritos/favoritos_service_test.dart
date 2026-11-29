import 'package:automarket_v2/models/favorito_anuncio.dart';
import 'package:automarket_v2/services/favoritos_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_favoritos_backend.dart';

FavoritosService _servicio(FakeFavoritosBackend backend,
        {String? usuario = usuarioPrueba}) =>
    FavoritosService.conBackend(backend, usuarioId: () => usuario);

void main() {
  group('obtenerIds', () {
    test('devuelve los favoritos de la cuenta y no los de otra', () async {
      final backend = FakeFavoritosBackend(inicial: {
        usuarioPrueba: {anuncioA},
        'otra-cuenta': {anuncioB},
      });

      expect(await _servicio(backend).obtenerIds(), {anuncioA});
    });

    test('sin favoritos devuelve un conjunto vacío', () async {
      expect(await _servicio(FakeFavoritosBackend()).obtenerIds(), isEmpty);
    });

    test('el conjunto devuelto no se puede modificar', () async {
      final ids = await _servicio(FakeFavoritosBackend()).obtenerIds();
      expect(() => ids.add(anuncioA), throwsUnsupportedError);
    });

    test('sin sesión falla y no consulta la base', () async {
      final backend = FakeFavoritosBackend();
      await expectLater(
        _servicio(backend, usuario: null).obtenerIds(),
        throwsA(isA<ErrorFavoritos>()),
      );
      expect(backend.consultas, 0);
    });

    test('si la consulta falla informa ErrorFavoritos y reintenta después',
        () async {
      final backend = FakeFavoritosBackend(inicial: {
        usuarioPrueba: {anuncioA},
      })..errorAlConsultar = const ErrorFavoritos('sin conexión');
      final servicio = _servicio(backend);

      await expectLater(servicio.obtenerIds(), throwsA(isA<ErrorFavoritos>()));

      backend.errorAlConsultar = null;
      expect(await servicio.obtenerIds(), {anuncioA});
    });
  });

  group('alternar', () {
    test('agrega cuando no existe', () async {
      final backend = FakeFavoritosBackend();
      final servicio = _servicio(backend);

      await servicio.alternar(anuncioA);

      expect(backend.filas[usuarioPrueba], {anuncioA});
      expect(await servicio.obtenerIds(), {anuncioA});
      expect(backend.altas, 1);
      expect(backend.bajas, 0);
    });

    test('quita cuando ya existe', () async {
      final backend = FakeFavoritosBackend(inicial: {
        usuarioPrueba: {anuncioA, anuncioB},
      });
      final servicio = _servicio(backend);

      await servicio.alternar(anuncioA);

      expect(backend.filas[usuarioPrueba], {anuncioB});
      expect(await servicio.obtenerIds(), {anuncioB});
      expect(backend.bajas, 1);
      expect(backend.altas, 0);
    });

    test('alternar dos veces deja el estado original', () async {
      final backend = FakeFavoritosBackend();
      final servicio = _servicio(backend);

      await servicio.alternar(anuncioA);
      await servicio.alternar(anuncioA);

      expect(await servicio.obtenerIds(), isEmpty);
      expect(backend.filas[usuarioPrueba], isEmpty);
    });

    test('sin sesión falla y no escribe', () async {
      final backend = FakeFavoritosBackend();
      await expectLater(
        _servicio(backend, usuario: null).alternar(anuncioA),
        throwsA(isA<ErrorFavoritos>()),
      );
      expect(backend.altas + backend.bajas, 0);
    });

    test('si agregar falla, la memoria no cambia', () async {
      final backend = FakeFavoritosBackend()
        ..errorAlAgregar = const ErrorFavoritos('falló');
      final servicio = _servicio(backend);

      await expectLater(
          servicio.alternar(anuncioA), throwsA(isA<ErrorFavoritos>()));

      expect(await servicio.obtenerIds(), isEmpty);
    });

    test('si quitar falla, la memoria conserva el favorito', () async {
      final backend = FakeFavoritosBackend(inicial: {
        usuarioPrueba: {anuncioA},
      })..errorAlQuitar = const ErrorFavoritos('falló');
      final servicio = _servicio(backend);

      await expectLater(
          servicio.alternar(anuncioA), throwsA(isA<ErrorFavoritos>()));

      expect(await servicio.obtenerIds(), {anuncioA});
    });

    test('dos alternar seguidos sin esperar no se cruzan', () async {
      final backend = FakeFavoritosBackend();
      final servicio = _servicio(backend);

      final primero = servicio.alternar(anuncioA);
      final segundo = servicio.alternar(anuncioA);
      await Future.wait([primero, segundo]);

      expect(await servicio.obtenerIds(), isEmpty);
      expect(backend.altas, 1);
      expect(backend.bajas, 1);
    });
  });

  group('memoria', () {
    test('obtenerIds repetido consulta la base una sola vez', () async {
      final backend = FakeFavoritosBackend(inicial: {
        usuarioPrueba: {anuncioA},
      });
      final servicio = _servicio(backend);

      await servicio.obtenerIds();
      await servicio.obtenerIds();
      await servicio.obtenerIds();

      expect(backend.consultas, 1);
    });

    test('alternar actualiza la memoria sin una nueva consulta', () async {
      final backend = FakeFavoritosBackend();
      final servicio = _servicio(backend);

      await servicio.obtenerIds();
      await servicio.alternar(anuncioA);
      final ids = await servicio.obtenerIds();

      expect(ids, {anuncioA});
      expect(backend.consultas, 1);
    });

    test('alternar sin haber consultado antes consulta una sola vez',
        () async {
      final backend = FakeFavoritosBackend();
      final servicio = _servicio(backend);

      await servicio.alternar(anuncioA);
      await servicio.alternar(anuncioB);
      await servicio.obtenerIds();

      expect(backend.consultas, 1);
    });

    test('otra cuenta no hereda la memoria de la anterior', () async {
      final backend = FakeFavoritosBackend(inicial: {
        usuarioPrueba: {anuncioA},
        'segunda-cuenta': {anuncioB},
      });
      String? actual = usuarioPrueba;
      final servicio =
          FavoritosService.conBackend(backend, usuarioId: () => actual);

      expect(await servicio.obtenerIds(), {anuncioA});
      actual = 'segunda-cuenta';
      expect(await servicio.obtenerIds(), {anuncioB});
      expect(backend.consultas, 2);
    });
  });

  group('FavoritoAnuncio', () {
    test('lee una fila de la tabla', () {
      final fav = FavoritoAnuncio.fromMap({
        'usuario_id': usuarioPrueba,
        'anuncio_id': anuncioA,
        'created_at': '2026-11-29T10:00:00+00:00',
      });

      expect(fav.usuarioId, usuarioPrueba);
      expect(fav.anuncioId, anuncioA);
      expect(fav.creadoEn.toUtc(), DateTime.utc(2026, 11, 29, 10));
    });

    test('una fila incompleta falla en vez de rellenarse', () {
      expect(
        () => FavoritoAnuncio.fromMap({'usuario_id': usuarioPrueba}),
        throwsFormatException,
      );
    });

    test('toMap usa los nombres de columna de la tabla', () {
      final mapa = FavoritoAnuncio(
        usuarioId: usuarioPrueba,
        anuncioId: anuncioA,
        creadoEn: DateTime.utc(2026, 11, 29),
      ).toMap();

      expect(mapa.keys, ['usuario_id', 'anuncio_id', 'created_at']);
    });
  });
}
