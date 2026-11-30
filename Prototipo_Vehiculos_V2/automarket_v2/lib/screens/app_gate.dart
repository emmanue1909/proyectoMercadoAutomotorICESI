import 'dart:async';

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/widgets.dart';
import 'admin_screen.dart';
import 'employee_screen.dart';
import 'login_screen.dart';

/// Decide qué se muestra según la sesión y el rol.
///
/// Cambia su contenido sin abrir rutas, así que volver atrás no recupera una
/// pantalla protegida. Debe ser la primera ruta de la aplicación (`home`).
///
/// Este control solo decide qué muestra la interfaz; no protege el backend.
class AppGate extends StatefulWidget {
  /// Si no se entrega, usa la instancia compartida de [AuthService].
  final AuthService? auth;

  /// Pantallas de destino. Se pueden sustituir en las pruebas.
  final WidgetBuilder pantallaEmpleado;
  final WidgetBuilder pantallaAdministrador;

  const AppGate({
    Key? key,
    this.auth,
    this.pantallaEmpleado = _empleado,
    this.pantallaAdministrador = _administrador,
  }) : super(key: key);

  static Widget _empleado(BuildContext context) => const EmployeeScreen();
  static Widget _administrador(BuildContext context) => const AdminScreen();

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  late final AuthService _auth = widget.auth ?? AuthService();
  late final StreamSubscription<EstadoSesion> _suscripcion;

  bool _comprobando = true;

  /// Por qué no se pudo verificar la sesión; `null` si no hubo error.
  TipoErrorAuth? _errorAlComprobar;

  @override
  void initState() {
    super.initState();
    _suscripcion = _auth.cambiosSesion.listen(_alCambiarSesion);
    _comprobarSesion();
  }

  @override
  void dispose() {
    _suscripcion.cancel();
    super.dispose();
  }

  Future<void> _comprobarSesion() async {
    TipoErrorAuth? fallo;
    try {
      await _auth.restaurarSesion();
    } on ErrorAutenticacion catch (error) {
      fallo = error.tipo;
    }
    if (!mounted) return;
    setState(() {
      _comprobando = false;
      _errorAlComprobar = fallo;
    });
  }

  void _reintentar() {
    if (_comprobando) return;
    setState(() {
      _comprobando = true;
      _errorAlComprobar = null;
    });
    _comprobarSesion();
  }

  void _alCambiarSesion(EstadoSesion estado) {
    if (!mounted) return;
    if (estado == EstadoSesion.sinSesion) _limpiarNavegacion();
    setState(() => _errorAlComprobar = null);
  }

  /// Quita los diálogos, rutas y avisos que quedaron sobre la sesión cerrada.
  void _limpiarNavegacion() {
    Navigator.of(context).popUntil((ruta) => ruta.isFirst);
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..removeCurrentSnackBar();
  }

  @override
  Widget build(BuildContext context) {
    if (_comprobando) return const _Comprobando();

    // Solo hay rol cuando el servicio validó la cuenta.
    final rol = _auth.rolActual;
    if (rol == null) {
      final fallo = _errorAlComprobar;
      if (fallo != null) {
        return _ErrorAlComprobar(tipo: fallo, onReintentar: _reintentar);
      }
      return LoginScreen(auth: _auth);
    }

    return GuardiaRol(
      // Otra cuenta no hereda el estado de las pantallas de la anterior.
      key: ValueKey('${_auth.usuarioActual?.id}-${rol.name}'),
      auth: _auth,
      rolRequerido: rol,
      builder: switch (rol) {
        RolUsuario.empleado => widget.pantallaEmpleado,
        RolUsuario.administrador => widget.pantallaAdministrador,
      },
    );
  }
}

/// Punto de entrada a un módulo protegido. Solo construye el contenido si la
/// sesión tiene exactamente [rolRequerido], y lo retira si deja de tenerlo.
///
/// Es un control de la interfaz: no protege los datos del backend.
class GuardiaRol extends StatelessWidget {
  /// Si no se entrega, usa la instancia compartida de [AuthService].
  final AuthService? auth;

  final RolUsuario rolRequerido;

  /// No se llama sin permiso, así que el módulo no se crea ni carga datos.
  final WidgetBuilder builder;

  const GuardiaRol({
    Key? key,
    this.auth,
    required this.rolRequerido,
    required this.builder,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final servicio = auth ?? AuthService();
    return StreamBuilder<EstadoSesion>(
      stream: servicio.cambiosSesion,
      // El permiso se lee del servicio, no del último aviso recibido.
      builder: (context, _) => servicio.rolActual == rolRequerido
          ? Builder(builder: builder)
          : const _SinPermiso(),
    );
  }
}

class _Comprobando extends StatelessWidget {
  const _Comprobando();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

class _SinPermiso extends StatelessWidget {
  const _SinPermiso();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text(
            'No tienes permiso para ver esta sección',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}

class _ErrorAlComprobar extends StatelessWidget {
  final TipoErrorAuth tipo;
  final VoidCallback onReintentar;

  const _ErrorAlComprobar({required this.tipo, required this.onReintentar});

  /// PROVISIONAL (decisión D-6): las specs no definen estos textos.
  String get _mensaje => tipo == TipoErrorAuth.sinConexion
      ? 'No se pudo verificar tu sesión. Revisa tu conexión e inténtalo de nuevo'
      : 'No se pudo verificar tu sesión';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_mensaje, textAlign: TextAlign.center),
              const SizedBox(height: 20),
              AppButton(label: 'Reintentar', onPressed: onReintentar),
            ],
          ),
        ),
      ),
    );
  }
}
