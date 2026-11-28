import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_cliente.dart';

/// Maneja los archivos de la aplicación en Supabase Storage.
///
/// La base de datos guarda únicamente la ruta del archivo; el archivo
/// mismo vive en el bucket (AD-08).
class StorageService {
  static final StorageService _instancia = StorageService._interno();
  factory StorageService() => _instancia;
  StorageService._interno();

  /// El bucket creado en supabase/storage.sql.
  static const String bucket = 'anuncios-fotos';

  SupabaseClient get _cliente => SupabaseCliente.cliente;

  /// Sube una foto y devuelve la ruta con la que quedó guardada.
  /// Esa ruta es la que se escribe en anuncio_fotos.storage_path.
  ///
  /// Las fotos se agrupan en una carpeta por anuncio y se les antepone
  /// la marca de tiempo, para que dos archivos que se llamen igual no
  /// se pisen el uno al otro.
  Future<String> subirFoto(String anuncioId, Uint8List bytes, String nombre) async {
    final marca = DateTime.now().millisecondsSinceEpoch;
    final ruta = '$anuncioId/${marca}_${_limpiarNombre(nombre)}';

    await _cliente.storage.from(bucket).uploadBinary(
          ruta,
          bytes,
          fileOptions: FileOptions(contentType: _tipoPorExtension(nombre)),
        );

    return ruta;
  }

  /// Convierte una ruta guardada en la base en una URL que la interfaz
  /// puede poner directamente en un Image.network. El bucket es público
  /// en lectura, así que no hay que firmar nada.
  String urlPublica(String ruta) =>
      _cliente.storage.from(bucket).getPublicUrl(ruta);

  /// Borra una foto del bucket.
  Future<void> eliminarFoto(String ruta) async {
    await _cliente.storage.from(bucket).remove([ruta]);
  }

  /// Deja el nombre del archivo en caracteres que Storage acepta sin
  /// quejarse: sin tildes, sin espacios y sin signos raros.
  String _limpiarNombre(String nombre) {
    final sinEspacios =
        nombre.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
    final limpio = sinEspacios.replaceAll(RegExp(r'[^a-z0-9._-]'), '');
    return limpio.isEmpty ? 'foto.jpg' : limpio;
  }

  /// Storage necesita saber el tipo del archivo para servirlo bien;
  /// si no, el navegador lo descarga en vez de mostrarlo.
  String _tipoPorExtension(String nombre) {
    final n = nombre.toLowerCase();
    if (n.endsWith('.png')) return 'image/png';
    if (n.endsWith('.webp')) return 'image/webp';
    if (n.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }
}