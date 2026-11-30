import 'vehiculo.dart';

/// Filtros aplicables a la búsqueda de anuncios (Spec F-04, RF-02 a RF-06).
class FiltrosVehiculo {
  final String? marca;
  final String? modelo;
  final int? anoMin;
  final int? anoMax;
  final double? precioMin;
  final double? precioMax;
  final int? kmMin;
  final int? kmMax;
  final String? ciudad;

  const FiltrosVehiculo({
    this.marca,
    this.modelo,
    this.anoMin,
    this.anoMax,
    this.precioMin,
    this.precioMax,
    this.kmMin,
    this.kmMax,
    this.ciudad,
  });

  /// Indica si hay al menos un filtro de atributo activo.
  bool get hayFiltrosActivos =>
      (marca != null && marca!.trim().isNotEmpty) ||
      (modelo != null && modelo!.trim().isNotEmpty) ||
      anoMin != null ||
      anoMax != null ||
      precioMin != null ||
      precioMax != null ||
      kmMin != null ||
      kmMax != null ||
      (ciudad != null && ciudad!.trim().isNotEmpty);

  /// Cantidad de criterios de filtrado activos.
  int get totalFiltrosActivos {
    int total = 0;
    if (marca != null && marca!.trim().isNotEmpty) total++;
    if (modelo != null && modelo!.trim().isNotEmpty) total++;
    if (anoMin != null || anoMax != null) total++;
    if (precioMin != null || precioMax != null) total++;
    if (kmMin != null || kmMax != null) total++;
    if (ciudad != null && ciudad!.trim().isNotEmpty) total++;
    return total;
  }

  /// Verifica si el anuncio cumple con todos los filtros activos (Regla 1 de F-04).
  ///
  /// Un anuncio sin valor en el atributo filtrado no aparece en ese filtro (Regla 4 y CA-8).
  bool cumple(VehiculoAnuncio v) {
    // Filtro por marca
    if (marca != null && marca!.trim().isNotEmpty) {
      if (!v.tieneMarca) return false;
      if (v.marca.toLowerCase() != marca!.trim().toLowerCase()) {
        return false;
      }
    }

    // Filtro por modelo (línea)
    if (modelo != null && modelo!.trim().isNotEmpty) {
      if (!v.tieneLinea) return false;
      if (v.linea.toLowerCase() != modelo!.trim().toLowerCase()) {
        return false;
      }
    }

    // Filtro por rango de año (CA-4, CA-8)
    if (anoMin != null || anoMax != null) {
      if (v.ano == null) return false;
      if (anoMin != null && v.ano! < anoMin!) return false;
      if (anoMax != null && v.ano! > anoMax!) return false;
    }

    // Filtro por rango de precio (RF-03, CA-5)
    if (precioMin != null || precioMax != null) {
      if (v.precio == null) return false;
      if (precioMin != null && v.precio! < precioMin!) return false;
      if (precioMax != null && v.precio! > precioMax!) return false;
    }

    // Filtro por rango de kilometraje (RF-03, CA-6)
    if (kmMin != null || kmMax != null) {
      if (v.kilometraje == null) return false;
      if (kmMin != null && v.kilometraje! < kmMin!) return false;
      if (kmMax != null && v.kilometraje! > kmMax!) return false;
    }

    // Filtro por ciudad (RF-04, CA-4)
    if (ciudad != null && ciudad!.trim().isNotEmpty) {
      if (!v.tieneCiudad) return false;
      if (v.ciudad.toLowerCase() != ciudad!.trim().toLowerCase()) {
        return false;
      }
    }

    return true;
  }

  /// Retorna una copia con los campos actualizados.
  /// Si se pasa un valor explícito en null se limpia ese filtro.
  FiltrosVehiculo copyWith({
    String? Function()? marca,
    String? Function()? modelo,
    int? Function()? anoMin,
    int? Function()? anoMax,
    double? Function()? precioMin,
    double? Function()? precioMax,
    int? Function()? kmMin,
    int? Function()? kmMax,
    String? Function()? ciudad,
  }) {
    return FiltrosVehiculo(
      marca: marca != null ? marca() : this.marca,
      modelo: modelo != null ? modelo() : this.modelo,
      anoMin: anoMin != null ? anoMin() : this.anoMin,
      anoMax: anoMax != null ? anoMax() : this.anoMax,
      precioMin: precioMin != null ? precioMin() : this.precioMin,
      precioMax: precioMax != null ? precioMax() : this.precioMax,
      kmMin: kmMin != null ? kmMin() : this.kmMin,
      kmMax: kmMax != null ? kmMax() : this.kmMax,
      ciudad: ciudad != null ? ciudad() : this.ciudad,
    );
  }

  /// Quita un filtro específico por su identificador (CA-10).
  FiltrosVehiculo removerFiltro(String tipo) {
    switch (tipo) {
      case 'marca':
        return copyWith(marca: () => null, modelo: () => null);
      case 'modelo':
        return copyWith(modelo: () => null);
      case 'ano':
        return copyWith(anoMin: () => null, anoMax: () => null);
      case 'precio':
        return copyWith(precioMin: () => null, precioMax: () => null);
      case 'km':
        return copyWith(kmMin: () => null, kmMax: () => null);
      case 'ciudad':
        return copyWith(ciudad: () => null);
      default:
        return this;
    }
  }

  /// Retorna una instancia sin ningún filtro activo (A2).
  static const vacio = FiltrosVehiculo();
}
