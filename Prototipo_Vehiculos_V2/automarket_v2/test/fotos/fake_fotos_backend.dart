import 'package:automarket_v2/services/fotos_service.dart';

/// Backend en memoria para probar sin red ni Supabase. Solo para pruebas.
class FakeFotosBackend implements FotosBackend {
  FakeFotosBackend({List<FilaFoto>? filas}) : filas = [...?filas];

  /// Filas de `anuncio_fotos`, en el orden en que se guardaron.
  final List<FilaFoto> filas;

  /// Si no es `null`, la consulta lo lanza.
  Object? errorAlConsultar;

  int consultas = 0;

  @override
  Future<List<String>> obtenerRutas(String anuncioId) async {
    consultas++;
    final error = errorAlConsultar;
    if (error != null) throw error;
    final propias = filas.where((f) => f.anuncioId == anuncioId).toList()
      ..sort((a, b) => a.orden.compareTo(b.orden));
    return [for (final f in propias) f.ruta];
  }
}

class FilaFoto {
  final String anuncioId;
  final String ruta;
  final int orden;

  const FilaFoto(this.anuncioId, this.ruta, this.orden);
}
