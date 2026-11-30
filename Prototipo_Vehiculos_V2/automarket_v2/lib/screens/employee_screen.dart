import 'package:flutter/material.dart';
import '../core/errores_supabase.dart';
import '../models/filtros_vehiculo.dart';
import '../models/vehiculo.dart';
import '../services/favoritos_service.dart';
import '../services/vehiculos_service.dart';
import '../widgets/widgets.dart';
import '../pages/vehicle_list_page.dart';
import '../pages/vehicle_detail_page.dart';
import '../pages/vehicle_photos_page.dart';
import '../pages/favorites_page.dart';
import '../services/auth_service.dart';

enum MainFlowView {
  lista,
  detalle,
  fotos,
}

class EmployeeScreen extends StatefulWidget {
  const EmployeeScreen({Key? key}) : super(key: key);

  @override
  State<EmployeeScreen> createState() => _EmployeeScreenState();
}

class _EmployeeScreenState extends State<EmployeeScreen> {
  final VehiculosService _service = VehiculosService();
  final FavoritosService _favoritos = FavoritosService();

  // Estado que vive en la Screen anfitriona
  List<VehiculoAnuncio> _vehiculos = [];
  List<String> _favoritosIds = [];
  bool _cargando = true;
  String? _error;

  int _selectedTabIndex = 0;
  MainFlowView _currentFlowView = MainFlowView.lista;
  VehiculoAnuncio? _selectedVehiculo;
  String _searchQuery = '';
  FiltrosVehiculo _filtros = FiltrosVehiculo.vacio;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  /// Los fallos propios de los servicios ya traen su texto; el resto lo
  /// traduce `mensajeDeError`.
  String _mensaje(Object error) {
    if (error is ErrorVehiculos) return error.mensaje;
    if (error is ErrorFavoritos) return error.mensaje;
    return mensajeDeError(error);
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final lista = await _service.obtenerVehiculos();
      if (!mounted) return;
      final favs = await _favoritos.obtenerIds();
      if (!mounted) return;
      setState(() {
        _vehiculos = lista;
        _favoritosIds = favs.toList();
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _mensaje(e);
        _cargando = false;
      });
    }
  }

  // Métodos y callbacks para modificar el estado
  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  void _onFiltrosChanged(FiltrosVehiculo filtros) {
    setState(() {
      _filtros = filtros;
    });
  }

  void _onLimpiarFiltros() {
    setState(() {
      _filtros = FiltrosVehiculo.vacio;
    });
  }

  void _onOpenOriginal(VehiculoAnuncio vehiculo) {
    final url = vehiculo.urlOriginal;
    if (url == null || url.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('No hay enlace al anuncio original disponible'),
          ),
        );
      return;
    }
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text('Abriendo anuncio original: $url'),
          duration: const Duration(seconds: 3),
        ),
      );
  }

  void _onSelectVehicle(VehiculoAnuncio v) {
    setState(() {
      _selectedVehiculo = v;
      _currentFlowView = MainFlowView.detalle;
    });
  }

  void _onVerFotos() {
    setState(() => _currentFlowView = MainFlowView.fotos);
  }

  void _onBackToDetail() {
    setState(() => _currentFlowView = MainFlowView.detalle);
  }

  void _onBackToList() {
    setState(() {
      _currentFlowView = MainFlowView.lista;
      _selectedVehiculo = null;
    });
  }

  Future<void> _onToggleFavorite(VehiculoAnuncio vehiculo) async {
    final yaEsFavorito = _favoritosIds.contains(vehiculo.id);

    try {
      await _favoritos.alternar(vehiculo.id);
      if (!mounted) return;
      final ids = await _favoritos.obtenerIds();
      if (!mounted) return;
      setState(() => _favoritosIds = ids.toList());
    } catch (e) {
      // El corazón no cambia: el estado solo se actualiza si alternar sale bien.
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(_mensaje(e))));
      return;
    }

    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          yaEsFavorito
              ? 'Eliminado de tus favoritos: ${vehiculo.titulo}'
              : '❤️ Añadido a tus favoritos: ${vehiculo.titulo}',
        ),
        duration: const Duration(seconds: 2),
        backgroundColor: yaEsFavorito ? Colors.grey.shade800 : Colors.red.shade700,
      ),
    );
  }

  /// Relee los ids del servicio cuando otra pantalla los cambió (FavoritesPage).
  Future<void> _releerFavoritos() async {
    try {
      final ids = await _favoritos.obtenerIds();
      if (!mounted) return;
      setState(() => _favoritosIds = ids.toList());
    } catch (_) {
      // El contador queda como estaba; FavoritesPage ya mostró su error.
    }
  }

  void _onContactSeller(VehiculoAnuncio vehiculo) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.chat_bubble_outline, color: Color(0xFF0F2041)),
            SizedBox(width: 8),
            Text('Contactar Anunciante'),
          ],
        ),
        content: Text(
          'Deseas iniciar una conversación directa con el publicador (${vehiculo.publicador}) para el vehículo ${vehiculo.titulo}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cerrar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F2041),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Mensaje de contacto enviado al vendedor.'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Enviar Mensaje'),
          ),
        ],
      ),
    );
  }

  Future<void> _cerrarSesion() async {
    try {
      await AuthService().cerrarSesion();
    } on ErrorAutenticacion {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cerrar la sesión')),
      );
    }
  }

  Widget _buildBody() {
    if (_cargando) {
      return const AppLoading(mensaje: 'Cargando anuncios...');
    }
    if (_error != null) {
      return AppErrorView(mensaje: _error!, onRetry: _cargarDatos);
    }

    // Tab 0: Recorrido Principal (Entrar -> Ver Lista -> Abrir Detalle)
    if (_selectedTabIndex == 0) {
      switch (_currentFlowView) {
        case MainFlowView.lista:
          final filtrados = _vehiculos.where((v) {
            if (_searchQuery.isNotEmpty) {
              final q = _searchQuery.toLowerCase();
              final cumpleTexto = v.marca.toLowerCase().contains(q) ||
                  v.linea.toLowerCase().contains(q) ||
                  v.titulo.toLowerCase().contains(q) ||
                  v.ubicacion.toLowerCase().contains(q) ||
                  v.publicador.toLowerCase().contains(q) ||
                  v.combustible.toLowerCase().contains(q);
              if (!cumpleTexto) return false;
            }
            return _filtros.cumple(v);
          }).toList();

          return VehicleListPage(
            vehiculos: filtrados,
            favoritosIds: _favoritosIds,
            searchQuery: _searchQuery,
            onSearchChanged: _onSearchChanged,
            onSelectVehicle: _onSelectVehicle,
            onToggleFavorite: _onToggleFavorite,
            filtros: _filtros,
            onFiltrosChanged: _onFiltrosChanged,
            onLimpiarFiltros: _onLimpiarFiltros,
            todosLosVehiculos: _vehiculos,
          );

        case MainFlowView.detalle:
          if (_selectedVehiculo == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.info_outline, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text(
                    'Este anuncio ya no está disponible',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F2041),
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Volver a la lista',
                    icon: Icons.arrow_back,
                    onPressed: _onBackToList,
                  ),
                ],
              ),
            );
          }
          return VehicleDetailPage(
            vehiculo: _selectedVehiculo!,
            isFavorite: _favoritosIds.contains(_selectedVehiculo!.id),
            onToggleFavorite: () => _onToggleFavorite(_selectedVehiculo!),
            onBack: _onBackToList,
            onContactSeller: () => _onContactSeller(_selectedVehiculo!),
            onVerFotos: _onVerFotos,
            onOpenOriginal: () => _onOpenOriginal(_selectedVehiculo!),
          );

        case MainFlowView.fotos:
          if (_selectedVehiculo == null) {
            return const Center(child: Text('Ningún vehículo seleccionado'));
          }
          return VehiclePhotosPage(
            vehiculo: _selectedVehiculo!,
            onBack: _onBackToDetail,
          );
      }
    }

    // Tab 1: Favoritos
    if (_selectedTabIndex == 1) {
      if (_currentFlowView == MainFlowView.fotos && _selectedVehiculo != null) {
        return VehiclePhotosPage(
          vehiculo: _selectedVehiculo!,
          onBack: _onBackToDetail,
        );
      }
      if (_currentFlowView == MainFlowView.detalle && _selectedVehiculo != null) {
        return VehicleDetailPage(
          vehiculo: _selectedVehiculo!,
          isFavorite: _favoritosIds.contains(_selectedVehiculo!.id),
          onToggleFavorite: () => _onToggleFavorite(_selectedVehiculo!),
          onBack: _onBackToList,
          onContactSeller: () => _onContactSeller(_selectedVehiculo!),
          onVerFotos: _onVerFotos,
        );
      }

      return FavoritesPage(
        onSelectVehicle: _onSelectVehicle,
        onCambio: _releerFavoritos,
        onExplore: () {
          setState(() {
            _selectedTabIndex = 0;
            _currentFlowView = MainFlowView.lista;
          });
        },
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Barra lateral de navegación reutilizable (AppSidebar)
          AppSidebar(
            title: 'AutoMarket Empleado',
            selectedIndex: _selectedTabIndex,
            onItemSelected: (index) {
              setState(() {
                _selectedTabIndex = index;
                _currentFlowView = MainFlowView.lista;
                _selectedVehiculo = null;
              });
            },
            onLogout: _cerrarSesion,
            items: [
              const SidebarItemData(
                icon: Icons.search,
                label: 'Explorar',
              ),
              SidebarItemData(
                icon: Icons.favorite,
                label: 'Favoritos',
                badgeCount: _favoritosIds.length,
              ),
            ],
          ),

          // Pantalla anfitriona que renderiza las Pages
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }
}
