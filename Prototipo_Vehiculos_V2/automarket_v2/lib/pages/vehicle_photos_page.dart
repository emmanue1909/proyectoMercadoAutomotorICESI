import 'package:flutter/material.dart';
import '../models/vehiculo.dart';
import '../services/fotos_service.dart';
import '../widgets/widgets.dart';

/// Galería de solo lectura con las fotos de un anuncio.
///
/// Las fotos se cargan por fuera de la app, en el panel de Supabase (AD-06):
/// aquí solo se leen y se muestran. Igual que `VehicleComparisonPage`, no
/// navega por su cuenta: avisa con [onBack] y, si no se entrega, cierra la
/// ruta con `Navigator.maybePop`.
class VehiclePhotosPage extends StatefulWidget {
  final VehiculoAnuncio vehiculo;
  final VoidCallback? onBack;

  /// Solo para pruebas; por defecto usa el servicio compartido.
  final FotosService? servicio;

  const VehiclePhotosPage({
    Key? key,
    required this.vehiculo,
    this.onBack,
    this.servicio,
  }) : super(key: key);

  @override
  State<VehiclePhotosPage> createState() => _VehiclePhotosPageState();
}

class _VehiclePhotosPageState extends State<VehiclePhotosPage> {
  late final FotosService _servicio = widget.servicio ?? FotosService();

  List<String> _fotos = const [];
  bool _cargando = true;
  String? _error;
  int _seleccionada = 0;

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
    try {
      final fotos = await _servicio.obtenerFotos(widget.vehiculo.id);
      if (!mounted) return;
      setState(() {
        _fotos = fotos;
        _seleccionada = 0;
        _cargando = false;
      });
    } on ErrorFotos catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.mensaje;
        _cargando = false;
      });
    }
  }

  void _cerrar() {
    final alVolver = widget.onBack;
    if (alVolver != null) {
      alVolver();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTopBar(
          title: widget.vehiculo.titulo,
          subtitle: 'Fotos del anuncio',
          onBack: _cerrar,
        ),
        Expanded(child: _cuerpo()),
      ],
    );
  }

  Widget _cuerpo() {
    if (_cargando) return const AppLoading(mensaje: 'Cargando fotos...');
    if (_error != null) {
      return AppErrorView(mensaje: _error!, onRetry: _cargar);
    }
    if (_fotos.isEmpty) {
      return const AppErrorView(
        mensaje: 'Este anuncio no tiene fotos',
        icono: Icons.photo_library_outlined,
      );
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // El tope de ancho evita que en pantallas anchas la imagen empuje
          // las miniaturas fuera de la vista.
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _imagen(_fotos[_seleccionada],
                      key: const Key('foto-grande')),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Foto ${_seleccionada + 1} de ${_fotos.length}',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _fotos.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) => _miniatura(i),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniatura(int i) {
    final activa = i == _seleccionada;
    return GestureDetector(
      key: Key('miniatura-$i'),
      onTap: () => setState(() => _seleccionada = i),
      child: Container(
        width: 96,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: activa ? const Color(0xFF0F2041) : Colors.grey.shade300,
            width: activa ? 3 : 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: _imagen(_fotos[i]),
        ),
      ),
    );
  }

  /// Una imagen que no carga muestra un ícono: no tumba la página.
  Widget _imagen(String url, {Key? key}) {
    return Image.network(
      url,
      key: key,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progreso) {
        if (progreso == null) return child;
        return const Center(child: CircularProgressIndicator(strokeWidth: 2));
      },
      errorBuilder: (context, error, stack) => Container(
        color: Colors.grey.shade200,
        alignment: Alignment.center,
        child: Icon(Icons.broken_image_outlined, color: Colors.grey.shade500),
      ),
    );
  }
}
