import 'package:flutter/material.dart';
import '../models/trabajador.dart';
import '../widgets/widgets.dart';

/// Lista de cuentas del módulo de administración (RF-20).
class WorkerListPage extends StatelessWidget {
  final List<Trabajador> trabajadores;
  final int totalSinFiltrar;
  final String searchQuery;

  /// `uuid` del administrador con la sesión abierta, para marcar su fila.
  final String? idCuentaPropia;

  final ValueChanged<String> onSearchChanged;
  final ValueChanged<Trabajador> onEditarWorker;
  final ValueChanged<Trabajador> onCambiarEstadoWorker;
  final VoidCallback onCrearWorker;

  const WorkerListPage({
    Key? key,
    required this.trabajadores,
    required this.totalSinFiltrar,
    required this.searchQuery,
    required this.idCuentaPropia,
    required this.onSearchChanged,
    required this.onEditarWorker,
    required this.onCambiarEstadoWorker,
    required this.onCrearWorker,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final activas = trabajadores.where((t) => t.activo).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTopBar(
          title: 'Gestión de Empleados',
          subtitle:
              'Cuentas registradas en AutoMarket · ${trabajadores.length} en '
              'pantalla, $activas activas',
          actions: [
            AppButton(
              label: 'Crear empleado',
              icon: Icons.person_add_alt_1,
              variant: AppButtonVariant.primary,
              onPressed: onCrearWorker,
            ),
          ],
        ),
        AppSearchField(
          hintText: 'Buscar por nombre, correo, rol o sede...',
          initialValue: searchQuery,
          onChanged: onSearchChanged,
        ),
        const SizedBox(height: 18),
        Expanded(
          child: trabajadores.isEmpty ? _vacio() : _lista(),
        ),
      ],
    );
  }

  Widget _lista() {
    return ListView.separated(
      itemCount: trabajadores.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final t = trabajadores[index];
        return WorkerCard(
          trabajador: t,
          esCuentaPropia: t.id == idCuentaPropia,
          onEditar: () => onEditarWorker(t),
          onCambiarEstado: () => onCambiarEstadoWorker(t),
        );
      },
    );
  }

  /// Dos vacíos distintos: que no haya ninguna cuenta (CA-8) y que la búsqueda
  /// no encuentre nada, que no es lo mismo.
  Widget _vacio() {
    final sinNinguna = totalSinFiltrar == 0;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.people_outline, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            sinNinguna
                ? 'Aún no hay empleados'
                : 'No se encontraron resultados para "$searchQuery"',
            style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          if (sinNinguna)
            AppButton(
              label: 'Crear empleado',
              icon: Icons.add,
              onPressed: onCrearWorker,
            ),
        ],
      ),
    );
  }
}