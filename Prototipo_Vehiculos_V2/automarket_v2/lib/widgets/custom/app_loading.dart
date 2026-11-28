import 'package:flutter/material.dart';

/// Indicador de carga único para toda la aplicación.
///
/// Las pantallas lo usan mientras esperan respuesta de Supabase, en vez
/// de que cada una arme su propio indicador con otro tamaño y otro texto.
class AppLoading extends StatelessWidget {
  /// Texto opcional debajo del indicador, por ejemplo 'Cargando anuncios...'.
  final String? mensaje;

  const AppLoading({Key? key, this.mensaje}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          if (mensaje != null) ...[
            const SizedBox(height: 16),
            Text(
              mensaje!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
          ],
        ],
      ),
    );
  }
}