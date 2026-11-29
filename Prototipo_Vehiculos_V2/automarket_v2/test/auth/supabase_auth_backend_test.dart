/// Pruebas de [SupabaseAuthBackend] con el SDK real contra un servidor falso
/// en este mismo equipo. No usan red externa, `.env` ni un proyecto de
/// Supabase, y por eso no demuestran que el proyecto real esté bien montado.
library;

import 'dart:convert';
import 'dart:io';

import 'package:automarket_v2/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fake_auth_backend.dart';

typedef Respuesta = ({int estado, Object? cuerpo});

/// Responde como las rutas de Auth y de la base que usa la aplicación.
class ServidorFalso {
  ServidorFalso._(this._servidor) {
    _servidor.listen(_atender);
  }

  static Future<ServidorFalso> abrir() async => ServidorFalso._(
        await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
      );

  final HttpServer _servidor;

  String get url => 'http://127.0.0.1:${_servidor.port}';

  Respuesta clave = (estado: 200, cuerpo: sesion());
  Respuesta renovacion = (estado: 200, cuerpo: sesion());
  Respuesta salida = (estado: 204, cuerpo: null);
  Respuesta filas = (estado: 200, cuerpo: [filaPrueba()]);

  /// «MÉTODO ruta?consulta» de cada petición recibida.
  final List<String> peticiones = [];
  final List<String> cuerpos = [];
  final List<String?> autorizaciones = [];

  Future<void> _atender(HttpRequest peticion) async {
    final uri = peticion.uri;
    peticiones.add('${peticion.method} $uri');
    autorizaciones.add(peticion.headers.value('authorization'));
    cuerpos.add(await utf8.decoder.bind(peticion).join());

    final Respuesta respuesta;
    if (uri.path == '/auth/v1/token') {
      respuesta = uri.queryParameters['grant_type'] == 'password'
          ? clave
          : renovacion;
    } else if (uri.path == '/auth/v1/logout') {
      respuesta = salida;
    } else if (uri.path == '/rest/v1/usuarios') {
      respuesta = filas;
    } else {
      respuesta = (estado: 404, cuerpo: {'msg': 'ruta no esperada'});
    }

    peticion.response.statusCode = respuesta.estado;
    peticion.response.headers
      ..contentType = ContentType.json
      ..set('x-supabase-api-version', '2024-01-01');
    if (respuesta.cuerpo != null) {
      peticion.response.write(jsonEncode(respuesta.cuerpo));
    }
    await peticion.response.close();
  }

  Future<void> cerrar() => _servidor.close(force: true);
}

/// Sesión con la forma que entrega Auth. El token no está firmado.
Map<String, dynamic> sesion({Duration vence = const Duration(hours: 1)}) {
  String parte(Map<String, dynamic> datos) =>
      base64Url.encode(utf8.encode(jsonEncode(datos))).replaceAll('=', '');
  final exp = DateTime.now().add(vence).millisecondsSinceEpoch ~/ 1000;
  return {
    'access_token': '${parte({'alg': 'HS256', 'typ': 'JWT'})}.'
        '${parte({'sub': idPrueba, 'exp': exp})}.firma',
    'token_type': 'bearer',
    'expires_in': vence.inSeconds,
    'expires_at': exp,
    'refresh_token': 'token-de-renovacion',
    'user': {
      'id': idPrueba,
      'aud': 'authenticated',
      'role': 'authenticated',
      'email': correoPrueba,
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'created_at': '2026-01-01T00:00:00Z',
    },
  };
}

Respuesta errorDeAuth(int estado, String codigo) =>
    (estado: estado, cuerpo: {'code': codigo, 'msg': 'detalle del servidor'});

Matcher fallaCon(TipoErrorAuth tipo) => throwsA(
      isA<ErrorAutenticacion>().having((e) => e.tipo, 'tipo', tipo),
    );

void main() {
  late ServidorFalso servidor;
  late SupabaseClient cliente;
  late SupabaseAuthBackend backend;
  late AuthService auth;

  setUp(() async {
    servidor = await ServidorFalso.abrir();
    cliente = SupabaseClient(
      servidor.url,
      'llave-de-prueba',
      authOptions: const AuthClientOptions(
        autoRefreshToken: false,
        authFlowType: AuthFlowType.implicit,
      ),
      // Sin reintentos, para no esperar las pausas del SDK.
      postgrestOptions: const PostgrestClientOptions(retryEnabled: false),
    );
    backend = SupabaseAuthBackend(cliente: () => cliente);
    auth = AuthService.conBackend(backend);
  });

  tearDown(() async {
    await cliente.dispose();
    await servidor.cerrar();
  });

  Future<void> entrar() =>
      auth.iniciarSesion(correo: correoPrueba, contrasena: contrasenaPrueba);

  /// Deja en el cliente una sesión guardada, como al reabrir la app.
  Future<void> conSesionGuardada({
    Duration vence = const Duration(hours: 1),
  }) =>
      cliente.auth.setInitialSession(jsonEncode(sesion(vence: vence)));

  group('Inicio de sesión', () {
    test('CA-1: autentica con clave y lee solo la fila de su uuid', () async {
      await entrar();

      expect(auth.rolActual, RolUsuario.empleado);
      expect(auth.usuarioActual?.id, idPrueba);
      expect(servidor.peticiones, hasLength(2));
      expect(servidor.peticiones[0],
          'POST /auth/v1/token?grant_type=password');
      expect(jsonDecode(servidor.cuerpos[0]),
          containsPair('email', correoPrueba));

      final consulta = Uri.parse(servidor.peticiones[1].split(' ')[1]);
      expect(consulta.path, '/rest/v1/usuarios');
      expect(consulta.queryParameters['id'], 'eq.$idPrueba');
      expect(
        consulta.queryParameters['select']!.split(',').map((c) => c.trim()),
        containsAll(['id', 'rol', 'activo']),
      );
      // La fila se pide con el token de la sesión, no solo con la llave.
      expect(
        servidor.autorizaciones[1],
        'Bearer ${cliente.auth.currentSession!.accessToken}',
      );
    });

    test('no hace ninguna llamada de registro de cuentas', () async {
      await entrar();
      await auth.cerrarSesion();
      expect(servidor.peticiones.where((p) => p.contains('signup')), isEmpty);
    });

    test('CA-3: credenciales incorrectas', () async {
      servidor.clave = errorDeAuth(400, 'invalid_credentials');
      await expectLater(
        entrar(),
        fallaCon(TipoErrorAuth.credencialesIncorrectas),
      );
      expect(auth.estadoSesion, EstadoSesion.sinSesion);
    });

    test('otro rechazo de Auth es «inesperado»', () async {
      servidor.clave = errorDeAuth(400, 'email_not_confirmed');
      await expectLater(entrar(), fallaCon(TipoErrorAuth.inesperado));
    });

    test('un error 500 no se presenta como falta de conexión', () async {
      servidor.clave = errorDeAuth(500, 'unexpected_failure');
      await expectLater(entrar(), fallaCon(TipoErrorAuth.inesperado));
    });

    test('CA-8: sin servidor es «sin conexión»', () async {
      await servidor.cerrar();
      await expectLater(entrar(), fallaCon(TipoErrorAuth.sinConexion));
      expect(auth.estadoSesion, EstadoSesion.sinSesion);
    });

    test('CA-4: la cuenta desactivada no entra y su sesión se cierra',
        () async {
      servidor.filas = (estado: 200, cuerpo: [filaPrueba(activo: false)]);
      await expectLater(entrar(), fallaCon(TipoErrorAuth.cuentaDesactivada));

      expect(cliente.auth.currentSession, isNull);
      expect(servidor.peticiones.last, startsWith('POST /auth/v1/logout'));
    });

    test('sin fila visible no entra y su sesión se cierra', () async {
      servidor.filas = (estado: 200, cuerpo: <Object>[]);
      await expectLater(entrar(), fallaCon(TipoErrorAuth.sinAcceso));
      expect(cliente.auth.currentSession, isNull);
    });

    test('un error de la base es «inesperado» y descarta la sesión', () async {
      servidor.filas =
          (estado: 403, cuerpo: {'code': '42501', 'message': 'sin permiso'});
      await expectLater(entrar(), fallaCon(TipoErrorAuth.inesperado));
      expect(cliente.auth.currentSession, isNull);
    });
  });

  group('Sesión guardada', () {
    test('sin sesión devuelve null sin llamar al servidor', () async {
      expect(await backend.idSesionActual(), isNull);
      expect(servidor.peticiones, isEmpty);
    });

    test('CP-1: con sesión vigente se recupera sin pedir la clave', () async {
      await conSesionGuardada();
      await auth.restaurarSesion();

      expect(auth.rolActual, RolUsuario.empleado);
      expect(servidor.peticiones, hasLength(1));
      expect(servidor.peticiones.single, startsWith('GET /rest/v1/usuarios'));
    });

    test('una sesión vencida se renueva antes de leer la fila', () async {
      await conSesionGuardada(vence: const Duration(hours: -1));
      await auth.restaurarSesion();

      expect(auth.estadoSesion, EstadoSesion.autenticado);
      expect(servidor.peticiones.first,
          'POST /auth/v1/token?grant_type=refresh_token');
    });

    test('una sesión que el servidor rechaza termina sin sesión', () async {
      await conSesionGuardada(vence: const Duration(hours: -1));
      servidor.renovacion = errorDeAuth(400, 'refresh_token_not_found');

      await auth.restaurarSesion();

      expect(auth.estadoSesion, EstadoSesion.sinSesion);
      expect(cliente.auth.currentSession, isNull);
      expect(servidor.peticiones.where((p) => p.contains('/rest/')), isEmpty);
    });

    test('CP-5: sin conexión al leer la fila conserva la sesión', () async {
      await conSesionGuardada();
      await servidor.cerrar();

      await expectLater(
        auth.restaurarSesion(),
        fallaCon(TipoErrorAuth.sinConexion),
      );
      expect(auth.estadoSesion, EstadoSesion.sinSesion);
      expect(cliente.auth.currentSession, isNotNull);
    });

    test(
      'sin conexión al renovar una sesión vencida la conserva',
      () async {
        await conSesionGuardada(vence: const Duration(hours: -1));
        await servidor.cerrar();

        await expectLater(
          backend.idSesionActual(),
          fallaCon(TipoErrorAuth.sinConexion),
        );
        expect(cliente.auth.currentSession, isNotNull);
      },
      // El SDK reintenta la renovación durante varios segundos.
      timeout: const Timeout(Duration(seconds: 60)),
    );

    test('CP-4: una cuenta desactivada no se recupera', () async {
      await conSesionGuardada();
      servidor.filas = (estado: 200, cuerpo: [filaPrueba(activo: false)]);

      await auth.restaurarSesion();

      expect(auth.estadoSesion, EstadoSesion.sinSesion);
      expect(cliente.auth.currentSession, isNull);
    });
  });

  group('Cierre de sesión', () {
    setUp(() => entrar());

    test('CA-6: cierra en el cliente y avisa al servidor', () async {
      await auth.cerrarSesion();

      expect(auth.estadoSesion, EstadoSesion.sinSesion);
      expect(cliente.auth.currentSession, isNull);
      expect(servidor.peticiones.last, startsWith('POST /auth/v1/logout'));
      // Solo esta sesión: no expulsa los demás dispositivos de la cuenta.
      expect(servidor.peticiones.last, contains('scope=local'));
    });

    test('si el SDK cierra la sesión por fuera, el servicio la retira',
        () async {
      final cambios = <EstadoSesion>[];
      auth.cambiosSesion.listen(cambios.add);

      // No pasa por AuthService: igual que otra pestaña o un token revocado.
      await cliente.auth.signOut();
      await pumpEventQueue();

      expect(auth.estadoSesion, EstadoSesion.sinSesion);
      expect(auth.usuarioActual, isNull);
      expect(auth.rolActual, isNull);
      expect(cambios, [EstadoSesion.sinSesion]);
    });

    test('sin conexión, la sesión local se cierra de todas formas', () async {
      await servidor.cerrar();

      await auth.cerrarSesion();

      expect(auth.estadoSesion, EstadoSesion.sinSesion);
      expect(cliente.auth.currentSession, isNull);
    });
  });
}
