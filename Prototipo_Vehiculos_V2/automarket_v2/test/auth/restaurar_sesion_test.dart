import 'dart:async';

import 'package:automarket_v2/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_auth_backend.dart';

void main() {
  late FakeAuthBackend backend;
  late AuthService auth;
  late List<EstadoSesion> cambios;

  setUp(() {
    // El proveedor conserva una sesión de una ejecución anterior.
    backend = FakeAuthBackend(fila: filaPrueba(), idSesion: idPrueba);
    auth = AuthService.conBackend(backend);
    cambios = [];
    auth.cambiosSesion.listen(cambios.add);
  });

  /// «ok» o el nombre del [TipoErrorAuth] con el que terminó la operación.
  Future<String> resultado(Future<void> operacion) => operacion.then(
        (_) => 'ok',
        onError: (Object error) => (error as ErrorAutenticacion).tipo.name,
      );

  void esperarSinAcceso() {
    expect(auth.estadoSesion, EstadoSesion.sinSesion);
    expect(auth.usuarioActual, isNull);
    expect(auth.rolActual, isNull);
  }

  test('CP-1: una sesión válida se recupera sin pedir credenciales', () async {
    backend.fila = filaPrueba(rol: 'administrador');
    await auth.restaurarSesion();
    await pumpEventQueue();

    expect(auth.estadoSesion, EstadoSesion.autenticado);
    expect(auth.rolActual, RolUsuario.administrador);
    expect(auth.usuarioActual?.id, idPrueba);
    expect(backend.intentosDeInicio, 0);
    expect(cambios, [EstadoSesion.autenticado]);
  });

  test('no publica «autenticado» antes de validar la fila', () async {
    final espera = backend.esperaAlLeerFila = Completer<void>();
    final restauracion = auth.restaurarSesion();
    await pumpEventQueue();
    esperarSinAcceso();

    espera.complete();
    await restauracion;
    expect(auth.estadoSesion, EstadoSesion.autenticado);
  });

  test('CP-2: sin sesión en el proveedor queda sin acceso', () async {
    backend.idSesion = null;
    await auth.restaurarSesion();
    await pumpEventQueue();

    esperarSinAcceso();
    expect(cambios, isEmpty);
    expect(backend.cierres, 0);
  });

  test('CP-2: después de cerrar sesión no hay nada que recuperar', () async {
    await auth.restaurarSesion();
    await auth.cerrarSesion();

    // Un servicio nuevo sobre el mismo proveedor equivale a reabrir la app.
    auth = AuthService.conBackend(backend);
    await auth.restaurarSesion();
    esperarSinAcceso();
  });

  group('Una cuenta que no puede entrar cierra la sesión (CP-4)', () {
    final casos = <String, Map<String, dynamic>? Function()>{
      'cuenta desactivada': () => filaPrueba(activo: false),
      'sin fila': () => null,
      'sin activo': () => filaPrueba()..remove('activo'),
      'sin rol': () => filaPrueba()..remove('rol'),
      'rol desconocido': () => filaPrueba(rol: 'Particular'),
      'id de otra cuenta': () => filaPrueba()..['id'] = 'otro-uuid',
    };

    casos.forEach((nombre, crearFila) {
      test(nombre, () async {
        backend.fila = crearFila();
        await auth.restaurarSesion();
        await pumpEventQueue();

        esperarSinAcceso();
        expect(cambios, isEmpty);
        expect(backend.idSesion, isNull);
      });
    });
  });

  group('Si no se puede verificar: sin acceso y con la sesión guardada', () {
    test('CP-5: sin conexión al leer la fila; al reintentar entra', () async {
      backend.errorAlLeerFila =
          const ErrorAutenticacion(TipoErrorAuth.sinConexion);
      expect(await resultado(auth.restaurarSesion()), 'sinConexion');
      esperarSinAcceso();
      expect(backend.idSesion, idPrueba);
      expect(backend.cierres, 0);

      backend.errorAlLeerFila = null;
      await auth.restaurarSesion();
      expect(auth.estadoSesion, EstadoSesion.autenticado);
    });

    test('falla la consulta de la sesión', () async {
      backend.errorAlConsultarSesion = Exception('detalle técnico');
      expect(await resultado(auth.restaurarSesion()), 'inesperado');
      esperarSinAcceso();
      expect(backend.cierres, 0);
    });

    test('retira el acceso que ya se había dado', () async {
      await auth.restaurarSesion();
      await pumpEventQueue();
      cambios.clear();

      backend.errorAlLeerFila = StateError('detalle técnico');
      expect(await resultado(auth.restaurarSesion()), 'inesperado');
      await pumpEventQueue();

      esperarSinAcceso();
      expect(cambios, [EstadoSesion.sinSesion]);
    });
  });

  group('Carreras con el cierre de sesión', () {
    test('un cierre pedido durante la recuperación impide el acceso', () async {
      final espera = backend.esperaAlLeerFila = Completer<void>();
      final restauracion = resultado(auth.restaurarSesion());
      await pumpEventQueue();

      final cierre = resultado(auth.cerrarSesion());
      espera.complete();
      expect(await Future.wait([restauracion, cierre]), ['ok', 'ok']);
      await pumpEventQueue();

      esperarSinAcceso();
      expect(cambios, isEmpty);
      expect(backend.idSesion, isNull);
    });

    test('tampoco lo da si además falla el cierre', () async {
      final espera = backend.esperaAlLeerFila = Completer<void>();
      backend.errorAlCerrar =
          const ErrorAutenticacion(TipoErrorAuth.sinConexion);
      final restauracion = resultado(auth.restaurarSesion());
      await pumpEventQueue();

      final cierre = resultado(auth.cerrarSesion());
      espera.complete();
      expect(
        await Future.wait([restauracion, cierre]),
        ['ok', 'sinConexion'],
      );
      await pumpEventQueue();

      esperarSinAcceso();
      expect(cambios, isEmpty);
    });
  });

  group('El proveedor termina la sesión mientras se valida la cuenta', () {
    test('al recuperar, no llega a dar acceso', () async {
      final espera = backend.esperaAlLeerFila = Completer<void>();
      final restauracion = resultado(auth.restaurarSesion());
      await pumpEventQueue();

      backend.terminarSesion();
      await pumpEventQueue();
      espera.complete();

      expect(await restauracion, 'ok');
      await pumpEventQueue();
      esperarSinAcceso();
      expect(cambios, isEmpty);
    });

    test('al iniciar sesión, no llega a dar acceso', () async {
      final espera = backend.esperaAlLeerFila = Completer<void>();
      final envio = resultado(
        auth.iniciarSesion(correo: correoPrueba, contrasena: contrasenaPrueba),
      );
      await pumpEventQueue();

      backend.terminarSesion();
      await pumpEventQueue();
      espera.complete();

      expect(await envio, 'inesperado');
      await pumpEventQueue();
      esperarSinAcceso();
      expect(cambios, isEmpty);
    });
  });

  test('sin Supabase inicializado, el servicio compartido no da acceso',
      () async {
    expect(await resultado(AuthService().restaurarSesion()), 'inesperado');
    expect(AuthService().estadoSesion, EstadoSesion.sinSesion);
    expect(AuthService().usuarioActual, isNull);
  });
}
