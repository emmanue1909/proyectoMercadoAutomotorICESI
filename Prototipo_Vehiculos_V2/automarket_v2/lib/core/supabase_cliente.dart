import 'package:supabase_flutter/supabase_flutter.dart';

import 'entorno.dart';

/// Arranque y punto único de acceso al cliente de Supabase.
///
/// La aplicación habla directo con Supabase, sin un servidor propio en
/// el medio (AD-01), y solo los servicios usan este cliente: las
/// pantallas les piden los datos a ellos (AD-02).
class SupabaseCliente {
  SupabaseCliente._();

  /// Carga la configuración e inicializa Supabase.
  /// Se llama una sola vez, antes de runApp.
  static Future<void> inicializar() async {
    await Entorno.cargar();

    await Supabase.initialize(
      url: Entorno.supabaseUrl,
      // El parámetro se sigue llamando anonKey en el paquete, pero el
      // valor es la publishable key: Supabase le cambió el nombre y el
      // SDK conservó el anterior por compatibilidad.
      anonKey: Entorno.supabasePublishableKey,
    );
  }

  /// El cliente que usan los servicios para la base de datos,
  /// la autenticación y el almacenamiento.
  static SupabaseClient get cliente => Supabase.instance.client;
}