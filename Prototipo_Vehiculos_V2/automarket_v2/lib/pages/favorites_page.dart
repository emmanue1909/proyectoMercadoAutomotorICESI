import 'package:flutter/material.dart';
import '../core/errores_supabase.dart';
import '../models/vehiculo.dart';
import '../services/favoritos_service.dart';
// TODO(P4): cuando VehiculosService use Supabase, reemplazar esta fuente de datos
import '../services/vehiculos_service.dart';
import '../widgets/widgets.dart';

/// Lista de los anuncios que la cuenta marcó como favoritos.
///
/// Los ids salen de [FavoritosService]; la página los cruza con los
/// anuncios que tenga [VehiculosService].
class FavoritesPage extends StatefulWidget {
  /// Se conservan por compatibilidad con quien construye la página y se
  /// ignoran: los favoritos se leen y se cambian en [FavoritosService].
  final List<VehiculoAnuncio>? favoritos;
  final ValueChanged<VehiculoAnuncio>? onRemoveFavorite;

  final ValueChanged<VehiculoAnuncio> onSelectVehicle;
  final VoidCallback onExplore;

  /// Si no se entrega, usa la instancia compartida.
  final FavoritosService? favoritosService;

  const FavoritesPage({
    Key? key,
    this.favoritos,
    this.onRemoveFavorite,
    required this.onSelectVehicle,
    required this.onExplore,
    this.favoritosService,
  }) : super(key: key);

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  FavoritosService get _favoritos =>
      widget.favoritosService ?? FavoritosService();

  bool _cargando = true;
  String? _error;
  List<VehiculoAnuncio> _vehiculos = const [];

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    List<VehiculoAnuncio> vehiculos = const [];
    String? error;
    try {
      final ids = await _favoritos.obtenerIds();
      // TODO(P4): cuando VehiculosService use Supabase, reemplazar esta fuente de datos
      final todos = await VehiculosService().obtenerVehiculos();
      vehiculos = todos.where((v) => ids.contains(v.id)).toList();
    } on ErrorFavoritos catch (e) {
      error = e.mensaje;
    } catch (e) {
      error = mensajeDeError(e);
    }

    if (!mounted) return;
    setState(() {
      _cargando = false;
      _error = error;
      _vehiculos = vehiculos;
    });
  }

  Future<void> _alternar(VehiculoAnuncio vehiculo) async {
    String? error;
    try {
      await _favoritos.alternar(vehiculo.id);
    } on ErrorFavoritos catch (e) {
      error = e.mensaje;
    } catch (e) {
      error = mensajeDeError(e);
    }

    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(error)));
      return;
    }

    // alternar ya actualizó la memoria del servicio: solo se relee de ahí.
    final ids = await _favoritos.obtenerIds().catchError((_) => <String>{});
    if (!mounted) return;
    setState(() {
      _vehiculos = _vehiculos.where((v) => ids.contains(v.id)).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const AppLoading(mensaje: 'Cargando tus favoritos...');
    }
    if (_error != null) {
      return AppErrorView(mensaje: _error!, onRetry: _cargar);
    }

    final favoritos = _vehiculos;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTopBar(
          title: 'Mis Vehículos Favoritos',
          subtitle: 'Vehículos guardados para seguimiento y compra (${favoritos.length} guardados)',
          actions: [
            if (favoritos.isNotEmpty)
              AppStatusBadge(
                label: '${favoritos.length} en Favoritos',
                icon: Icons.favorite,
                variant: AppBadgeVariant.danger,
              ),
          ],
        ),
        Expanded(
          child: favoritos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.favorite_border, size: 64, color: Colors.grey.shade400),
                      const SizedBox(height: 12),
                      const Text(
                        'Aún no tienes vehículos en favoritos.',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F2041),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Ve a la pestaña "Explorar (Scraping)" y presiona el corazón de cualquier anuncio para guardarlo aquí.',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
                      ),
                      const SizedBox(height: 18),
                      AppButton(
                        label: 'Explorar Anuncios',
                        icon: Icons.search,
                        onPressed: widget.onExplore,
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  itemCount: favoritos.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final vehiculo = favoritos[index];
                    return VehicleCard(
                      vehiculo: vehiculo,
                      isFavorite: true,
                      onToggleFavorite: () => _alternar(vehiculo),
                      onTap: () => widget.onSelectVehicle(vehiculo),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
