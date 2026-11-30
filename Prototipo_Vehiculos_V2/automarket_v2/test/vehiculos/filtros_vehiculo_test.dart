import 'package:flutter_test/flutter_test.dart';
import 'package:automarket_v2/models/vehiculo.dart';
import 'package:automarket_v2/models/filtros_vehiculo.dart';

void main() {
  group('FiltrosVehiculo (Spec F-04)', () {
    const v1 = VehiculoAnuncio(
      id: 'v1',
      marca: 'Renault',
      linea: 'Logan',
      ano: 2020,
      precio: 35000000.0,
      kilometraje: 30000,
      ciudad: 'Cali',
    );

    const v2 = VehiculoAnuncio(
      id: 'v2',
      marca: 'Mazda',
      linea: '3',
      ano: 2017,
      precio: 65000000.0,
      kilometraje: 60000,
      ciudad: 'Medellín',
    );

    const vSinAno = VehiculoAnuncio(
      id: 'v3',
      marca: 'Toyota',
      linea: 'Hilux',
      precio: 120000000.0,
      kilometraje: 15000,
      ciudad: 'Bogotá',
    );

    test('hayFiltrosActivos reporta false cuando no hay criterios', () {
      expect(FiltrosVehiculo.vacio.hayFiltrosActivos, isFalse);
      expect(FiltrosVehiculo.vacio.totalFiltrosActivos, 0);
    });

    test('CA-4: Filtro por rango de año y ciudad', () {
      const filtros = FiltrosVehiculo(
        anoMin: 2018,
        anoMax: 2022,
        ciudad: 'Cali',
      );
      expect(filtros.cumple(v1), isTrue);
      expect(filtros.cumple(v2), isFalse); // Medellín y 2017
      expect(filtros.cumple(vSinAno), isFalse); // Bogotá y sin año
    });

    test('CA-5: Filtro por rango de precio publicado (COP)', () {
      const filtros = FiltrosVehiculo(
        precioMin: 30000000.0,
        precioMax: 50000000.0,
      );
      expect(filtros.cumple(v1), isTrue); // 35M está en rango
      expect(filtros.cumple(v2), isFalse); // 65M supera el rango
    });

    test('CA-6: Filtro por rango de kilometraje (km)', () {
      const filtros = FiltrosVehiculo(
        kmMin: 0,
        kmMax: 50000,
      );
      expect(filtros.cumple(v1), isTrue); // 30.000 km
      expect(filtros.cumple(v2), isFalse); // 60.000 km supera 50k
    });

    test('CA-8: Anuncio sin año no aparece al filtrar por año', () {
      const filtros = FiltrosVehiculo(
        anoMin: 2018,
        anoMax: 2022,
      );
      expect(filtros.cumple(vSinAno), isFalse);
    });

    test('CA-10: Quitar un filtro específico con removerFiltro conserva los demás', () {
      const fInicial = FiltrosVehiculo(
        marca: 'Renault',
        ciudad: 'Cali',
        anoMin: 2019,
      );
      expect(fInicial.totalFiltrosActivos, 3);

      final fSinMarca = fInicial.removerFiltro('marca');
      expect(fSinMarca.marca, isNull);
      expect(fSinMarca.ciudad, 'Cali');
      expect(fSinMarca.anoMin, 2019);
      expect(fSinMarca.totalFiltrosActivos, 2);

      final fSinCiudad = fSinMarca.removerFiltro('ciudad');
      expect(fSinCiudad.ciudad, isNull);
      expect(fSinCiudad.anoMin, 2019);
      expect(fSinCiudad.totalFiltrosActivos, 1);
    });
  });
}
