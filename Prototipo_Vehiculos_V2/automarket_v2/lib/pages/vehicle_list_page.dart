import 'package:flutter/material.dart';
import '../models/vehiculo.dart';
import '../widgets/widgets.dart';
import 'vehicle_comparison_page.dart';

// Selección para comparar (F-06, CA-1 a CA-4) agregada por P5 (Emmanuel);
// la página tenía estado ajeno y era de P4.
class VehicleListPage extends StatefulWidget {
  final List<VehiculoAnuncio> vehiculos;
  final List<String> favoritosIds;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<VehiculoAnuncio> onSelectVehicle;
  final ValueChanged<VehiculoAnuncio> onToggleFavorite;

  const VehicleListPage({
    Key? key,
    required this.vehiculos,
    required this.favoritosIds,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onSelectVehicle,
    required this.onToggleFavorite,
  }) : super(key: key);

  @override
  State<VehicleListPage> createState() => _VehicleListPageState();
}

class _VehicleListPageState extends State<VehicleListPage> {
  /// Anuncios marcados, en el orden en que se marcaron. Se guardan los
  /// objetos (no solo los ids) para que una búsqueda que oculte uno marcado
  /// no lo saque de la comparación.
  final Map<String, VehiculoAnuncio> _seleccion = {};
  bool _comparando = false;

  void _alternarSeleccion(VehiculoAnuncio v) {
    if (_seleccion.containsKey(v.id)) {
      setState(() => _seleccion.remove(v.id));
      return;
    }
    if (_seleccion.length >= VehicleComparisonPage.maximo) {
      // CA-4: el quinto no se agrega.
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Puedes comparar hasta ${VehicleComparisonPage.maximo} anuncios',
            ),
          ),
        );
      return;
    }
    setState(() => _seleccion[v.id] = v);
  }

  @override
  Widget build(BuildContext context) {
    if (_comparando) {
      return VehicleComparisonPage(
        anuncios: _seleccion.values.toList(),
        // Quitar desde la comparación desmarca el anuncio aquí (CA-7, CA-8).
        onRemove: (v) => setState(() => _seleccion.remove(v.id)),
        onBack: () => setState(() => _comparando = false),
      );
    }
    return _lista(context);
  }

  Widget _barraComparar() {
    final n = _seleccion.length;
    if (n == 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              n < VehicleComparisonPage.minimo
                  ? '$n seleccionado · Marca al menos ${VehicleComparisonPage.minimo} anuncios para compararlos'
                  : '$n seleccionados (máximo ${VehicleComparisonPage.maximo})',
              key: const ValueKey('contador-seleccion'),
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
          ),
          if (n >= VehicleComparisonPage.minimo)
            AppButton(
              key: const ValueKey('boton-comparar'),
              label: 'Comparar',
              icon: Icons.compare_arrows,
              onPressed: () => setState(() => _comparando = true),
            ),
        ],
      ),
    );
  }

  Widget _lista(BuildContext context) {
    final vehiculos = widget.vehiculos;
    final favoritosIds = widget.favoritosIds;
    final searchQuery = widget.searchQuery;
    final onSearchChanged = widget.onSearchChanged;
    final onSelectVehicle = widget.onSelectVehicle;
    final onToggleFavorite = widget.onToggleFavorite;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTopBar(
          title: 'Explorador de Anuncios (Tu Carro Ya)',
          subtitle: 'Catálogo de vehículos disponibles en tiempo real (${vehiculos.length} anuncios disponibles)',
          actions: [
            const AppStatusBadge(
              label: 'Scraping Activo',
              icon: Icons.sync,
              variant: AppBadgeVariant.success,
            ),
          ],
        ),
        AppSearchField(
          hintText: 'Buscar por modelo, marca, combustible o ciudad...',
          initialValue: searchQuery,
          onChanged: onSearchChanged,
        ),
        _barraComparar(),
        const SizedBox(height: 18),
        Expanded(
          child: vehiculos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.directions_car_outlined, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      Text(
                        searchQuery.isEmpty
                            ? 'No hay vehículos registrados en el catálogo.'
                            : 'No se encontraron vehículos para "$searchQuery"',
                        style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  itemCount: vehiculos.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final vehiculo = vehiculos[index];
                    final isFavorite = favoritosIds.contains(vehiculo.id);

                    return VehicleCard(
                      vehiculo: vehiculo,
                      isFavorite: isFavorite,
                      onToggleFavorite: () => onToggleFavorite(vehiculo),
                      onTap: () => onSelectVehicle(vehiculo),
                      seleccionado: _seleccion.containsKey(vehiculo.id),
                      onToggleSeleccion: () => _alternarSeleccion(vehiculo),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
