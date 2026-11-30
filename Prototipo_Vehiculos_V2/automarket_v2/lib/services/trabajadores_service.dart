import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/core.dart';
import '../models/trabajador.dart';

/// Fallo de la gestión de empleados con un mensaje ya listo para mostrar.
///
/// Se usa para lo que la aplicación decide por sí misma (la contraseña corta,
/// el correo repetido). Lo que viene de Supabase se deja salir tal cual para
/// que la pantalla lo traduzca con `mensajeDeError`.
class ErrorEmpleado implements Exception {
  final String mensaje;

  const ErrorEmpleado(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Lo que devuelve crear una cuenta.
class ResultadoCreacion {
  final String id;

  /// El proyecto exige confirmar el correo, así que el empleado todavía no
  /// puede iniciar sesión (A6 de la spec).
  final bool necesitaConfirmarCorreo;

  const ResultadoCreacion({
    required this.id,
    required this.necesitaConfirmarCorreo,
  });
}

/// Gestión de las cuentas de `usuarios` (F-02).
///
/// Todo va contra Supabase: no hay lista en memoria ni `shared_preferences`.
/// Las políticas de P1 dejan leer a cualquier sesión y escribir solo al
/// administrador, así que un empleado que llegara aquí recibiría un 42501.
class TrabajadoresService {
  static final TrabajadoresService _instancia = TrabajadoresService._();
  factory TrabajadoresService() => _instancia;
  TrabajadoresService._();

  static const String _tabla = 'usuarios';
  static const String _columnas =
      'id, nombre, correo, rol, telefono, sucursal, activo';

  SupabaseClient get _cliente => SupabaseCliente.cliente;

  /// Todas las cuentas, ordenadas por nombre (RF-20).
  ///
  /// Incluye las de rol administrador: el administrador necesita ver la suya
  /// en la lista, y así se nota cuántas cuentas con ese rol existen.
  Future<List<Trabajador>> listar() async {
    final filas = await _cliente.from(_tabla).select(_columnas).order('nombre');
    return filas.map((fila) => Trabajador.desdeFila(fila)).toList();
  }

  /// Crea la cuenta en Auth y su fila en `usuarios` con el mismo `uuid`
  /// (RF-19, AD-03).
  Future<ResultadoCreacion> crear({
    required String nombre,
    required String correo,
    required String contrasena,
    required String rol,
    String? telefono,
    String? sucursal,
  }) async {
    final correoLimpio = correo.trim().toLowerCase();

    // Supabase acepta contraseñas de 6 caracteres; la spec exige 8 (CA-4).
    if (contrasena.length < 8) {
      throw const ErrorEmpleado(
        'La contraseña debe tener al menos 8 caracteres.',
      );
    }
    if (!Trabajador.rolesValidos.contains(rol)) {
      throw const ErrorEmpleado('El rol seleccionado no es válido.');
    }

    // Se revisa antes de tocar Auth: si el correo ya está, no se crea una
    // cuenta que después no se puede borrar sin la clave secreta (CA-3).
    final existente = await _cliente
        .from(_tabla)
        .select('id')
        .eq('correo', correoLimpio)
        .maybeSingle();
    if (existente != null) {
      throw const ErrorEmpleado('Ese correo ya tiene una cuenta.');
    }

    final cuenta = await _crearCuentaEnAuth(
      correo: correoLimpio,
      contrasena: contrasena,
    );

    // La fila se inserta con la sesión del administrador, porque la política
    // `usuarios_crear` exige `es_administrador()`.
    try {
      await _cliente.from(_tabla).insert({
        'id': cuenta.id,
        'nombre': nombre.trim(),
        'correo': correoLimpio,
        'rol': rol,
        'telefono': _oNulo(telefono),
        'sucursal': _oNulo(sucursal),
        'activo': true,
      });
    } catch (e) {
      // La cuenta de Auth ya existe y no se puede borrar desde la aplicación.
      throw ErrorEmpleado(
        'La cuenta de acceso se creó, pero no se pudo guardar su perfil, así '
        'que todavía no puede entrar. No vuelvas a intentar con este correo '
        'sin avisarle a quien administra el proyecto. Detalle: '
        '${mensajeDeError(e)}',
      );
    }

    return cuenta;
  }

  /// Actualiza los datos editables (RF-21, CA-5).
  ///
  /// El correo no se toca: cambiarlo exige cambiarlo también en Auth y eso
  /// necesita la clave secreta, que no puede ir en la aplicación (A3).
  Future<void> editar({
    required String id,
    required String nombre,
    required String rol,
    String? telefono,
    String? sucursal,
  }) async {
    if (!Trabajador.rolesValidos.contains(rol)) {
      throw const ErrorEmpleado('El rol seleccionado no es válido.');
    }
    await _cliente.from(_tabla).update({
      'nombre': nombre.trim(),
      'rol': rol,
      'telefono': _oNulo(telefono),
      'sucursal': _oNulo(sucursal),
    }).eq('id', id);
  }

  /// Desactiva o vuelve a activar la cuenta (RF-21, CA-6).
  ///
  /// No se borra: la tabla no tiene política de borrado a propósito.
  Future<void> cambiarEstado({
    required String id,
    required bool activo,
  }) async {
    await _cliente.from(_tabla).update({'activo': activo}).eq('id', id);
  }

  /// Crea la cuenta en Auth con un cliente aparte y devuelve su `uuid`.
  ///
  /// No se usa el cliente compartido a propósito: `signUp` deja al SDK con la
  /// sesión de la cuenta recién creada, y el administrador terminaría operando
  /// con los permisos del empleado. Este cliente guarda su sesión solo en
  /// memoria —la persistencia en disco la agrega `supabase_flutter` sobre el
  /// cliente de `main.dart`— y se descarta apenas termina.
  ///
  /// El flujo `implicit` no es un capricho: con el `pkce` que traen los
  /// clientes por defecto, `signUp` con correo exige un almacenamiento para el
  /// verificador y falla en modo depuración si no se le entrega.
  Future<ResultadoCreacion> _crearCuentaEnAuth({
    required String correo,
    required String contrasena,
  }) async {
    final clienteAislado = SupabaseClient(
      Entorno.supabaseUrl,
      Entorno.supabasePublishableKey,
      authOptions: const AuthClientOptions(
        authFlowType: AuthFlowType.implicit,
        autoRefreshToken: false,
      ),
    );
    try {
      final respuesta = await clienteAislado.auth.signUp(
        email: correo,
        password: contrasena,
      );
      final usuarioCreado = respuesta.user;
      if (usuarioCreado == null) {
        throw const ErrorEmpleado('El servidor no devolvió la cuenta creada.');
      }
      // Sin sesión en la respuesta, el proyecto tiene activada la
      // confirmación de correo y el empleado no podrá entrar todavía.
      return ResultadoCreacion(
        id: usuarioCreado.id,
        necesitaConfirmarCorreo: respuesta.session == null,
      );
    } finally {
      await clienteAislado.dispose();
    }
  }

  /// Un campo vacío se guarda como nulo, no como cadena vacía (AD-05).
  Object? _oNulo(String? valor) {
    final limpio = valor?.trim() ?? '';
    return limpio.isEmpty ? null : limpio;
  }
}