// Migrado por P5 (Emmanuel): el modelo corresponde a la tabla `anuncios`
// (supabase/schema.sql) y un dato ausente ya no se rellena con valores
// supuestos (AD-05, RF-10). P4 es la dueña original de este archivo.

/// Un anuncio de la tabla `anuncios`.
///
/// Un atributo sin valor queda en `null` y se muestra «No disponible»: nunca
/// 0 ni un valor supuesto.
///
/// - Los atributos de texto (`marca`, `linea`, `ciudad`, `publicador`,
///   `transmision`, `combustible`, `color`, `descripcion`) se guardan nulos
///   y se leen con el mismo nombre como `String`: devuelven «No disponible»
///   si no hay valor. Así el código que ya los usa como texto sigue igual.
/// - `precio`, `kilometraje` y `ano` son numéricos y quedan nulos; sus
///   textos para la interfaz son [precioFormateado], [kilometrajeFormateado]
///   y [anoTexto].
class VehiculoAnuncio {
  static const String noDisponible = 'No disponible';

  final String id;

  // Trazabilidad del portal de origen (RF-17, RF-26).
  final String? portalOrigen;
  final String? idPortal;
  final DateTime? fechaObtencion;
  final String? urlOriginal;
  final String? tipoVehiculo;

  final double? precio;
  final int? kilometraje;
  final int? ano;

  /// Nombre del publicador (`publicador_nombre`), si el portal lo da.
  final String? publicadorNombre;

  /// No existe en la tabla `anuncios`. Solo lo usa el formulario local de
  /// «Publicar Vehículo» (pendiente: contradice AD-06).
  final String? idVendedor;

  final String? _marca;
  final String? _linea;
  final String? _ciudad;
  final String? _publicador;
  final String? _transmision;
  final String? _combustible;
  final String? _color;
  final String? _descripcion;

  const VehiculoAnuncio({
    required this.id,
    String? marca,
    String? linea,
    this.ano,
    this.precio,
    this.kilometraje,
    String? ciudad,
    this.idVendedor,
    String? publicador,
    String? transmision,
    String? combustible,
    String? color,
    String? descripcion,
    this.portalOrigen,
    this.idPortal,
    this.fechaObtencion,
    this.urlOriginal,
    this.tipoVehiculo,
    this.publicadorNombre,
  })  : _marca = marca,
        _linea = linea,
        _ciudad = ciudad,
        _publicador = publicador,
        _transmision = transmision,
        _combustible = combustible,
        _color = color,
        _descripcion = descripcion;

  static String _texto(String? valor) {
    final limpio = valor?.trim() ?? '';
    return limpio.isEmpty ? noDisponible : limpio;
  }

  static bool _hay(String? valor) => (valor?.trim() ?? '').isNotEmpty;

  String get marca => _texto(_marca);
  String get linea => _texto(_linea);
  String get ciudad => _texto(_ciudad);
  String get publicador => _texto(_publicador);
  String get transmision => _texto(_transmision);
  String get combustible => _texto(_combustible);
  String get color => _texto(_color);
  String get descripcion => _texto(_descripcion);

  /// ¿El anuncio trae valor para ese atributo? (distinto de «No disponible»)
  bool get tieneMarca => _hay(_marca);
  bool get tieneLinea => _hay(_linea);
  bool get tieneCiudad => _hay(_ciudad);
  bool get tieneColor => _hay(_color);
  bool get tieneDescripcion => _hay(_descripcion);
  bool get tienePublicador => _hay(_publicador);
  bool get tienePublicadorNombre => _hay(publicadorNombre);
  bool get tienePortalOrigen => _hay(portalOrigen);
  bool get tieneTipoVehiculo => _hay(tipoVehiculo);
  bool get tieneUrlOriginal => _hay(urlOriginal);

  String get portalOrigenTexto => _texto(portalOrigen);
  String get tipoVehiculoTexto => _texto(tipoVehiculo);
  String get publicadorNombreTexto => _texto(publicadorNombre);

  /// Información del publicador para la ficha (RF-09, CA-3, CA-5).
  String get publicadorDisplay {
    if (tienePublicadorNombre) {
      return publicadorNombre!;
    }
    if (tienePublicador) {
      return publicador;
    }
    return noDisponible;
  }

  /// Compatibilidad para código existente que lee vehiculo.ubicacion
  String get ubicacion => ciudad;

  /// Marca, línea y año que existan; «No disponible» si no hay ninguno.
  String get titulo {
    final partes = [
      if (_hay(_marca)) _marca!.trim(),
      if (_hay(_linea)) _linea!.trim(),
      if (ano != null) '$ano',
    ];
    return partes.isEmpty ? noDisponible : partes.join(' ');
  }

  /// El año para la interfaz: «No disponible» si el anuncio no lo trae.
  String get anoTexto => ano == null ? noDisponible : '$ano';

  static String _conMiles(String entero) => entero.replaceAllMapped(
        RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
        (Match m) => '${m[1]}.',
      );

  /// Precio publicado en COP: '$ 65.000.000 COP', o «No disponible».
  String get precioFormateado {
    final valor = precio;
    if (valor == null) return noDisponible;
    return '\$ ${_conMiles(valor.round().toString())} COP';
  }

  /// Kilometraje con su unidad: '48.500 km', o «No disponible».
  String get kilometrajeFormateado {
    final valor = kilometraje;
    if (valor == null) return noDisponible;
    return '${_conMiles(valor.toString())} km';
  }

  /// Con los nombres de columna de la tabla `anuncios`.
  Map<String, dynamic> toMap() => {
        'id': id,
        'portal_origen': portalOrigen,
        'id_portal': idPortal,
        'fecha_obtencion': fechaObtencion?.toIso8601String(),
        'url_original': urlOriginal,
        'tipo_vehiculo': tipoVehiculo,
        'marca': _marca,
        'linea': _linea,
        'ano': ano,
        'precio': precio,
        'kilometraje': kilometraje,
        'ciudad': _ciudad,
        'publicador_tipo': _publicador?.toLowerCase(),
        'publicador_nombre': publicadorNombre,
        'transmision': _transmision,
        'combustible': _combustible,
        'color': _color,
        'descripcion': _descripcion,
      };

  /// Lee una fila de `anuncios`. No rellena nada: lo que falta queda nulo.
  /// Lanza [FormatException] si la fila no trae `id`.
  factory VehiculoAnuncio.fromMap(Map<String, dynamic> map) {
    final id = map['id']?.toString() ?? '';
    if (id.isEmpty) {
      throw const FormatException('El anuncio no trae identificador.');
    }

    return VehiculoAnuncio(
      id: id,
      portalOrigen: _leerTexto(map['portal_origen']),
      idPortal: _leerTexto(map['id_portal']),
      fechaObtencion: map['fecha_obtencion'] == null
          ? null
          : DateTime.tryParse(map['fecha_obtencion'].toString()),
      urlOriginal: _leerTexto(map['url_original']),
      tipoVehiculo: _leerTexto(map['tipo_vehiculo']),
      marca: _leerTexto(map['marca']),
      linea: _leerTexto(map['linea']),
      ano: _leerEntero(map['ano']),
      precio: _leerNumero(map['precio']),
      kilometraje: _leerEntero(map['kilometraje']),
      ciudad: _leerTexto(map['ciudad'] ?? map['ubicacion']),
      publicador: _tipoPublicador(map['publicador_tipo'] ?? map['publicador']),
      publicadorNombre: _leerTexto(map['publicador_nombre']),
      idVendedor: _leerTexto(map['idVendedor']),
      transmision: _leerTexto(map['transmision']),
      combustible: _leerTexto(map['combustible']),
      color: _leerTexto(map['color']),
      descripcion: _leerTexto(map['descripcion']),
    );
  }

  static String? _leerTexto(Object? valor) {
    final texto = valor?.toString().trim() ?? '';
    return texto.isEmpty ? null : texto;
  }

  static double? _leerNumero(Object? valor) {
    if (valor is num) return valor.toDouble();
    if (valor is String) return double.tryParse(valor.trim());
    return null;
  }

  static int? _leerEntero(Object? valor) {
    if (valor is num) return valor.toInt();
    if (valor is String) return int.tryParse(valor.trim());
    return null;
  }

  /// La tabla guarda 'particular' o 'concesionario'; la interfaz usa la
  /// primera letra en mayúscula.
  static String? _tipoPublicador(Object? valor) {
    final texto = _leerTexto(valor);
    if (texto == null) return null;
    return texto[0].toUpperCase() + texto.substring(1).toLowerCase();
  }
}
