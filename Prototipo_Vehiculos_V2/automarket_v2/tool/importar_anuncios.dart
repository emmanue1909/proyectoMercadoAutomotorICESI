// Importación de anuncios al proyecto de Supabase.
//
// Uso, parado en Prototipo_Vehiculos_V2/automarket_v2:
//   dart run tool/importar_anuncios.dart <archivo.json> <correo> <contrasena>
//
// Sube los anuncios con upsert sobre (portal_origen, id_portal): si el
// anuncio ya estaba, actualiza sus datos en lugar de crear otro
// (RF-26, AD-07). Lo que el archivo no traiga queda nulo, nunca en 0 ni
// en un valor supuesto (AD-05).

import 'dart:convert';
import 'dart:io';

import 'package:supabase/supabase.dart';

Future<void> main(List<String> args) async {
  if (args.length < 3) {
    stderr.writeln(
      'Uso: dart run tool/importar_anuncios.dart <archivo.json> <correo> <contrasena>',
    );
    exit(64);
  }

  final rutaArchivo = args[0];
  final correo = args[1];
  final contrasena = args[2];

  final config = _leerEnv('.env');
  final url = config['SUPABASE_URL'];
  final llave = config['SUPABASE_PUBLISHABLE_KEY'];
  if (url == null || llave == null) {
    stderr.writeln('Falta SUPABASE_URL o SUPABASE_PUBLISHABLE_KEY en el .env');
    exit(78);
  }

  final archivo = File(rutaArchivo);
  if (!archivo.existsSync()) {
    stderr.writeln('No se encontró el archivo $rutaArchivo');
    exit(66);
  }

  final contenido = jsonDecode(await archivo.readAsString());
  if (contenido is! List) {
    stderr.writeln('El archivo debe contener una lista de anuncios.');
    exit(65);
  }

  final filas = <Map<String, dynamic>>[];
  var descartados = 0;

  for (final item in contenido) {
    if (item is! Map) {
      descartados++;
      continue;
    }
    final fila = _aFila(Map<String, dynamic>.from(item));
    if (fila == null) {
      descartados++;
      continue;
    }
    filas.add(fila);
  }

  if (filas.isEmpty) {
    stderr.writeln('No hay anuncios válidos para importar.');
    exit(65);
  }

  final cliente = SupabaseClient(url, llave);

  try {
    stdout.writeln('Iniciando sesión como $correo...');
    await cliente.auth.signInWithPassword(email: correo, password: contrasena);

    stdout.writeln('Importando ${filas.length} anuncios...');

    // onConflict apunta a la restricción única del esquema. Es lo que
    // hace que un anuncio ya obtenido se actualice en vez de repetirse.
    await cliente
        .from('anuncios')
        .upsert(filas, onConflict: 'portal_origen,id_portal');

    stdout.writeln('Listo. Importados o actualizados: ${filas.length}.');
    if (descartados > 0) {
      stdout.writeln('Descartados por no traer procedencia: $descartados.');
    }
  } finally {
    await cliente.auth.signOut();
    await cliente.dispose();
  }
}

/// Convierte un anuncio del archivo en una fila de la tabla.
/// Devuelve null si le falta la procedencia, que es lo único que la
/// base exige: sin ella no se puede saber de dónde vino ni evitar que
/// se duplique.
Map<String, dynamic>? _aFila(Map<String, dynamic> a) {
  final portal = _texto(a['portal_origen']);
  final idPortal = _texto(a['id_portal']);
  if (portal == null || idPortal == null) return null;

  return {
    'portal_origen': portal,
    'id_portal': idPortal,
    'fecha_obtencion': DateTime.now().toUtc().toIso8601String(),
    'url_original': _texto(a['url_original']),
    'tipo_vehiculo': _texto(a['tipo_vehiculo']),
    'marca': _texto(a['marca']),
    'linea': _texto(a['linea']),
    'ano': _entero(a['ano']),
    'precio': _decimal(a['precio']),
    'kilometraje': _entero(a['kilometraje']),
    'ciudad': _texto(a['ciudad']),
    'publicador_tipo': _texto(a['publicador_tipo']),
    'publicador_nombre': _texto(a['publicador_nombre']),
    'transmision': _texto(a['transmision']),
    'combustible': _texto(a['combustible']),
    'color': _texto(a['color']),
    'descripcion': _texto(a['descripcion']),
  };
}

String? _texto(dynamic valor) {
  if (valor == null) return null;
  final texto = valor.toString().trim();
  return texto.isEmpty ? null : texto;
}

int? _entero(dynamic valor) {
  if (valor == null) return null;
  if (valor is num) return valor.toInt();
  return int.tryParse(valor.toString().replaceAll(RegExp(r'[^\d-]'), ''));
}

num? _decimal(dynamic valor) {
  if (valor == null) return null;
  if (valor is num) return valor;
  return num.tryParse(valor.toString().replaceAll(RegExp(r'[^\d.]'), ''));
}

/// Lee un .env sencillo: líneas CLAVE=valor, saltando comentarios y
/// líneas en blanco. No se usa flutter_dotenv porque ese paquete
/// depende de Flutter y esto es Dart puro.
Map<String, String> _leerEnv(String ruta) {
  final archivo = File(ruta);
  if (!archivo.existsSync()) return {};

  final mapa = <String, String>{};
  for (final linea in archivo.readAsLinesSync()) {
    final limpia = linea.trim();
    if (limpia.isEmpty || limpia.startsWith('#')) continue;
    final igual = limpia.indexOf('=');
    if (igual <= 0) continue;
    mapa[limpia.substring(0, igual).trim()] = limpia.substring(igual + 1).trim();
  }
  return mapa;
}