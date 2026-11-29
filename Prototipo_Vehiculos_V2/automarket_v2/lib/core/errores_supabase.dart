import 'package:supabase_flutter/supabase_flutter.dart';

/// Traduce los errores de Supabase a mensajes en español que sí se le
/// pueden mostrar a un usuario.
///
/// Las pantallas no muestran la excepción tal cual: muestran lo que
/// devuelve esta función. Así el mensaje es el mismo en toda la
/// aplicación y no se filtran detalles internos del servidor.
String mensajeDeError(Object error) {
  if (error is AuthException) return _deAutenticacion(error);
  if (error is PostgrestException) return _deBaseDeDatos(error);
  if (error is StorageException) return _deAlmacenamiento(error);
  if (_pareceFalloDeRed(error)) {
    return 'No hay conexión con el servidor. Revisa tu internet e intenta de nuevo.';
  }
  return 'Ocurrió un error inesperado. Vuelve a intentarlo.';
}

String _deAutenticacion(AuthException e) {
  switch (e.code) {
    case 'invalid_credentials':
      return 'El correo o la contraseña no son correctos.';
    case 'email_not_confirmed':
      return 'La cuenta todavía no está confirmada. Avísale al administrador.';
    case 'user_already_exists':
    case 'email_exists':
      return 'Ya existe una cuenta con ese correo.';
    case 'weak_password':
      return 'La contraseña es muy corta. Debe tener al menos 8 caracteres.';
    case 'over_request_rate_limit':
      return 'Demasiados intentos seguidos. Espera un momento y vuelve a intentar.';
    case 'email_provider_disabled':
      return 'El inicio de sesión con correo está desactivado en el servidor.';
    default:
      return 'No se pudo completar la operación de la cuenta. Intenta de nuevo.';
  }
}

String _deBaseDeDatos(PostgrestException e) {
  switch (e.code) {
    case '23505': // llave única repetida
      return 'Ese registro ya existe.';
    case '23503': // llave foránea: apunta a algo que no está
      return 'No se puede completar: el registro depende de otro que no existe.';
    case '23514': // una restricción check no se cumplió
      return 'Alguno de los datos no cumple con lo que la base de datos permite.';
    case '42501': // sin permiso; casi siempre es la seguridad por filas
      return 'No tienes permiso para hacer esto con tu cuenta.';
    case 'PGRST116': // se esperaba una fila y no se encontró
      return 'No se encontró el registro.';
    default:
      return 'No se pudo consultar la información. Intenta de nuevo.';
  }
}

String _deAlmacenamiento(StorageException e) {
  if (e.statusCode == '404') return 'No se encontró el archivo.';
  if (e.statusCode == '413') return 'El archivo es demasiado grande.';
  return 'No se pudo procesar el archivo. Intenta de nuevo.';
}

/// Los fallos de red no comparten un mismo tipo entre la versión web y
/// la de celular, así que toca reconocerlos por el texto del error.
bool _pareceFalloDeRed(Object error) {
  final texto = error.toString().toLowerCase();
  return texto.contains('socketexception') ||
      texto.contains('clientexception') ||
      texto.contains('failed host lookup') ||
      texto.contains('connection');
}