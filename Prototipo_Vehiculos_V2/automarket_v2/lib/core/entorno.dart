import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Lee la configuración de la aplicación desde el archivo .env.
///
/// Ni la URL ni la llave están escritas en el código: se leen de la
/// configuración, para no filtrar credenciales y para poder cambiar de
/// proyecto sin tocar diez archivos (AD-09).
class Entorno {
  // Constructor privado: esta clase no se instancia, solo se consulta.
  Entorno._();

  static const String _archivo = '.env';

  /// Carga el archivo .env en memoria. Se llama una sola vez, al arrancar.
  static Future<void> cargar() => dotenv.load(fileName: _archivo);

  static String get supabaseUrl => _exigir('SUPABASE_URL');

  static String get supabasePublishableKey => _exigir('SUPABASE_PUBLISHABLE_KEY');

  /// Devuelve el valor de la variable, o falla con un mensaje que dice
  /// qué hacer. Es preferible a devolver una cadena vacía: así el error
  /// aparece al arrancar y no como un fallo raro de red más adelante.
  static String _exigir(String clave) {
    final valor = dotenv.maybeGet(clave);
    if (valor == null || valor.trim().isEmpty) {
      throw StateError(
        'Falta la variable $clave en el archivo .env. '
        'Copia .env.example a .env y llena los valores del proyecto de Supabase.',
      );
    }
    return valor.trim();
  }
}