import 'package:automarket_v2/services/favoritos_service.dart';

const String usuarioPrueba = 'uuid-usuario-prueba';
const String anuncioA = 'uuid-anuncio-a';
const String anuncioB = 'uuid-anuncio-b';

/// Backend en memoria para probar sin red ni Supabase. Solo para pruebas.
class FakeFavoritosBackend implements FavoritosBackend {
  FakeFavoritosBackend({Map<String, Set<String>>? inicial})
      : filas = {
          for (final entrada in (inicial ?? {}).entries)
            entrada.key: {...entrada.value},
        };

  /// Favoritos guardados, por cuenta.
  final Map<String, Set<String>> filas;

  /// Si no es `null`, la operación correspondiente lo lanza.
  Object? errorAlConsultar;
  Object? errorAlAgregar;
  Object? errorAlQuitar;

  int consultas = 0;
  int altas = 0;
  int bajas = 0;

  @override
  Future<Set<String>> obtenerIdsFavoritos(String usuarioId) async {
    consultas++;
    final error = errorAlConsultar;
    if (error != null) throw error;
    return {...?filas[usuarioId]};
  }

  @override
  Future<void> agregar(String usuarioId, String anuncioId) async {
    altas++;
    final error = errorAlAgregar;
    if (error != null) throw error;
    (filas[usuarioId] ??= {}).add(anuncioId);
  }

  @override
  Future<void> quitar(String usuarioId, String anuncioId) async {
    bajas++;
    final error = errorAlQuitar;
    if (error != null) throw error;
    filas[usuarioId]?.remove(anuncioId);
  }
}
