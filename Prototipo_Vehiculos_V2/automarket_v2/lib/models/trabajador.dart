/// Una cuenta de la tabla `usuarios`.
///
/// Los campos son exactamente los de la tabla (`docs/modelo.md`): el `id` es el
/// mismo `uuid` de Auth (AD-03) y `rol` solo puede ser 'empleado' o
/// 'administrador', en minúscula, porque la base lo exige con una restricción.
///
/// El prototipo tenía `cedula` y `fechaIngreso`: la tabla no tiene esas
/// columnas y el contrato del equipo no se cambia sin avisar, así que salen.
class Trabajador {
  final String id;
  final String nombre;
  final String correo;
  final String rol;
  final String? telefono;
  final String? sucursal;
  final bool activo;

  const Trabajador({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
    this.telefono,
    this.sucursal,
    this.activo = true,
  });

  static const String rolEmpleado = 'empleado';
  static const String rolAdministrador = 'administrador';

  /// Los dos únicos valores que la restricción de la base acepta.
  static const List<String> rolesValidos = [rolEmpleado, rolAdministrador];

  /// Lo que no tiene valor se muestra así, nunca como un dato supuesto (AD-05).
  static const String sinDato = 'No disponible';

  bool get esAdministrador => rol == rolAdministrador;

  /// En la base el rol va en minúscula; en pantalla se muestra capitalizado.
  String get rolVisible => esAdministrador ? 'Administrador' : 'Empleado';

  String get estadoVisible => activo ? 'Activa' : 'Desactivada';

  String get telefonoVisible =>
      (telefono == null || telefono!.trim().isEmpty) ? sinDato : telefono!;

  String get sucursalVisible =>
      (sucursal == null || sucursal!.trim().isEmpty) ? sinDato : sucursal!;

  /// Construye el trabajador a partir de una fila de `usuarios`.
  factory Trabajador.desdeFila(Map<String, dynamic> fila) {
    return Trabajador(
      id: fila['id']?.toString() ?? '',
      nombre: fila['nombre']?.toString() ?? '',
      correo: fila['correo']?.toString() ?? '',
      rol: fila['rol']?.toString() ?? rolEmpleado,
      telefono: fila['telefono']?.toString(),
      sucursal: fila['sucursal']?.toString(),
      activo: fila['activo'] is bool ? fila['activo'] as bool : true,
    );
  }
}