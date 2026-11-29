/// Reproduce el fallo de «Cerrar Sesión» con las pantallas, el `AuthService`
/// compartido y el SDK reales. Solo el servidor de Supabase es simulado.
///
/// BLOQUEADA (T-F01-11): `employee_screen.dart` (P4) y `admin_screen.dart`
/// (P3) navegan al login sin cerrar la sesión, así que hoy falla. Para
/// ejecutarla:
///
///   flutter test test/auth/cierre_desde_pantallas_test.dart
///       --dart-define=CIERRE_INTEGRADO=true
///
/// Cuando las dos pantallas llamen a `cerrarSesion`, hay que quitar el `skip`.
library;

// `http` llega con `supabase_flutter`; no se agrega a `pubspec.yaml`.
// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';

import 'package:automarket_v2/screens/admin_screen.dart';
import 'package:automarket_v2/screens/app_gate.dart';
import 'package:automarket_v2/screens/employee_screen.dart';
import 'package:automarket_v2/screens/login_screen.dart';
import 'package:automarket_v2/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'fake_auth_backend.dart';
import 'supabase_auth_backend_test.dart' show sesion;

const bool _cierreIntegrado = bool.fromEnvironment('CIERRE_INTEGRADO');

void main() {
  var rol = 'empleado';
  final peticiones = <String>[];

  Future<http.Response> responder(http.Request peticion) async {
    final ruta = peticion.url.path;
    peticiones.add('${peticion.method} $ruta');
    final (int estado, Object? cuerpo) = switch (ruta) {
      '/auth/v1/token' => (200, sesion()),
      '/auth/v1/logout' => (204, null),
      '/rest/v1/usuarios' => (200, [filaPrueba(rol: rol)]),
      _ => (404, {'msg': 'ruta no esperada'}),
    };
    return http.Response(
      cuerpo == null ? '' : jsonEncode(cuerpo),
      estado,
      headers: {'content-type': 'application/json'},
      request: peticion,
    );
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'http://127.0.0.1:1',
      publishableKey: 'llave-de-prueba',
      httpClient: MockClient(responder),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
        autoRefreshToken: false,
      ),
    );
  });

  /// Deja avanzar al SDK, que trabaja fuera del reloj simulado de la prueba.
  Future<void> esperar(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 40)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// `AppSidebar`, un widget compartido, produce estos dos avisos de diseño en
  /// las pruebas. No tienen que ver con la sesión; cualquier otro sí falla.
  void ignorarAvisosDelMenu() {
    final anterior = FlutterError.onError!;
    FlutterError.onError = (detalle) {
      final texto = detalle.toString();
      final esDelMenu = texto.contains('ListTile background color') ||
          (texto.contains('RenderFlex overflowed') &&
              texto.contains('app_sidebar.dart'));
      if (!esDelMenu) anterior(detalle);
    };
    addTearDown(() => FlutterError.onError = anterior);
  }

  // Una sola prueba para los dos roles: el `AuthService` compartido conserva
  // flujos ligados a la prueba en la que se usó por primera vez.
  testWidgets(
    'CA-6: «Cerrar Sesión» de cada pantalla cierra la sesión y no se recupera',
    (tester) async {
      final manejadorOriginal = FlutterError.onError;
      ignorarAvisosDelMenu();
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final modulos = <String, Type>{
        'empleado': EmployeeScreen,
        'administrador': AdminScreen,
      };
      final obtenido = <String, String>{};

      for (final MapEntry(key: rolDelCaso, value: modulo) in modulos.entries) {
        rol = rolDelCaso;
        // Cada rol empieza sin sesión, aunque el anterior la haya dejado.
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(() => Supabase.instance.client.auth.signOut());
        await esperar(tester);

        await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const AppGate()));
        await esperar(tester);
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Correo'),
          correoPrueba,
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Contraseña'),
          contrasenaPrueba,
        );
        await tester.tap(find.text('Iniciar sesión'));
        await esperar(tester);
        expect(find.byType(modulo), findsOneWidget, reason: 'login $rol');
        peticiones.clear();

        await tester.tap(find.text('Cerrar Sesión'));
        await esperar(tester);

        // Antes que la interfaz: la sesión tiene que estar cerrada de verdad.
        final servicio = AuthService().estadoSesion.name;
        final sdk = Supabase.instance.client.auth.currentSession == null;
        final aviso = peticiones.contains('POST /auth/v1/logout');

        // «Recargar»: un AppGate nuevo vuelve a comprobar la sesión.
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(MaterialApp(key: UniqueKey(), home: const AppGate()));
        await esperar(tester);
        final login = find.byType(LoginScreen).evaluate().length;
        final visibles = find.byType(modulo).evaluate().length;

        obtenido[rolDelCaso] = 'servicio=$servicio, sdkSinSesion=$sdk, '
            'avisoAlServidor=$aviso, alRecargar: login=$login '
            'modulo=$visibles';
      }

      await tester.pumpWidget(const SizedBox());
      FlutterError.onError = manejadorOriginal;

      const cerrada = 'servicio=sinSesion, sdkSinSesion=true, '
          'avisoAlServidor=true, alRecargar: login=1 modulo=0';
      expect(obtenido, {'empleado': cerrada, 'administrador': cerrada});
    },
    skip: !_cierreIntegrado,
  );
}
