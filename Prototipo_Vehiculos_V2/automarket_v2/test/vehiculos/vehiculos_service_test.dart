// Pruebas agregadas por P5 (Emmanuel) al asumir la migración mínima de
// VehiculosService y del modelo VehiculoAnuncio.
import 'package:automarket_v2/models/vehiculo.dart';
import 'package:automarket_v2/services/vehiculos_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _BackendFalso implements VehiculosBackend {
  _BackendFalso(this.anuncios, {this.falla = false});

  final List<VehiculoAnuncio> anuncios;
  final bool falla;

  @override
  Future<List<VehiculoAnuncio>> obtenerTodos() async {
    if (falla) throw const ErrorVehiculos('No hay conexión');
    return anuncios;
  }

  @override
  Future<VehiculoAnuncio?> obtenerPorId(String id) async {
    if (falla) throw const ErrorVehiculos('No hay conexión');
    for (final a in anuncios) {
      if (a.id == id) return a;
    }
    return null;
  }
}

void main() {
  group('VehiculoAnuncio.fromMap', () {
    test('lee una fila completa de la tabla anuncios', () {
      final v = VehiculoAnuncio.fromMap({
        'id': 'u-1',
        'portal_origen': 'mercadolibre',
        'id_portal': 'MCO123',
        'fecha_obtencion': '2026-11-30T10:00:00Z',
        'url_original': 'https://ejemplo.co/a',
        'tipo_vehiculo': 'carro',
        'marca': 'Mazda',
        'linea': '3',
        'ano': 2019,
        'precio': 65000000,
        'kilometraje': 48500,
        'ciudad': 'Cali',
        'publicador_tipo': 'concesionario',
        'publicador_nombre': 'Autos SA',
        'transmision': 'Automática',
        'combustible': 'Gasolina',
        'color': 'Rojo',
        'descripcion': 'Buen estado',
      });
      expect(v.portalOrigen, 'mercadolibre');
      expect(v.idPortal, 'MCO123');
      expect(v.fechaObtencion, DateTime.utc(2026, 11, 30, 10));
      expect(v.urlOriginal, 'https://ejemplo.co/a');
      expect(v.tipoVehiculo, 'carro');
      expect(v.publicador, 'Concesionario');
      expect(v.publicadorNombre, 'Autos SA');
      expect(v.titulo, 'Mazda 3 2019');
      expect(v.precioFormateado, '\$ 65.000.000 COP');
      expect(v.kilometrajeFormateado, '48.500 km');
    });

    test('un dato ausente es «No disponible», nunca un valor supuesto', () {
      final v = VehiculoAnuncio.fromMap({'id': 'u-2', 'marca': '  '});
      expect(v.marca, 'No disponible');
      expect(v.linea, 'No disponible');
      expect(v.ciudad, 'No disponible');
      expect(v.transmision, 'No disponible');
      expect(v.combustible, 'No disponible');
      expect(v.publicador, 'No disponible');
      expect(v.color, 'No disponible');
      expect(v.descripcion, 'No disponible');
      expect(v.precio, isNull);
      expect(v.kilometraje, isNull);
      expect(v.ano, isNull);
      expect(v.precioFormateado, 'No disponible');
      expect(v.kilometrajeFormateado, 'No disponible');
      expect(v.anoTexto, 'No disponible');
      expect(v.titulo, 'No disponible');
      expect(v.tieneMarca, isFalse);
    });

    test('el título usa solo las partes que existen', () {
      final v = VehiculoAnuncio.fromMap({'id': 'u-3', 'marca': 'Kia', 'ano': 2021});
      expect(v.titulo, 'Kia 2021');
    });

    test('un kilometraje de 0 se conserva, no se trata como ausente', () {
      final v = VehiculoAnuncio.fromMap({'id': 'u-4', 'kilometraje': 0});
      expect(v.kilometrajeFormateado, '0 km');
    });

    test('una fila sin id lanza FormatException', () {
      expect(() => VehiculoAnuncio.fromMap({'marca': 'Kia'}), throwsFormatException);
    });

    test('toMap usa los nombres de columna y conserva los nulos', () {
      final mapa = VehiculoAnuncio.fromMap({'id': 'u-5', 'publicador_tipo': 'particular'}).toMap();
      expect(mapa['publicador_tipo'], 'particular');
      expect(mapa['marca'], isNull);
      expect(mapa.containsKey('portal_origen'), isTrue);
    });
  });

  group('VehiculosService', () {
    final a = VehiculoAnuncio.fromMap({'id': 'a', 'marca': 'Kia'});
    final b = VehiculoAnuncio.fromMap({'id': 'b', 'marca': 'Mazda'});

    test('obtenerVehiculos trae los anuncios del backend', () async {
      final servicio = VehiculosService.conBackend(_BackendFalso([a, b]));
      expect((await servicio.obtenerVehiculos()).map((v) => v.id), ['a', 'b']);
    });

    test('obtenerPorId devuelve el anuncio o null', () async {
      final servicio = VehiculosService.conBackend(_BackendFalso([a, b]));
      expect((await servicio.obtenerPorId('b'))?.marca, 'Mazda');
      expect(await servicio.obtenerPorId('zzz'), isNull);
    });

    test('un fallo del backend sale como ErrorVehiculos', () async {
      final servicio = VehiculosService.conBackend(_BackendFalso([], falla: true));
      expect(servicio.obtenerVehiculos(), throwsA(isA<ErrorVehiculos>()));
      expect(servicio.obtenerPorId('a'), throwsA(isA<ErrorVehiculos>()));
    });
  });
}
