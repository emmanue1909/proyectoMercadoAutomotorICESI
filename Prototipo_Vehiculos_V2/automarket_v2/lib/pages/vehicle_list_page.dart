import 'package:flutter/material.dart';
import '../models/filtros_vehiculo.dart';
import '../models/vehiculo.dart';
import '../widgets/widgets.dart';
import 'vehicle_comparison_page.dart';

// Selección para comparar (F-06, CA-1 a CA-4) agregada por P5 (Emmanuel);
// Búsqueda y Filtros estructurados (F-04, RF-01 a RF-06, CA-1 a CA-12) de P4.
class VehicleListPage extends StatefulWidget {
  final List<VehiculoAnuncio> vehiculos;
  final List<String> favoritosIds;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<VehiculoAnuncio> onSelectVehicle;
  final ValueChanged<VehiculoAnuncio> onToggleFavorite;

  /// Filtros activos aplicados a la lista (F-04).
  final FiltrosVehiculo filtros;
  final ValueChanged<FiltrosVehiculo>? onFiltrosChanged;
  final VoidCallback? onLimpiarFiltros;

  /// Conjunto total de vehículos del catálogo para extraer marcas, modelos y ciudades.
  final List<VehiculoAnuncio>? todosLosVehiculos;

  const VehicleListPage({
    Key? key,
    required this.vehiculos,
    required this.favoritosIds,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onSelectVehicle,
    required this.onToggleFavorite,
    this.filtros = FiltrosVehiculo.vacio,
    this.onFiltrosChanged,
    this.onLimpiarFiltros,
    this.todosLosVehiculos,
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

  bool _panelFiltrosAbierto = false;
  String? _marcaSeleccionada;
  String? _modeloSeleccionado;
  String? _ciudadSeleccionada;

  late TextEditingController _anoMinCtrl;
  late TextEditingController _anoMaxCtrl;
  late TextEditingController _precioMinCtrl;
  late TextEditingController _precioMaxCtrl;
  late TextEditingController _kmMinCtrl;
  late TextEditingController _kmMaxCtrl;

  @override
  void initState() {
    super.initState();
    _sincronizarControladores(widget.filtros);
  }

  void _sincronizarControladores(FiltrosVehiculo f) {
    _marcaSeleccionada = f.marca;
    _modeloSeleccionado = f.modelo;
    _ciudadSeleccionada = f.ciudad;
    _anoMinCtrl = TextEditingController(text: f.anoMin?.toString() ?? '');
    _anoMaxCtrl = TextEditingController(text: f.anoMax?.toString() ?? '');
    _precioMinCtrl = TextEditingController(
        text: f.precioMin != null ? f.precioMin!.round().toString() : '');
    _precioMaxCtrl = TextEditingController(
        text: f.precioMax != null ? f.precioMax!.round().toString() : '');
    _kmMinCtrl = TextEditingController(text: f.kmMin?.toString() ?? '');
    _kmMaxCtrl = TextEditingController(text: f.kmMax?.toString() ?? '');
  }

  @override
  void didUpdateWidget(VehicleListPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filtros != widget.filtros) {
      _marcaSeleccionada = widget.filtros.marca;
      _modeloSeleccionado = widget.filtros.modelo;
      _ciudadSeleccionada = widget.filtros.ciudad;
      _anoMinCtrl.text = widget.filtros.anoMin?.toString() ?? '';
      _anoMaxCtrl.text = widget.filtros.anoMax?.toString() ?? '';
      _precioMinCtrl.text = widget.filtros.precioMin != null
          ? widget.filtros.precioMin!.round().toString()
          : '';
      _precioMaxCtrl.text = widget.filtros.precioMax != null
          ? widget.filtros.precioMax!.round().toString()
          : '';
      _kmMinCtrl.text = widget.filtros.kmMin?.toString() ?? '';
      _kmMaxCtrl.text = widget.filtros.kmMax?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _anoMinCtrl.dispose();
    _anoMaxCtrl.dispose();
    _precioMinCtrl.dispose();
    _precioMaxCtrl.dispose();
    _kmMinCtrl.dispose();
    _kmMaxCtrl.dispose();
    super.dispose();
  }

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

  void _aplicarFiltros() {
    final anoMin = int.tryParse(_anoMinCtrl.text.trim());
    final anoMax = int.tryParse(_anoMaxCtrl.text.trim());
    final precioMin = double.tryParse(_precioMinCtrl.text.trim());
    final precioMax = double.tryParse(_precioMaxCtrl.text.trim());
    final kmMin = int.tryParse(_kmMinCtrl.text.trim());
    final kmMax = int.tryParse(_kmMaxCtrl.text.trim());

    // Validación de rangos (CA-11): valor inicial mayor que final.
    final anoInvalido = anoMin != null && anoMax != null && anoMin > anoMax;
    final precioInvalido =
        precioMin != null && precioMax != null && precioMin > precioMax;
    final kmInvalido = kmMin != null && kmMax != null && kmMin > kmMax;

    if (anoInvalido || precioInvalido || kmInvalido) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('El rango no es válido'),
            backgroundColor: Colors.red,
          ),
        );
      return;
    }

    final nuevos = FiltrosVehiculo(
      marca: _marcaSeleccionada,
      modelo: _modeloSeleccionado,
      anoMin: anoMin,
      anoMax: anoMax,
      precioMin: precioMin,
      precioMax: precioMax,
      kmMin: kmMin,
      kmMax: kmMax,
      ciudad: _ciudadSeleccionada,
    );

    widget.onFiltrosChanged?.call(nuevos);
    setState(() => _panelFiltrosAbierto = false);
  }

  void _removerFiltro(String tipo) {
    final actualizados = widget.filtros.removerFiltro(tipo);
    widget.onFiltrosChanged?.call(actualizados);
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

  Widget _panelFiltros(BuildContext context) {
    final fuente = widget.todosLosVehiculos ?? widget.vehiculos;
    final marcas = fuente
        .where((v) => v.tieneMarca)
        .map((v) => v.marca)
        .toSet()
        .toList()
      ..sort();

    // Modelos disponibles: solo los de la marca elegida si hay marca seleccionada (CA-3).
    final modelos = (_marcaSeleccionada != null && _marcaSeleccionada!.isNotEmpty)
        ? (fuente
            .where((v) =>
                v.tieneMarca &&
                v.marca.toLowerCase() == _marcaSeleccionada!.toLowerCase() &&
                v.tieneLinea)
            .map((v) => v.linea)
            .toSet()
            .toList()
          ..sort())
        : (fuente
            .where((v) => v.tieneLinea)
            .map((v) => v.linea)
            .toSet()
            .toList()
          ..sort());

    final ciudades = fuente
        .where((v) => v.tieneCiudad)
        .map((v) => v.ciudad)
        .toSet()
        .toList()
      ..sort();

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Filtros de Búsqueda',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F2041),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => setState(() => _panelFiltrosAbierto = false),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Marca y Modelo
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: marcas.contains(_marcaSeleccionada)
                      ? _marcaSeleccionada
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Marca',
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  hint: const Text('Todas las marcas'),
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('Todas las marcas'),
                    ),
                    for (final m in marcas)
                      DropdownMenuItem<String>(value: m, child: Text(m)),
                  ],
                  onChanged: (val) {
                    setState(() {
                      _marcaSeleccionada = val;
                      // Si el modelo ya no pertenece a la nueva marca, se deselecciona.
                      if (_modeloSeleccionado != null) {
                        final validos = fuente
                            .where((v) =>
                                val == null ||
                                (v.tieneMarca &&
                                    v.marca.toLowerCase() ==
                                        val.toLowerCase()))
                            .map((v) => v.linea)
                            .toSet();
                        if (!validos.contains(_modeloSeleccionado)) {
                          _modeloSeleccionado = null;
                        }
                      }
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: modelos.contains(_modeloSeleccionado)
                      ? _modeloSeleccionado
                      : null,
                  decoration: const InputDecoration(
                    labelText: 'Modelo',
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  hint: const Text('Todos los modelos'),
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('Todos los modelos'),
                    ),
                    for (final mod in modelos)
                      DropdownMenuItem<String>(value: mod, child: Text(mod)),
                  ],
                  onChanged: (val) => setState(() => _modeloSeleccionado = val),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Rango de Año
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: 'Año Mínimo',
                  hintText: 'Ej. 2018',
                  controller: _anoMinCtrl,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  label: 'Año Máximo',
                  hintText: 'Ej. 2022',
                  controller: _anoMaxCtrl,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Rango de Precio (COP)
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: 'Precio Mínimo (COP)',
                  hintText: 'Ej. 30000000',
                  controller: _precioMinCtrl,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  label: 'Precio Máximo (COP)',
                  hintText: 'Ej. 50000000',
                  controller: _precioMaxCtrl,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Rango de Kilometraje (km) y Ciudad
          Row(
            children: [
              Expanded(
                child: AppTextField(
                  label: 'Km Mínimo',
                  hintText: 'Ej. 0',
                  controller: _kmMinCtrl,
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  label: 'Km Máximo',
                  hintText: 'Ej. 50000',
                  controller: _kmMaxCtrl,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Ciudad
          DropdownButtonFormField<String>(
            value: ciudades.contains(_ciudadSeleccionada)
                ? _ciudadSeleccionada
                : null,
            decoration: const InputDecoration(
              labelText: 'Ciudad',
              border: OutlineInputBorder(),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            hint: const Text('Todas las ciudades'),
            isExpanded: true,
            items: [
              const DropdownMenuItem<String>(
                value: null,
                child: Text('Todas las ciudades'),
              ),
              for (final c in ciudades)
                DropdownMenuItem<String>(value: c, child: Text(c)),
            ],
            onChanged: (val) => setState(() => _ciudadSeleccionada = val),
          ),
          const SizedBox(height: 16),
          // Botones de acción
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () {
                  widget.onLimpiarFiltros?.call();
                  setState(() {
                    _sincronizarControladores(FiltrosVehiculo.vacio);
                    _panelFiltrosAbierto = false;
                  });
                },
                child: const Text('Limpiar Filtros'),
              ),
              const SizedBox(width: 12),
              AppButton(
                label: 'Aplicar Filtros',
                icon: Icons.check,
                onPressed: _aplicarFiltros,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chipsFiltrosActivos() {
    final f = widget.filtros;
    if (!f.hayFiltrosActivos) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          if (f.marca != null && f.marca!.isNotEmpty)
            Chip(
              label: Text('Marca: ${f.marca}'),
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () => _removerFiltro('marca'),
            ),
          if (f.modelo != null && f.modelo!.isNotEmpty)
            Chip(
              label: Text('Modelo: ${f.modelo}'),
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () => _removerFiltro('modelo'),
            ),
          if (f.anoMin != null || f.anoMax != null)
            Chip(
              label: Text('Año: ${f.anoMin ?? ''} - ${f.anoMax ?? ''}'),
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () => _removerFiltro('ano'),
            ),
          if (f.precioMin != null || f.precioMax != null)
            Chip(
              label: Text(
                  'Precio: ${f.precioMin != null ? '\$ ${f.precioMin!.round()} COP' : ''} - ${f.precioMax != null ? '\$ ${f.precioMax!.round()} COP' : ''}'),
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () => _removerFiltro('precio'),
            ),
          if (f.kmMin != null || f.kmMax != null)
            Chip(
              label: Text('Km: ${f.kmMin ?? ''} - ${f.kmMax ?? ''} km'),
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () => _removerFiltro('km'),
            ),
          if (f.ciudad != null && f.ciudad!.isNotEmpty)
            Chip(
              label: Text('Ciudad: ${f.ciudad}'),
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () => _removerFiltro('ciudad'),
            ),
          ActionChip(
            avatar: const Icon(Icons.clear_all, size: 16),
            label: const Text('Quitar todos los filtros'),
            onPressed: () {
              widget.onLimpiarFiltros?.call();
              setState(() {
                _sincronizarControladores(FiltrosVehiculo.vacio);
              });
            },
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
    final filtros = widget.filtros;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppTopBar(
          title: 'Explorador de Anuncios',
          subtitle: 'Catálogo de vehículos disponibles en la plataforma',
        ),
        AppSearchField(
          hintText: 'Buscar por modelo, marca, combustible o ciudad...',
          initialValue: searchQuery,
          onChanged: onSearchChanged,
        ),
        // Barra con contador de total de resultados y botón de filtros (CA-1, RF-05)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total de resultados: ${vehiculos.length}',
                key: const ValueKey('contador-resultados'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F2041),
                ),
              ),
              AppButton(
                key: const ValueKey('boton-toggle-filtros'),
                label: filtros.hayFiltrosActivos
                    ? 'Filtros (${filtros.totalFiltrosActivos})'
                    : 'Filtros',
                icon: Icons.filter_list,
                variant: filtros.hayFiltrosActivos
                    ? AppButtonVariant.primary
                    : AppButtonVariant.outlined,
                onPressed: () {
                  setState(
                      () => _panelFiltrosAbierto = !_panelFiltrosAbierto);
                },
              ),
            ],
          ),
        ),
        if (_panelFiltrosAbierto) _panelFiltros(context),
        _chipsFiltrosActivos(),
        _barraComparar(),
        const SizedBox(height: 12),
        Expanded(
          child: vehiculos.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.directions_car_outlined,
                            size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        Text(
                          filtros.hayFiltrosActivos
                              ? 'No hay anuncios con estos filtros'
                              : (searchQuery.isNotEmpty
                                  ? 'No se encontraron vehículos para "$searchQuery"'
                                  : 'Aún no hay anuncios disponibles'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500),
                        ),
                        if (filtros.hayFiltrosActivos) ...[
                          const SizedBox(height: 16),
                          AppButton(
                            label: 'Quitar filtros',
                            icon: Icons.filter_alt_off,
                            variant: AppButtonVariant.outlined,
                            onPressed: () {
                              widget.onLimpiarFiltros?.call();
                              setState(() {
                                _sincronizarControladores(
                                    FiltrosVehiculo.vacio);
                              });
                            },
                          ),
                        ],
                      ],
                    ),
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
