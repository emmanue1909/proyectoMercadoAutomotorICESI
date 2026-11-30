import 'package:flutter/material.dart';
import '../models/vehiculo.dart';
import '../services/vehiculos_service.dart';
import '../widgets/widgets.dart';
import '../pages/vehicle_list_page.dart';
import '../pages/vehicle_detail_page.dart';
import '../pages/vehicle_create_page.dart';
import '../pages/favorites_page.dart';
import '../services/auth_service.dart';

enum MainFlowView {
  lista,
  detalle,
  crear,
}

class EmployeeScreen extends StatefulWidget {
  const EmployeeScreen({Key? key}) : super(key: key);

  @override
  State<EmployeeScreen> createState() => _EmployeeScreenState();
}

class _EmployeeScreenState extends State<EmployeeScreen> {
  final VehiculosService _service = VehiculosService();

  // Estado que vive en la Screen anfitriona
  List<VehiculoAnuncio> _vehiculos = [];
  List<String> _favoritosIds = [];
  bool _cargando = true;

  int _selectedTabIndex = 0;
  MainFlowView _currentFlowView = MainFlowView.lista;
  VehiculoAnuncio? _selectedVehiculo;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    final lista = await _service.obtenerVehiculos();
    final favs = await _service.obtenerFavoritosIds();
    if (mounted) {
      setState(() {
        _vehiculos = lista;
        _favoritosIds = favs;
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

  void _onSelectVehicle(VehiculoAnuncio v) {
    setState(() {
      _selectedVehiculo = v;
      _currentFlowView = MainFlowView.detalle;
    });
  }

  void _onNavigateToCreate() {
    setState(() {
      _currentFlowView = MainFlowView.crear;
    });
  }

  void _onBackToList() {
    setState(() {
      _currentFlowView = MainFlowView.lista;
      _selectedVehiculo = null;
    });
  }

  Future<void> _onCreateVehicle(VehiculoAnuncio nuevo) async {
    await _service.agregarVehiculo(nuevo);
    final listaActualizada = await _service.obtenerVehiculos();
    if (!mounted) return;

    setState(() {
      _vehiculos = listaActualizada;
      _currentFlowView = MainFlowView.lista;
      _selectedVehiculo = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Vehículo "${nuevo.titulo}" publicado exitosamente.'),
        backgroundColor: Colors.green.shade700,
      ),
    );
  }

  Future<void> _onToggleFavorite(VehiculoAnuncio vehiculo) async {
    final yaEsFavorito = _favoritosIds.contains(vehiculo.id);

    setState(() {
      if (yaEsFavorito) {
        _favoritosIds.remove(vehiculo.id);
      } else {
        _favoritosIds.add(vehiculo.id);
      }
    });

    await _service.guardarFavoritosIds(_favoritosIds);

    if (!mounted) return;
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
      return const Center(child: CircularProgressIndicator());
    }

    // Tab 0: Recorrido Principal (Entrar -> Ver Lista -> Abrir Detalle -> Crear Algo)
    if (_selectedTabIndex == 0) {
      switch (_currentFlowView) {
        case MainFlowView.lista:
          final filtrados = _vehiculos.where((v) {
            if (_searchQuery.isEmpty) return true;
            final q = _searchQuery.toLowerCase();
            return v.marca.toLowerCase().contains(q) ||
                v.linea.toLowerCase().contains(q) ||
                v.titulo.toLowerCase().contains(q) ||
                v.ubicacion.toLowerCase().contains(q) ||
                v.publicador.toLowerCase().contains(q) ||
                v.combustible.toLowerCase().contains(q);
          }).toList();

          return VehicleListPage(
            vehiculos: filtrados,
            favoritosIds: _favoritosIds,
            searchQuery: _searchQuery,
            onSearchChanged: _onSearchChanged,
            onSelectVehicle: _onSelectVehicle,
            onToggleFavorite: _onToggleFavorite,
            onNavigateToCreate: _onNavigateToCreate,
          );

        case MainFlowView.detalle:
          if (_selectedVehiculo == null) {
            return const Center(child: Text('Ningún vehículo seleccionado'));
          }
          return VehicleDetailPage(
            vehiculo: _selectedVehiculo!,
            isFavorite: _favoritosIds.contains(_selectedVehiculo!.id),
            onToggleFavorite: () => _onToggleFavorite(_selectedVehiculo!),
            onBack: _onBackToList,
            onContactSeller: () => _onContactSeller(_selectedVehiculo!),
          );

        case MainFlowView.crear:
          return VehicleCreatePage(
            onCreate: _onCreateVehicle,
            onCancel: _onBackToList,
          );
      }
    }

    // Tab 1: Favoritos
    if (_selectedTabIndex == 1) {
      if (_currentFlowView == MainFlowView.detalle && _selectedVehiculo != null) {
        return VehicleDetailPage(
          vehiculo: _selectedVehiculo!,
          isFavorite: _favoritosIds.contains(_selectedVehiculo!.id),
          onToggleFavorite: () => _onToggleFavorite(_selectedVehiculo!),
          onBack: _onBackToList,
          onContactSeller: () => _onContactSeller(_selectedVehiculo!),
        );
      }

      final vehiculosFavoritos = _vehiculos.where((v) => _favoritosIds.contains(v.id)).toList();
      return FavoritesPage(
        favoritos: vehiculosFavoritos,
        onSelectVehicle: _onSelectVehicle,
        onRemoveFavorite: _onToggleFavorite,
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
                label: 'Explorar (Scraping)',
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
