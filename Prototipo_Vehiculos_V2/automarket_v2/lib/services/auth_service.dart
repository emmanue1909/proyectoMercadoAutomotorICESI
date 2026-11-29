import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show
        AuthChangeEvent,
        AuthException,
        AuthRetryableFetchException,
        SupabaseClient;

import '../core/supabase_cliente.dart';
import '../models/usuario.dart';

/// Roles que dan acceso a la aplicación.
enum RolUsuario { empleado, administrador }

/// Único punto donde el texto del rol se convierte en [RolUsuario].
///
/// Son los valores que admite la columna `rol` (`docs/modelo.md`).
/// Cualquier otro, incluso con otras mayúsculas, no da acceso.
RolUsuario? _rolDesdeTexto(Object? valor) {
  switch (valor) {
    case 'empleado':
      return RolUsuario.empleado;
    case 'administrador':
      return RolUsuario.administrador;
    default:
      return null;
  }
}

enum EstadoSesion { sinSesion, autenticado }

enum TipoErrorAuth {
  credencialesIncorrectas,
  cuentaDesactivada,
  sinConexion,

  /// La cuenta se autenticó, pero su fila de usuario no permite darle acceso.
  sinAcceso,

  /// Se pidió cerrar sesión antes de que el inicio terminara.
  cancelado,
  inesperado,
}

class ErrorAutenticacion implements Exception {
  final TipoErrorAuth tipo;

  const ErrorAutenticacion(this.tipo);

  @override
  String toString() => 'ErrorAutenticacion(${tipo.name})';
}

/// Acceso al proveedor de autenticación y a la tabla de usuarios.
///
/// Las implementaciones informan los fallos conocidos con
/// [ErrorAutenticacion]. Cualquier otra excepción se trata como inesperada.
abstract class AuthBackend {
  /// Abre una sesión y devuelve el `uuid` del usuario autenticado.
  Future<String> iniciarSesion({
    required String correo,
    required String contrasena,
  });

  /// Fila sin transformar de `usuarios` para [id], o `null` si no existe.
  Future<Map<String, dynamic>?> obtenerFilaUsuario(String id);

  /// `uuid` de la sesión que el proveedor tiene abierta, o `null`.
  Future<String?> idSesionActual();

  Future<void> cerrarSesion();

  /// Avisa cada vez que el proveedor se queda sin sesión, la haya cerrado
  /// esta aplicación o no.
  Stream<void> get sesionTerminada;
}

/// Backend real: Supabase Auth y la fila propia de `usuarios`.
///
/// Todo fallo sale como [ErrorAutenticacion].
class SupabaseAuthBackend implements AuthBackend {
  /// Si no se entrega [cliente], usa el que inicializa `main.dart`. Se pide
  /// en cada operación, así que crear el backend no exige tenerlo listo.
  SupabaseAuthBackend({SupabaseClient Function()? cliente})
      : _cliente = cliente ?? _clienteCompartido;

  static SupabaseClient _clienteCompartido() => SupabaseCliente.cliente;

  static const String _columnas =
      'id, nombre, correo, rol, telefono, sucursal, activo';

  final SupabaseClient Function() _cliente;

  @override
  Future<String> iniciarSesion({
    required String correo,
    required String contrasena,
  }) {
    return _traducir(() async {
      final respuesta = await _cliente().auth.signInWithPassword(
            email: correo,
            password: contrasena,
          );
      final usuario = respuesta.user;
      if (usuario == null || respuesta.session == null) {
        throw const ErrorAutenticacion(TipoErrorAuth.inesperado);
      }
      return usuario.id;
    });
  }

  /// Un fallo de la consulta lanza; `null` significa que no hay fila visible.
  @override
  Future<Map<String, dynamic>?> obtenerFilaUsuario(String id) {
    return _traducir(
      () => _cliente()
          .from('usuarios')
          .select(_columnas)
          .eq('id', id)
          .maybeSingle(),
    );
  }

  /// La sesión guardada puede estar vencida; en ese caso se renueva antes de
  /// darla por buena. `null` si no hay sesión o el proveedor la rechazó.
  @override
  Future<String?> idSesionActual() {
    return _traducir(() async {
      final auth = _cliente().auth;
      try {
        final sesion = await auth.getSession();
        return sesion?.user.id;
      } on AuthException {
        // Cuando la renovación se rechaza, el SDK ya eliminó la sesión.
        if (auth.currentSession == null) return null;
        rethrow;
      }
    });
  }

  /// El SDK borra la sesión local antes de avisar al servidor, así que puede
  /// fallar habiendo cerrado: [AuthService] lo comprueba.
  @override
  Future<void> cerrarSesion() =>
      _traducir(() => _cliente().auth.signOut());

  /// Incluye los cierres que no pasan por [cerrarSesion]: los que hace el SDK
  /// al rechazarse una renovación y, en web, los que llegan de otra pestaña.
  @override
  Stream<void> get sesionTerminada {
    final auth = _cliente().auth;
    return auth.onAuthStateChange
        // Un fallo al renovar llega como error y no cierra la sesión.
        .handleError((Object _) {})
        // El SDK repite avisos antiguos al suscribirse: solo cuenta si ahora
        // mismo no hay sesión.
        .where(
          (cambio) =>
              cambio.event == AuthChangeEvent.signedOut &&
              auth.currentSession == null,
        )
        .map((_) {});
  }

  Future<T> _traducir<T>(Future<T> Function() operacion) async {
    try {
      return await operacion();
    } on ErrorAutenticacion {
      rethrow;
    } catch (error) {
      throw ErrorAutenticacion(_tipoDe(error));
    }
  }

  TipoErrorAuth _tipoDe(Object error) {
    if (error is AuthRetryableFetchException) {
      // Sin código HTTP no hubo respuesta; con código, falló el servidor.
      return error.statusCode == null
          ? TipoErrorAuth.sinConexion
          : TipoErrorAuth.inesperado;
    }
    if (error is AuthException) {
      return error.code == 'invalid_credentials'
          ? TipoErrorAuth.credencialesIncorrectas
          : TipoErrorAuth.inesperado;
    }
    // La base de datos no comparte un tipo de error de red entre web y las
    // demás plataformas, así que se reconoce por el texto.
    final texto = error.toString().toLowerCase();
    final esDeRed = error is TimeoutException ||
        texto.contains('clientexception') ||
        texto.contains('socketexception') ||
        texto.contains('failed host lookup');
    return esDeRed ? TipoErrorAuth.sinConexion : TipoErrorAuth.inesperado;
  }
}

/// Sesión de la aplicación. Solo hay usuario cuando su fila fue validada.
class AuthService {
  static final AuthService _instance = AuthService._(SupabaseAuthBackend());
  factory AuthService() => _instance;
  AuthService._(this._backend);

  @visibleForTesting
  AuthService.conBackend(AuthBackend backend) : this._(backend);

  final AuthBackend _backend;
  final StreamController<EstadoSesion> _cambios =
      StreamController<EstadoSesion>.broadcast();

  Usuario? _usuario;
  RolUsuario? _rol;

  /// Final del último turno pedido; `null` si no hay operaciones en curso.
  Future<void>? _ultimoTurno;

  /// Aumenta con cada cierre pedido, aunque todavía espere su turno.
  int _cierresPedidos = 0;

  StreamSubscription<void>? _vigilancia;

  /// Aumenta cada vez que el proveedor avisa que se quedó sin sesión.
  int _sesionesTerminadas = 0;

  Usuario? get usuarioActual => _usuario;
  RolUsuario? get rolActual => _rol;

  EstadoSesion get estadoSesion =>
      _usuario == null ? EstadoSesion.sinSesion : EstadoSesion.autenticado;

  /// Avisa cada cambio de sesión. No repite el estado actual al suscribirse;
  /// para eso está [estadoSesion].
  Stream<EstadoSesion> get cambiosSesion => _cambios.stream;

  /// Lanza [ErrorAutenticacion] si no se puede dar acceso. Si después de
  /// esta llamada se pide cerrar sesión, nunca llega a «autenticado» y falla
  /// con [TipoErrorAuth.cancelado] o con el error que haya ocurrido antes.
  Future<void> iniciarSesion({
    required String correo,
    required String contrasena,
  }) {
    final cierresAlPedir = _cierresPedidos;
    void comprobarVigencia() {
      if (_cierresPedidos != cierresAlPedir) {
        throw const ErrorAutenticacion(TipoErrorAuth.cancelado);
      }
    }

    return _enTurno(
      () => _autenticar(correo, contrasena, comprobarVigencia),
    );
  }

  /// Recupera la sesión que el proveedor tenga abierta, validando otra vez
  /// la fila del usuario. El resultado queda en [estadoSesion].
  ///
  /// Termina sin error cuando hay una respuesta definitiva: no hay sesión, la
  /// cuenta es válida, o no puede entrar (en ese caso se cierra la sesión).
  /// Lanza [ErrorAutenticacion] si no se pudo verificar: no da acceso, pero
  /// conserva la sesión del proveedor para poder reintentar.
  ///
  /// Un cierre pedido después impide que llegue a «autenticado».
  Future<void> restaurarSesion() {
    final cierresAlPedir = _cierresPedidos;
    return _enTurno(
      () => _restaurar(() => _cierresPedidos != cierresAlPedir),
    );
  }

  /// Si el proveedor falla y la sesión sigue abierta, o no se puede
  /// comprobar, conserva la sesión y lanza [ErrorAutenticacion].
  ///
  /// Cancela los inicios pedidos antes y espera a que terminen.
  Future<void> cerrarSesion() {
    _cierresPedidos++;
    return _enTurno(_cerrar);
  }

  /// Ejecuta las operaciones de a una y en el orden en que se pidieron, para
  /// que una no cambie la sesión del proveedor mientras otra está a medias.
  Future<void> _enTurno(Future<void> Function() operacion) async {
    final anterior = _ultimoTurno;
    final turno = Completer<void>();
    _ultimoTurno = turno.future;
    if (anterior != null) await anterior;
    try {
      await operacion();
    } finally {
      // El turno se libera también cuando la operación falla.
      if (identical(_ultimoTurno, turno.future)) _ultimoTurno = null;
      turno.complete();
    }
  }

  Future<void> _autenticar(
    String correo,
    String contrasena,
    void Function() comprobarVigencia,
  ) async {
    comprobarVigencia();

    final String id;
    try {
      id = await _backend.iniciarSesion(
        correo: correo,
        contrasena: contrasena,
      );
    } catch (error) {
      throw _comoErrorAutenticacion(error);
    }

    // El proveedor ya abrió una sesión: si algo falla desde aquí, se descarta.
    try {
      _vigilarSesion();
      final terminadas = _sesionesTerminadas;
      final fila = await _backend.obtenerFilaUsuario(id);
      final (usuario, rol) = _validarFila(id, fila);
      // Sin ningún `await` entre estas comprobaciones y la publicación.
      comprobarVigencia();
      if (terminadas != _sesionesTerminadas) {
        throw const ErrorAutenticacion(TipoErrorAuth.inesperado);
      }
      _publicar(usuario, rol);
    } catch (error) {
      await _descartarSesion();
      throw _comoErrorAutenticacion(error);
    }
  }

  Future<void> _restaurar(bool Function() cancelada) async {
    if (cancelada()) return;
    try {
      _vigilarSesion();
      final id = await _backend.idSesionActual();
      if (cancelada()) return;
      if (id == null) {
        _publicar(null, null);
        return;
      }
      final terminadas = _sesionesTerminadas;
      final fila = await _backend.obtenerFilaUsuario(id);
      final (usuario, rol) = _validarFila(id, fila);
      // Sin ningún `await` entre estas comprobaciones y la publicación.
      if (cancelada() || terminadas != _sesionesTerminadas) return;
      _publicar(usuario, rol);
    } catch (error) {
      // El cierre que canceló la recuperación decide cómo queda la sesión.
      if (cancelada()) return;
      final fallo = _comoErrorAutenticacion(error);
      if (fallo.tipo == TipoErrorAuth.cuentaDesactivada ||
          fallo.tipo == TipoErrorAuth.sinAcceso) {
        await _descartarSesion();
        return;
      }
      _publicar(null, null);
      throw fallo;
    }
  }

  Future<void> _cerrar() async {
    try {
      await _backend.cerrarSesion();
    } catch (error) {
      if (await _sigueAbierta()) throw _comoErrorAutenticacion(error);
    }
    _publicar(null, null);
  }

  /// Empieza a atender los avisos del proveedor, una sola vez. Se hace antes
  /// de dar el primer acceso y no al crear el servicio, porque el cliente
  /// puede no estar listo todavía.
  void _vigilarSesion() {
    _vigilancia ??= _backend.sesionTerminada.listen((_) {
      _sesionesTerminadas++;
      _publicar(null, null);
    });
  }

  /// Se valida la fila antes de usar [Usuario.fromMap], porque ese
  /// constructor asume un empleado activo cuando faltan `rol` o `activo`.
  (Usuario, RolUsuario) _validarFila(String id, Map<String, dynamic>? fila) {
    if (fila == null || id.isEmpty || fila['id'] != id) {
      throw const ErrorAutenticacion(TipoErrorAuth.sinAcceso);
    }
    final activo = fila['activo'];
    if (activo == false) {
      throw const ErrorAutenticacion(TipoErrorAuth.cuentaDesactivada);
    }
    final rol = _rolDesdeTexto(fila['rol']);
    if (activo != true || rol == null) {
      throw const ErrorAutenticacion(TipoErrorAuth.sinAcceso);
    }
    return (Usuario.fromMap(fila), rol);
  }

  Future<bool> _sigueAbierta() async {
    try {
      return await _backend.idSesionActual() != null;
    } catch (_) {
      return true;
    }
  }

  Future<void> _descartarSesion() async {
    try {
      await _backend.cerrarSesion();
    } catch (_) {
      // Se informa el error original; la aplicación queda sin acceso.
    }
    _publicar(null, null);
  }

  void _publicar(Usuario? usuario, RolUsuario? rol) {
    if (usuario == null && _usuario == null) return;
    _usuario = usuario;
    _rol = rol;
    _cambios.add(estadoSesion);
  }

  ErrorAutenticacion _comoErrorAutenticacion(Object error) =>
      error is ErrorAutenticacion
          ? error
          : const ErrorAutenticacion(TipoErrorAuth.inesperado);
}
