// Migrado por P5 (Emmanuel): la lectura de anuncios ahora consulta la tabla
// `anuncios` de Supabase. P4 es la dueña original de este archivo y no
// alcanzó a migrarlo; esta es la migración mínima para la entrega.
//
// Pendiente (ver docs/plans/F-06-plan.md, «Trabajo asumido de P4»):
//  - filtros en obtenerVehiculos(filtros);
//  - agregarVehiculo / eliminarVehiculo siguen sin migrar (solo memoria de
//    la sesión): el contrato pide crearVehiculo, pero la app no crea
//    anuncios (AD-06);
//  - los favoritos locales de abajo siguen intactos; conectarlos a
//    FavoritosService se coordina con P4.

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../core/errores_supabase.dart';
import '../core/supabase_cliente.dart';
import '../models/filtros_vehiculo.dart';
import '../models/vehiculo.dart';

/// Fallo de la consulta de anuncios, con un [mensaje] ya en español.
class ErrorVehiculos implements Exception {
  final String mensaje;

  const ErrorVehiculos(this.mensaje);

  @override
  String toString() => 'ErrorVehiculos($mensaje)';
}

/// Acceso a la tabla `anuncios`.
///
/// Las implementaciones informan todo fallo con [ErrorVehiculos].
abstract class VehiculosBackend {
  /// Todos los anuncios, los más recientemente obtenidos primero.
  Future<List<VehiculoAnuncio>> obtenerTodos();

  /// El anuncio con ese `id`, o `null` si no existe.
  Future<VehiculoAnuncio?> obtenerPorId(String id);
}

/// Backend real: la tabla `anuncios` de Supabase (lectura solo con sesión
/// iniciada, RF-24).
class SupabaseVehiculosBackend implements VehiculosBackend {
  /// Si no se entrega [cliente], usa el que inicializa `main.dart`.
  SupabaseVehiculosBackend({SupabaseClient Function()? cliente})
      : _cliente = cliente ?? _clienteCompartido;

  static SupabaseClient _clienteCompartido() => SupabaseCliente.cliente;

  static const String _tabla = 'anuncios';

  static const String _columnas = 'id, portal_origen, id_portal, '
      'fecha_obtencion, url_original, tipo_vehiculo, marca, linea, ano, '
      'precio, kilometraje, ciudad, publicador_tipo, publicador_nombre, '
      'transmision, combustible, color, descripcion';

  final SupabaseClient Function() _cliente;

  @override
  Future<List<VehiculoAnuncio>> obtenerTodos() {
    return _traducir(() async {
      final filas = await _cliente()
          .from(_tabla)
          .select(_columnas)
          .order('fecha_obtencion', ascending: false);
      return [
        for (final fila in filas)
          VehiculoAnuncio.fromMap(Map<String, dynamic>.from(fila)),
      ];
    });
  }

  @override
  Future<VehiculoAnuncio?> obtenerPorId(String id) {
    return _traducir(() async {
      final fila =
          await _cliente().from(_tabla).select(_columnas).eq('id', id).maybeSingle();
      if (fila == null) return null;
      return VehiculoAnuncio.fromMap(Map<String, dynamic>.from(fila));
    });
  }

  Future<T> _traducir<T>(Future<T> Function() operacion) async {
    try {
      return await operacion();
    } on ErrorVehiculos {
      rethrow;
    } catch (error) {
      throw ErrorVehiculos(mensajeDeError(error));
    }
  }
}

class VehiculosService {
  static final VehiculosService _instance =
      VehiculosService._(SupabaseVehiculosBackend());
  factory VehiculosService() => _instance;
  VehiculosService._(this._backend);

  /// Solo para pruebas.
  @visibleForTesting
  VehiculosService.conBackend(VehiculosBackend backend) : this._(backend);

  final VehiculosBackend _backend;

  /// Los anuncios de Supabase, opcionalmente filtrados con [filtros].
  ///
  /// Lanza [ErrorVehiculos] si la consulta falla.
  Future<List<VehiculoAnuncio>> obtenerVehiculos({FiltrosVehiculo? filtros}) async {
    final remotos = await _backend.obtenerTodos();
    if (filtros == null || !filtros.hayFiltrosActivos) {
      return List.unmodifiable(remotos);
    }
    return List.unmodifiable(remotos.where(filtros.cumple));
  }

  /// El anuncio con ese `id`, o `null` si no existe.
  ///
  /// Lanza [ErrorVehiculos] si la consulta falla.
  Future<VehiculoAnuncio?> obtenerPorId(String id) async {
    return _backend.obtenerPorId(id);
  }
}
