import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../core/errores_supabase.dart';
import '../core/supabase_cliente.dart';
import 'storage_service.dart';

/// Fallo de las fotos, con un [mensaje] ya en español para mostrar.
class ErrorFotos implements Exception {
  final String mensaje;

  const ErrorFotos(this.mensaje);

  @override
  String toString() => 'ErrorFotos($mensaje)';
}

/// Acceso de solo lectura a la tabla `anuncio_fotos`.
///
/// Las implementaciones informan todo fallo con [ErrorFotos].
abstract class FotosBackend {
  /// Las rutas (`storage_path`) de las fotos del anuncio, ordenadas por
  /// `orden` ascendente. Sin fotos, una lista vacía.
  Future<List<String>> obtenerRutas(String anuncioId);
}

/// Backend real: la tabla `anuncio_fotos` de Supabase.
class SupabaseFotosBackend implements FotosBackend {
  /// Si no se entrega [cliente], usa el que inicializa `main.dart`.
  SupabaseFotosBackend({SupabaseClient Function()? cliente})
      : _cliente = cliente ?? _clienteCompartido;

  static SupabaseClient _clienteCompartido() => SupabaseCliente.cliente;

  static const String _tabla = 'anuncio_fotos';

  final SupabaseClient Function() _cliente;

  @override
  Future<List<String>> obtenerRutas(String anuncioId) async {
    try {
      final filas = await _cliente()
          .from(_tabla)
          .select('storage_path, orden')
          .eq('anuncio_id', anuncioId)
          .order('orden', ascending: true);
      return [
        for (final fila in filas) (fila['storage_path'] as String),
      ];
    } on ErrorFotos {
      rethrow;
    } catch (error) {
      throw ErrorFotos(mensajeDeError(error));
    }
  }
}

/// Fotos de un anuncio. La app solo las lee: se cargan por fuera, en el
/// panel de Supabase (AD-06).
class FotosService {
  static final FotosService _instance =
      FotosService._(SupabaseFotosBackend(), _urlDeStorage);
  factory FotosService() => _instance;
  FotosService._(this._backend, this._armarUrl);

  /// Solo para pruebas. [armarUrl] reemplaza a `StorageService().urlPublica`.
  @visibleForTesting
  FotosService.conBackend(
    FotosBackend backend, {
    String Function(String ruta)? armarUrl,
  }) : this._(backend, armarUrl ?? _urlDeStorage);

  static String _urlDeStorage(String ruta) => StorageService().urlPublica(ruta);

  final FotosBackend _backend;
  final String Function(String ruta) _armarUrl;

  /// URLs públicas de las fotos del anuncio, en el orden de `orden`.
  ///
  /// Lanza [ErrorFotos] si la consulta falla.
  Future<List<String>> obtenerFotos(String anuncioId) async {
    try {
      final rutas = await _backend.obtenerRutas(anuncioId);
      return [for (final ruta in rutas) _armarUrl(ruta)];
    } on ErrorFotos {
      rethrow;
    } catch (error) {
      throw ErrorFotos(mensajeDeError(error));
    }
  }
}
