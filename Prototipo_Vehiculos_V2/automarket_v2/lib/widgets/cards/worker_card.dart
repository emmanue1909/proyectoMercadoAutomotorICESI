import 'package:flutter/material.dart';
import '../../models/trabajador.dart';
import '../bars/app_status_badge.dart';
import '../buttons/app_button.dart';

/// Una cuenta en la lista del administrador.
///
/// Ya no muestra cédula ni fecha de ingreso: la tabla `usuarios` no tiene esas
/// columnas. En su lugar muestra el rol y el estado de la cuenta, que es lo
/// que el administrador necesita ver (RF-20).
class WorkerCard extends StatelessWidget {
  final Trabajador trabajador;
  final VoidCallback onEditar;
  final VoidCallback onCambiarEstado;

  /// El administrador no puede desactivar su propia cuenta (CA-10).
  final bool esCuentaPropia;

  const WorkerCard({
    Key? key,
    required this.trabajador,
    required this.onEditar,
    required this.onCambiarEstado,
    this.esCuentaPropia = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final activa = trabajador.activo;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor:
                  activa ? const Color(0xFF0F2041) : Colors.grey.shade400,
              child: Text(
                trabajador.nombre.isNotEmpty
                    ? trabajador.nombre[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        trabajador.nombre,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F2041),
                        ),
                      ),
                      AppStatusBadge(
                        label: trabajador.rolVisible,
                        variant: trabajador.esAdministrador
                            ? AppBadgeVariant.purple
                            : AppBadgeVariant.info,
                      ),
                      AppStatusBadge(
                        label: trabajador.estadoVisible,
                        variant: activa
                            ? AppBadgeVariant.success
                            : AppBadgeVariant.neutral,
                      ),
                      if (esCuentaPropia)
                        const AppStatusBadge(
                          label: 'Tu cuenta',
                          variant: AppBadgeVariant.warning,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      _dato(Icons.email_outlined, trabajador.correo),
                      _dato(Icons.phone_outlined, trabajador.telefonoVisible),
                      _dato(
                        Icons.location_on_outlined,
                        trabajador.sucursalVisible,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            AppIconButton(
              icon: Icons.edit_outlined,
              color: const Color(0xFF0F2041),
              tooltip: 'Editar datos',
              onPressed: onEditar,
            ),
            AppIconButton(
              icon: activa ? Icons.person_off_outlined : Icons.person_add_alt_1,
              color: esCuentaPropia
                  ? Colors.grey
                  : (activa ? Colors.redAccent : Colors.green),
              tooltip: esCuentaPropia
                  ? 'No puedes desactivar tu propia cuenta'
                  : (activa ? 'Desactivar cuenta' : 'Activar cuenta'),
              onPressed: esCuentaPropia ? null : onCambiarEstado,
            ),
          ],
        ),
      ),
    );
  }

  Widget _dato(IconData icono, String texto) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icono, size: 16, color: Colors.grey),
        const SizedBox(width: 4),
        Text(texto, style: TextStyle(color: Colors.grey.shade700, fontSize: 13)),
      ],
    );
  }
}