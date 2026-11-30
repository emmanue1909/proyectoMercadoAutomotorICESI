/// Una fila de la tabla `favoritos`: la cuenta [usuarioId] marcó el
/// anuncio [anuncioId]. La pareja es la llave de la tabla (`docs/modelo.md`).
///
/// Es distinto de `Favorito` (`favorito.dart`), el modelo del prototipo con
/// ids de texto, que todavía usa `VehiculosService`.
class FavoritoAnuncio {
  /// `uuid` de la cuenta (`usuarios.id`).
  final String usuarioId;

  /// `uuid` del anuncio (`anuncios.id`).
  final String anuncioId;

  /// Columna `created_at`.
  final DateTime creadoEn;

  const FavoritoAnuncio({
    required this.usuarioId,
    required this.anuncioId,
    required this.creadoEn,
  });

  /// Lee una fila tal como la devuelve PostgREST. Lanza [FormatException]
  /// si falta alguna de las tres columnas o la fecha no es válida: una fila
  /// incompleta no se rellena con valores supuestos.
  factory FavoritoAnuncio.fromMap(Map<String, dynamic> map) {
    final usuarioId = map['usuario_id'];
    final anuncioId = map['anuncio_id'];
    final creadoEn = DateTime.tryParse('${map['created_at']}');
    if (usuarioId is! String ||
        usuarioId.isEmpty ||
        anuncioId is! String ||
        anuncioId.isEmpty ||
        creadoEn == null) {
      throw const FormatException('Fila de favoritos incompleta');
    }
    return FavoritoAnuncio(
      usuarioId: usuarioId,
      anuncioId: anuncioId,
      creadoEn: creadoEn,
    );
  }

  Map<String, dynamic> toMap() => {
        'usuario_id': usuarioId,
        'anuncio_id': anuncioId,
        'created_at': creadoEn.toUtc().toIso8601String(),
      };
}
