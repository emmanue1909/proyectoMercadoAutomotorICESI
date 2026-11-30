import 'package:flutter/material.dart';
import '../models/vehiculo.dart';
import '../widgets/widgets.dart';

/// Vista comparativa de anuncios, lado a lado (RF-12 a RF-14).
///
/// Solo recibe y muestra: los anuncios llegan por constructor y la pantalla
/// no los busca. Quien navegue hasta aquí decide cuáles se comparan.
class VehicleComparisonPage extends StatefulWidget {
  static const int minimo = 2;
  static const int maximo = 4;

  final List<VehiculoAnuncio> anuncios;

  /// Avisa qué anuncio se quitó de la vista.
  final ValueChanged<VehiculoAnuncio>? onRemove;

  /// Vuelve a la pantalla anterior. La barra superior muestra el botón de
  /// volver y se llama también cuando al quitar un anuncio quedarían menos
  /// de 2. Si no se entrega, ese cierre usa `Navigator.maybePop`.
  final VoidCallback? onBack;

  const VehicleComparisonPage({
    Key? key,
    required this.anuncios,
    this.onRemove,
    this.onBack,
  }) : super(key: key);

  @override
  State<VehicleComparisonPage> createState() => _VehicleComparisonPageState();
}

class _VehicleComparisonPageState extends State<VehicleComparisonPage> {
  static const String _noDisponible = 'No disponible';
  static const double _anchoRotulos = 130;
  static const double _anchoColumna = 200;

  late List<VehiculoAnuncio> _anuncios = List.of(widget.anuncios);

  @override
  void didUpdateWidget(VehicleComparisonPage anterior) {
    super.didUpdateWidget(anterior);
    if (!identical(anterior.anuncios, widget.anuncios)) {
      _anuncios = List.of(widget.anuncios);
    }
  }

  void _quitar(int indice) {
    final quitado = _anuncios[indice];

    // Si quedarían menos de 2, la comparación se cierra y se vuelve a la
    // pantalla anterior (spec F-06, A3 y CA-8). La vista no se redibuja con
    // un solo anuncio: quien la abrió decide qué mostrar.
    if (_anuncios.length - 1 < VehicleComparisonPage.minimo) {
      widget.onRemove?.call(quitado);
      _cerrar();
      return;
    }

    setState(() => _anuncios.removeAt(indice));
    widget.onRemove?.call(quitado);
  }

  /// Las pantallas del proyecto no navegan solas: avisan con `onBack` y la
  /// pantalla anfitriona cambia la vista. Si esta se abrió como ruta y no se
  /// entregó `onBack`, se cierra la ruta.
  void _cerrar() {
    final alVolver = widget.onBack;
    if (alVolver != null) {
      alVolver();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  String? _errorDeRango() {
    if (_anuncios.length < VehicleComparisonPage.minimo) {
      return 'Marca al menos ${VehicleComparisonPage.minimo} anuncios para compararlos';
    }
    if (_anuncios.length > VehicleComparisonPage.maximo) {
      return 'Puedes comparar hasta ${VehicleComparisonPage.maximo} anuncios';
    }
    return null;
  }

  /// Un texto vacío no se reemplaza por un valor supuesto.
  String _textoOAusente(String? valor) {
    final limpio = valor?.trim() ?? '';
    return limpio.isEmpty ? _noDisponible : limpio;
  }

  /// Un precio ausente es nulo; un 0 (que el formulario no admite) tampoco
  /// es un precio publicado.
  String _precio(VehiculoAnuncio v) =>
      (v.precio ?? 0) > 0 ? v.precioFormateado : _noDisponible;

  List<(String, String Function(VehiculoAnuncio))> get _filas => [
        ('Marca', (v) => _textoOAusente(v.marca)),
        ('Modelo', (v) => _textoOAusente(v.linea)),
        ('Año', (v) => v.anoTexto),
        ('Precio publicado', _precio),
        ('Kilometraje', (v) => v.kilometrajeFormateado),
        ('Ciudad', (v) => _textoOAusente(v.ciudad)),
        ('Publicador', (v) => _textoOAusente(v.publicador)),
        ('Transmisión', (v) => _textoOAusente(v.transmision)),
        ('Combustible', (v) => _textoOAusente(v.combustible)),
        ('Color', (v) => _textoOAusente(v.color)),
        ('Descripción', (v) => _textoOAusente(v.descripcion)),
      ];

  @override
  Widget build(BuildContext context) {
    final error = _errorDeRango();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTopBar(
          title: 'Comparar anuncios',
          subtitle: error == null
              ? 'Comparando ${_anuncios.length} anuncios'
              : null,
          onBack: widget.onBack,
        ),
        Expanded(
          child: error != null
              ? AppErrorView(mensaje: error, icono: Icons.compare_arrows)
              : _tabla(),
        ),
      ],
    );
  }

  Widget _tabla() {
    final ancho = _anchoRotulos + _anchoColumna * _anuncios.length;

    return SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: ancho,
          child: AppCard(
            padding: const EdgeInsets.all(16),
            child: Table(
              columnWidths: {
                0: const FixedColumnWidth(_anchoRotulos),
                for (var i = 1; i <= _anuncios.length; i++)
                  i: const FixedColumnWidth(_anchoColumna),
              },
              defaultVerticalAlignment: TableCellVerticalAlignment.top,
              children: [
                _encabezado(),
                for (final fila in _filas) _fila(fila.$1, fila.$2),
              ],
            ),
          ),
        ),
      ),
    );
  }

  TableRow _encabezado() {
    return TableRow(
      children: [
        const SizedBox.shrink(),
        for (var i = 0; i < _anuncios.length; i++)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _anuncios[i].titulo,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F2041),
                  ),
                ),
                const SizedBox(height: 8),
                AppButton(
                  key: ValueKey('quitar-$i'),
                  label: 'Quitar',
                  icon: Icons.close,
                  variant: AppButtonVariant.outlined,
                  onPressed: () => _quitar(i),
                ),
              ],
            ),
          ),
      ],
    );
  }

  TableRow _fila(String rotulo, String Function(VehiculoAnuncio) valor) {
    return TableRow(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Text(
            rotulo,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
        ),
        for (final anuncio in _anuncios)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            child: Text(
              valor(anuncio),
              style: TextStyle(
                fontSize: 14,
                color: valor(anuncio) == _noDisponible
                    ? Colors.grey.shade500
                    : Colors.grey.shade900,
              ),
            ),
          ),
      ],
    );
  }
}
