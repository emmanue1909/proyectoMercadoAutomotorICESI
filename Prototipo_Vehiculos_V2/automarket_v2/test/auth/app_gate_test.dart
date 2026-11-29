import 'dart:async';

import 'package:automarket_v2/screens/admin_screen.dart';
import 'package:automarket_v2/screens/app_gate.dart';
import 'package:automarket_v2/screens/employee_screen.dart';
import 'package:automarket_v2/screens/login_screen.dart';
import 'package:automarket_v2/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_auth_backend.dart';

const _moduloEmpleado = 'módulo de empleado';
const _moduloAdmin = 'módulo de administración';
const _sinPermiso = 'No tienes permiso para ver esta sección';

void main() {
  late FakeAuthBackend backend;
  late AuthService auth;

  /// Veces que se pidió construir cada módulo protegido.
  late int construccionesEmpleado;
  late int construccionesAdmin;

  setUp(() {
    backend = FakeAuthBackend(fila: filaPrueba());
    auth = AuthService.conBackend(backend);
    construccionesEmpleado = 0;
    construccionesAdmin = 0;
  });

  Widget empleado(BuildContext context) {
    construccionesEmpleado++;
    return const Scaffold(body: Text(_moduloEmpleado));
  }

  Widget administrador(BuildContext context) {
    construccionesAdmin++;
    return const Scaffold(body: Text(_moduloAdmin));
  }

  Future<void> abrir(WidgetTester tester) => tester.pumpWidget(
        MaterialApp(
          home: AppGate(
            auth: auth,
            pantallaEmpleado: empleado,
            pantallaAdministrador: administrador,
          ),
        ),
      );

  /// Abre la app y espera a que termine la comprobación inicial.
  Future<void> arrancar(WidgetTester tester) async {
    await abrir(tester);
    await tester.pumpAndSettle();
  }

  Future<void> llenarLogin(
    WidgetTester tester, {
    String contrasena = contrasenaPrueba,
  }) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Correo'),
      correoPrueba,
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Contraseña'),
      contrasena,
    );
  }

  Future<void> enviarLogin(
    WidgetTester tester, {
    String contrasena = contrasenaPrueba,
  }) async {
    await llenarLogin(tester, contrasena: contrasena);
    await tester.tap(find.text('Iniciar sesión'));
    await tester.pumpAndSettle();
  }

  void esperarNingunModulo() {
    expect(construccionesEmpleado, 0);
    expect(construccionesAdmin, 0);
  }

  void esperarLogin() {
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text(_moduloEmpleado, skipOffstage: false), findsNothing);
    expect(find.text(_moduloAdmin, skipOffstage: false), findsNothing);
  }

  NavigatorState navegador(WidgetTester tester) =>
      tester.state<NavigatorState>(find.byType(Navigator));

  group('Arranque y recuperación', () {
    testWidgets('CP-3: mientras comprueba solo hay un indicador de carga',
        (tester) async {
      backend.idSesion = idPrueba;
      final espera = backend.esperaAlLeerFila = Completer<void>();
      await abrir(tester);

      // Desde el primer cuadro.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      esperarNingunModulo();

      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      esperarNingunModulo();

      espera.complete();
      await tester.pumpAndSettle();
      expect(find.text(_moduloEmpleado), findsOneWidget);
    });

    testWidgets('CA-5: sin sesión se ve el login y no se construye nada',
        (tester) async {
      await arrancar(tester);

      esperarLogin();
      esperarNingunModulo();
    });

    testWidgets('CP-1: sesión de empleado abre solo su módulo',
        (tester) async {
      backend.idSesion = idPrueba;
      await arrancar(tester);

      expect(find.text(_moduloEmpleado), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(construccionesAdmin, 0);
    });

    testWidgets('CP-1: sesión de administrador abre solo su módulo',
        (tester) async {
      backend.idSesion = idPrueba;
      backend.fila = filaPrueba(rol: 'administrador');
      await arrancar(tester);

      expect(find.text(_moduloAdmin), findsOneWidget);
      expect(construccionesEmpleado, 0);
    });

    final rechazadas = <String, Map<String, dynamic>>{
      'CP-4: cuenta desactivada': filaPrueba(activo: false),
      'rol no reconocido': filaPrueba(rol: 'Particular'),
    };
    rechazadas.forEach((nombre, fila) {
      testWidgets('$nombre: va al login sin construir módulos',
          (tester) async {
        backend.idSesion = idPrueba;
        backend.fila = fila;
        await arrancar(tester);

        esperarLogin();
        esperarNingunModulo();
        expect(backend.idSesion, isNull);
      });
    });

    testWidgets('CP-5: sin conexión muestra el error y permite reintentar',
        (tester) async {
      backend.idSesion = idPrueba;
      backend.errorAlLeerFila =
          const ErrorAutenticacion(TipoErrorAuth.sinConexion);
      await arrancar(tester);

      expect(find.textContaining('Revisa tu conexión'), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      esperarNingunModulo();

      // Un reintento que vuelve a fallar sigue sin dar acceso.
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();
      expect(find.text('Reintentar'), findsOneWidget);
      esperarNingunModulo();

      backend.errorAlLeerFila = null;
      final espera = backend.esperaAlLeerFila = Completer<void>();
      await tester.tap(find.text('Reintentar'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Reintentar'), findsNothing);

      espera.complete();
      await tester.pumpAndSettle();
      expect(find.text(_moduloEmpleado), findsOneWidget);
    });

    testWidgets('un error desconocido no atribuye causa ni muestra detalles',
        (tester) async {
      backend.errorAlConsultarSesion = Exception('detalle técnico');
      await arrancar(tester);

      expect(find.text('No se pudo verificar tu sesión'), findsOneWidget);
      expect(find.textContaining('detalle técnico'), findsNothing);
      esperarNingunModulo();
    });

    testWidgets('no falla si se retira mientras comprueba', (tester) async {
      backend.idSesion = idPrueba;
      final espera = backend.esperaAlLeerFila = Completer<void>();
      await abrir(tester);
      await tester.pump();

      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      espera.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('RNF-02: la pantalla de error cabe en 360 px', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      backend.errorAlConsultarSesion =
          const ErrorAutenticacion(TipoErrorAuth.sinConexion);

      await arrancar(tester);
      expect(find.text('Reintentar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Login a través de AppGate', () {
    testWidgets('LoginScreen recibe la misma instancia de AuthService',
        (tester) async {
      await arrancar(tester);

      final login = tester.widget<LoginScreen>(find.byType(LoginScreen));
      expect(identical(login.auth, auth), isTrue);
    });

    testWidgets('CA-1: el empleado entra a su módulo sin rutas nuevas',
        (tester) async {
      await arrancar(tester);
      await enviarLogin(tester);

      expect(find.text(_moduloEmpleado), findsOneWidget);
      expect(find.byType(LoginScreen, skipOffstage: false), findsNothing);
      expect(construccionesAdmin, 0);
      expect(navegador(tester).canPop(), isFalse);
    });

    testWidgets('CA-2: el administrador entra a la gestión', (tester) async {
      backend.fila = filaPrueba(rol: 'administrador');
      await arrancar(tester);
      await enviarLogin(tester);

      expect(find.text(_moduloAdmin), findsOneWidget);
      expect(construccionesEmpleado, 0);
    });

    testWidgets('CA-3: un login fallido sigue en el login con su aviso',
        (tester) async {
      await arrancar(tester);
      await enviarLogin(tester, contrasena: 'otra');

      esperarLogin();
      esperarNingunModulo();
      expect(find.text('Correo o contraseña incorrectos'), findsOneWidget);
    });

    testWidgets('LoginScreen sigue montada mientras se envía', (tester) async {
      await arrancar(tester);
      final antes = tester.state(find.byType(LoginScreen));
      backend.fila = filaPrueba(activo: false);
      final espera = backend.esperaAlLeerFila = Completer<void>();

      await llenarLogin(tester);
      await tester.tap(find.text('Iniciar sesión'));
      await tester.pump();

      // El proveedor ya abrió la sesión, pero la fila no se ha validado.
      expect(backend.idSesion, idPrueba);
      expect(find.text('Ingresando…'), findsOneWidget);
      expect(identical(tester.state(find.byType(LoginScreen)), antes), isTrue);
      esperarNingunModulo();

      espera.complete();
      await tester.pumpAndSettle();
      expect(identical(tester.state(find.byType(LoginScreen)), antes), isTrue);
      expect(find.text('Tu cuenta está desactivada'), findsOneWidget);
      esperarNingunModulo();
    });
  });

  group('Cierre de sesión', () {
    setUp(() => backend.idSesion = idPrueba);

    testWidgets('CA-6: vuelve al login y «atrás» no recupera el módulo',
        (tester) async {
      await arrancar(tester);

      await auth.cerrarSesion();
      await tester.pumpAndSettle();

      esperarLogin();
      expect(find.byType(LoginScreen, skipOffstage: false), findsOneWidget);
      expect(auth.estadoSesion, EstadoSesion.sinSesion);
      expect(navegador(tester).canPop(), isFalse);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      esperarLogin();
    });

    testWidgets('quita las rutas, los diálogos y los SnackBars',
        (tester) async {
      await arrancar(tester);
      final contexto = tester.element(find.text(_moduloEmpleado));
      ScaffoldMessenger.of(contexto)
        ..showSnackBar(const SnackBar(content: Text('primer aviso')))
        ..showSnackBar(const SnackBar(content: Text('segundo aviso')));
      navegador(tester).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('ruta protegida')),
        ),
      );
      await tester.pumpAndSettle();
      showDialog<void>(
        context: tester.element(find.text('ruta protegida')),
        barrierDismissible: false,
        builder: (_) => const AlertDialog(title: Text('diálogo abierto')),
      );
      await tester.pumpAndSettle();

      await auth.cerrarSesion();
      await tester.pumpAndSettle();

      esperarLogin();
      expect(find.text('diálogo abierto'), findsNothing);
      expect(find.text('ruta protegida', skipOffstage: false), findsNothing);
      expect(find.textContaining('aviso'), findsNothing);
      expect(navegador(tester).canPop(), isFalse);
    });

    testWidgets('si el proveedor termina la sesión, bloquea sin que se pida',
        (tester) async {
      await arrancar(tester);
      showDialog<void>(
        context: tester.element(find.text(_moduloEmpleado)),
        barrierDismissible: false,
        builder: (_) => const AlertDialog(title: Text('diálogo abierto')),
      );
      await tester.pumpAndSettle();

      backend.terminarSesion();
      await tester.pumpAndSettle();

      expect(auth.estadoSesion, EstadoSesion.sinSesion);
      expect(auth.rolActual, isNull);
      expect(find.text('diálogo abierto'), findsNothing);
      esperarLogin();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      esperarLogin();
    });

    testWidgets('un cierre fallido conserva el módulo y la navegación',
        (tester) async {
      await arrancar(tester);
      showDialog<void>(
        context: tester.element(find.text(_moduloEmpleado)),
        builder: (_) => const AlertDialog(title: Text('diálogo abierto')),
      );
      await tester.pumpAndSettle();
      backend.errorAlCerrar =
          const ErrorAutenticacion(TipoErrorAuth.sinConexion);

      await expectLater(
        auth.cerrarSesion(),
        throwsA(isA<ErrorAutenticacion>()),
      );
      await tester.pumpAndSettle();

      expect(auth.estadoSesion, EstadoSesion.autenticado);
      expect(find.text('diálogo abierto'), findsOneWidget);
      expect(
        find.text(_moduloEmpleado, skipOffstage: false),
        findsOneWidget,
      );
      expect(find.byType(LoginScreen), findsNothing);
    });

    testWidgets('después se puede entrar con otro rol', (tester) async {
      await arrancar(tester);
      await auth.cerrarSesion();
      await tester.pumpAndSettle();

      backend.fila = filaPrueba(rol: 'administrador');
      await enviarLogin(tester);

      expect(find.text(_moduloAdmin), findsOneWidget);
      expect(find.text(_moduloEmpleado), findsNothing);
    });
  });

  group('GuardiaRol', () {
    Future<void> abrirGuardia(
      WidgetTester tester,
      RolUsuario requerido,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: GuardiaRol(
            auth: auth,
            rolRequerido: requerido,
            builder: requerido == RolUsuario.empleado
                ? empleado
                : administrador,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> entrarComo(String rol) {
      backend.fila = filaPrueba(rol: rol);
      return auth.iniciarSesion(
        correo: correoPrueba,
        contrasena: contrasenaPrueba,
      );
    }

    testWidgets('F-02 CA-7: un empleado no accede a la gestión',
        (tester) async {
      await entrarComo('empleado');
      await abrirGuardia(tester, RolUsuario.administrador);

      expect(find.text(_sinPermiso), findsOneWidget);
      esperarNingunModulo();
    });

    testWidgets('el administrador accede a la gestión', (tester) async {
      await entrarComo('administrador');
      await abrirGuardia(tester, RolUsuario.administrador);

      expect(find.text(_moduloAdmin), findsOneWidget);
      expect(find.text(_sinPermiso), findsNothing);
    });

    testWidgets('el administrador no accede al módulo de empleado',
        (tester) async {
      await entrarComo('administrador');
      await abrirGuardia(tester, RolUsuario.empleado);

      expect(find.text(_sinPermiso), findsOneWidget);
      esperarNingunModulo();
    });

    for (final requerido in RolUsuario.values) {
      testWidgets('sin sesión no se accede a ${requerido.name}',
          (tester) async {
        await abrirGuardia(tester, requerido);

        expect(find.text(_sinPermiso), findsOneWidget);
        esperarNingunModulo();
      });

      testWidgets('con un rol no válido no se accede a ${requerido.name}',
          (tester) async {
        await expectLater(
          entrarComo('Particular'),
          throwsA(isA<ErrorAutenticacion>()),
        );
        await abrirGuardia(tester, requerido);

        expect(find.text(_sinPermiso), findsOneWidget);
        esperarNingunModulo();
      });
    }

    testWidgets('retira el módulo cuando se cierra la sesión', (tester) async {
      await entrarComo('administrador');
      await abrirGuardia(tester, RolUsuario.administrador);

      await auth.cerrarSesion();
      await tester.pumpAndSettle();

      expect(find.text(_moduloAdmin), findsNothing);
      expect(find.text(_sinPermiso), findsOneWidget);
    });
  });

  // No se dibujan: sus widgets compartidos no son de este módulo. La relación
  // entre cada rol y su destino se prueba arriba con pantallas sustitutas.
  testWidgets('los destinos por defecto son las pantallas de cada rol',
      (tester) async {
    await tester.pumpWidget(const SizedBox());
    final contexto = tester.element(find.byType(SizedBox));
    const porDefecto = AppGate();

    expect(porDefecto.pantallaEmpleado(contexto), isA<EmployeeScreen>());
    expect(porDefecto.pantallaAdministrador(contexto), isA<AdminScreen>());
  });
}
