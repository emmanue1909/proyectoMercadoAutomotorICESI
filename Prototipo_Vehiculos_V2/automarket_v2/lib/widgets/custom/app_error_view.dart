import 'package:flutter/material.dart';

/// Vista de error única para toda la aplicación.
///
/// Recibe un mensaje ya traducido con mensajeDeError (lib/core) y, si se
/// le pasa onRetry, muestra el botón para volver a intentar.
class AppErrorView extends StatelessWidget {
  final String mensaje;
  final VoidCallback? onRetry;
  final IconData icono;

  const AppErrorView({
    Key? key,
    required this.mensaje,
    this.onRetry,
    this.icono = Icons.error_outline,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icono, size: 48, color: Colors.grey[500]),
            const SizedBox(height: 16),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Colors.grey[800]),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}