import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show PostgrestException, SupabaseClient;

import '../core/errores_supabase.dart';
import '../core/supabase_cliente.dart';
import '../models/favorito_anuncio.dart';
import 'auth_service.dart';

/// Fallo de los favoritos, con un [mensaje] ya en español para mostrar.
class ErrorFavoritos implements Exception {
  final String mensaje;

  const ErrorFavoritos(this.mensaje);

  @override
  String toString() => 'ErrorFavoritos($mensaje)';
}

/// Acceso a la tabla `favoritos`.
///
/// Las implementaciones informan todo fallo con [ErrorFavoritos].
abstract class FavoritosBackend {
  /// Los `anuncio_id` que [usuarioId] tiene marcados.
  Future<Set<String>> obtenerIdsFavoritos(String usuarioId);

  /// Marca el anuncio. Si ya estaba marcado, no es un error.
  Future<void> agregar(String usuarioId, String anuncioId);

  /// Desmarca el anuncio. Si no estaba marcado, no es un error.
  Future<void> quitar(String usuarioId, String anuncioId);
}

/// Backend real: la tabla `favoritos` de Supabase, protegida por RLS
/// (cada cuenta solo ve y toca las filas con su `usuario_id`).
class SupabaseFavoritosBackend implements FavoritosBackend {
  /// Si no se entrega [cliente], usa el que inicializa `main.dart`.
  SupabaseFavoritosBackend({SupabaseClient Function()? cliente})
      : _cliente = cliente ?? _clienteCompartido;

  static SupabaseClient _clienteCompartido() => SupabaseCliente.cliente;

  static const String _tabla = 'favoritos';

  final SupabaseClient Function() _cliente;

  @override
  Future<Set<String>> obtenerIdsFavoritos(String usuarioId) {
    return _traducir(() async {
      final filas = await _cliente()
          .from(_tabla)
          .select('usuario_id, anuncio_id, created_at')
          .eq('usuario_id', usuarioId);
      return {
        for (final fila in filas)
          FavoritoAnuncio.fromMap(Map<String, dynamic>.from(fila)).anuncioId,
      };
    });
  }

  @override
  Future<void> agregar(String usuarioId, String anuncioId) {
    return _traducir(() async {
      try {
        await _cliente().from(_tabla).insert({
          'usuario_id': usuarioId,
          'anuncio_id': anuncioId,
        });
      } on PostgrestException catch (error) {
        // 23505: la pareja ya existe. El resultado buscado ya se cumple.
        if (error.code != '23505') rethrow;
      }
    });
  }

  @override
  Future<void> quitar(String usuarioId, String anuncioId) {
    return _traducir(() async {
      await _cliente()
          .from(_tabla)
          .delete()
          .eq('usuario_id', usuarioId)
          .eq('anuncio_id', anuncioId);
    });
  }

  Future<T> _traducir<T>(Future<T> Function() operacion) async {
    try {
      return await operacion();
    } on ErrorFavoritos {
      rethrow;
    } catch (error) {
      throw ErrorFavoritos(mensajeDeError(error));
    }
  }
}

/// Favoritos de la cuenta con sesión iniciada.
///
/// Guarda en memoria los ids marcados: se consultan una vez y después se
/// actualizan solo cuando [alternar] termina bien, así todas las pantallas
/// ven el mismo estado sin repetir consultas.
class FavoritosService {
  static final FavoritosService _instance =
      FavoritosService._(SupabaseFavoritosBackend(), _usuarioDeAuth);
  factory FavoritosService() => _instance;
  FavoritosService._(this._backend, this._usuarioId);

  /// Solo para pruebas. [usuarioId] reemplaza la lectura de la sesión.
  @visibleForTesting
  FavoritosService.conBackend(
    FavoritosBackend backend, {
    String? Function()? usuarioId,
  }) : this._(backend, usuarioId ?? _usuarioDeAuth);

  static String? _usuarioDeAuth() => AuthService().usuarioActual?.id;

  final FavoritosBackend _backend;
  final String? Function() _usuarioId;

  Set<String>? _cache;

  /// Cuenta a la que pertenece [_cache]; si cambia la sesión, se descarta.
  String? _cacheDe;

  /// Final de la última operación pedida: las operaciones corren de a una.
  Future<void>? _ultimoTurno;

  /// Ids de los anuncios marcados por la cuenta actual. La primera vez (o
  /// tras un cambio de cuenta) consulta la base; después responde de memoria.
  ///
  /// Lanza [ErrorFavoritos] si no hay sesión o la consulta falla.
  Future<Set<String>> obtenerIds() {
    return _enTurno(() async => Set.unmodifiable(await _cargados()));
  }

  /// Marca el anuncio si no lo estaba, o lo desmarca si lo estaba.
  ///
  /// Lanza [ErrorFavoritos] si no hay sesión o la operación falla; en ese
  /// caso el estado en memoria no cambia.
  Future<void> alternar(String anuncioId) {
    return _enTurno(() async {
      final usuarioId = _exigirUsuario();
      final ids = await _cargados();
      if (ids.contains(anuncioId)) {
        await _backend.quitar(usuarioId, anuncioId);
        ids.remove(anuncioId);
      } else {
        await _backend.agregar(usuarioId, anuncioId);
        ids.add(anuncioId);
      }
    });
  }

  Future<Set<String>> _cargados() async {
    final usuarioId = _exigirUsuario();
    if (_cache == null || _cacheDe != usuarioId) {
      final ids = await _backend.obtenerIdsFavoritos(usuarioId);
      // La sesión pudo cambiar mientras se consultaba.
      if (_usuarioId() != usuarioId) {
        throw const ErrorFavoritos('Tu sesión cambió. Vuelve a intentarlo.');
      }
      _cache = {...ids};
      _cacheDe = usuarioId;
    }
    return _cache!;
  }

  String _exigirUsuario() {
    final id = _usuarioId();
    if (id == null || id.isEmpty) {
      throw const ErrorFavoritos('Inicia sesión para ver tus favoritos.');
    }
    return id;
  }

  Future<T> _enTurno<T>(Future<T> Function() operacion) async {
    final anterior = _ultimoTurno;
    final turno = Completer<void>();
    _ultimoTurno = turno.future;
    if (anterior != null) await anterior;
    try {
      return await operacion();
    } finally {
      if (identical(_ultimoTurno, turno.future)) _ultimoTurno = null;
      turno.complete();
    }
  }
}
