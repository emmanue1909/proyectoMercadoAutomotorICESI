import 'package:flutter/material.dart';

import '../core/core.dart';
import '../models/trabajador.dart';
import '../pages/gallery_page.dart';
import '../pages/worker_list_page.dart';
import '../services/auth_service.dart';
import '../services/trabajadores_service.dart';
import '../widgets/widgets.dart';

/// Módulo del administrador (F-02).
///
/// `AppGate` y `GuardiaRol` de P2 son los que deciden si esta pantalla se
/// construye: aquí no se comprueba la sesión ni el rol.
class AdminScreen extends StatefulWidget {
  const AdminScreen({Key? key}) : super(key: key);

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final TrabajadoresService _service = TrabajadoresService();
  final AuthService _auth = AuthService();

  List<Trabajador> _trabajadores = [];
  bool _cargando = true;
  String? _error;
  String _busqueda = '';
  int _pestana = 0;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  /// Los fallos propios del módulo ya traen su texto; los de Supabase los
  /// traduce el traductor de P1.
  String _mensaje(Object error) =>
      error is ErrorEmpleado ? error.mensaje : mensajeDeError(error);

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final lista = await _service.listar();
      if (!mounted) return;
      setState(() {
        _trabajadores = lista;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _mensaje(e);
        _cargando = false;
      });
    }
  }

  void _avisar(String texto, {bool esError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: esError ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
  }

  /// Cierra la sesión de verdad.
  ///
  /// Antes esto hacía `pushReplacement` hacia el login: navegaba, pero la
  /// sesión de Supabase seguía guardada y al recargar la app se volvía a
  /// entrar sin credenciales. No se navega a mano: `AppGate` muestra el login
  /// cuando el estado de la sesión cambia.
  Future<void> _cerrarSesion() async {
    try {
      await _auth.cerrarSesion();
    } on ErrorAutenticacion {
      // El cierre falló y la sesión sigue abierta: no se da por cerrada.
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo cerrar la sesión')),
      );
    }
  }

  Future<void> _confirmarCambioEstado(Trabajador t) async {
    if (t.id == _auth.usuarioActual?.id) {
      _avisar('No puedes desactivar tu propia cuenta.', esError: true);
      return;
    }

    final desactivar = t.activo;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(desactivar ? 'Desactivar cuenta' : 'Activar cuenta'),
        content: Text(
          desactivar
              ? '${t.nombre} ya no podrá iniciar sesión. La cuenta no se '
                  'borra: puedes volver a activarla cuando quieras.'
              : '${t.nombre} podrá volver a iniciar sesión.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: desactivar ? Colors.red : Colors.green,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(desactivar ? 'Desactivar' : 'Activar'),
          ),
        ],
      ),
    );

    if (confirmado != true || !mounted) return;

    try {
      await _service.cambiarEstado(id: t.id, activo: !t.activo);
      await _cargar();
      if (!mounted) return;
      _avisar(
        desactivar
            ? 'La cuenta de ${t.nombre} quedó desactivada.'
            : 'La cuenta de ${t.nombre} quedó activa.',
      );
    } catch (e) {
      if (!mounted) return;
      _avisar(_mensaje(e), esError: true);
    }
  }

  /// Mismo formulario para crear y para editar: cambian la contraseña, el
  /// correo y los textos, no la estructura.
  Future<void> _abrirFormulario({Trabajador? existente}) async {
    final editando = existente != null;

    final formKey = GlobalKey<FormState>();
    final nombreCtrl = TextEditingController(text: existente?.nombre ?? '');
    final correoCtrl = TextEditingController(text: existente?.correo ?? '');
    final contrasenaCtrl = TextEditingController();
    final telefonoCtrl = TextEditingController(text: existente?.telefono ?? '');
    final sucursalCtrl = TextEditingController(text: existente?.sucursal ?? '');

    String rol = existente?.rol ?? Trabajador.rolEmpleado;
    bool guardando = false;
    String? errorFormulario;
    bool guardado = false;
    bool faltaConfirmar = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            Future<void> guardar() async {
              if (!formKey.currentState!.validate()) return;
              setModalState(() {
                guardando = true;
                errorFormulario = null;
              });
              try {
                if (existente != null) {
                  await _service.editar(
                    id: existente.id,
                    nombre: nombreCtrl.text,
                    rol: rol,
                    telefono: telefonoCtrl.text,
                    sucursal: sucursalCtrl.text,
                  );
                } else {
                  final resultado = await _service.crear(
                    nombre: nombreCtrl.text,
                    correo: correoCtrl.text,
                    contrasena: contrasenaCtrl.text,
                    rol: rol,
                    telefono: telefonoCtrl.text,
                    sucursal: sucursalCtrl.text,
                  );
                  faltaConfirmar = resultado.necesitaConfirmarCorreo;
                }
                guardado = true;
                if (!dialogCtx.mounted) return;
                Navigator.of(dialogCtx).pop();
              } catch (e) {
                // El error se muestra dentro del modal para no perder lo que
                // el administrador ya escribió (CA-9).
                setModalState(() {
                  guardando = false;
                  errorFormulario = _mensaje(e);
                });
              }
            }

            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 550, maxHeight: 700),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 18,
                      ),
                      color: const Color(0xFF0F2041),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.white24,
                            child: Icon(
                              editando ? Icons.edit : Icons.person_add_alt_1,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  editando
                                      ? 'Editar empleado'
                                      : 'Crear empleado',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  editando
                                      ? 'Actualiza los datos de la cuenta'
                                      : 'El empleado entrará con el correo y '
                                          'la contraseña que escribas aquí',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white70),
                            onPressed: guardando
                                ? null
                                : () => Navigator.of(dialogCtx).pop(),
                          ),
                        ],
                      ),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24.0),
                        child: Form(
                          key: formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (errorFormulario != null) ...[
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    border: Border.all(color: Colors.red.shade200),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    errorFormulario!,
                                    style: TextStyle(
                                      color: Colors.red.shade800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              AppTextField(
                                controller: nombreCtrl,
                                label: 'Nombre completo *',
                                hintText: 'Ej: Carlos Andrés Mendoza',
                                prefixIcon: Icons.person_outline,
                                validator: (val) {
                                  if (val == null || val.trim().isEmpty) {
                                    return 'Ingrese el nombre completo';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              if (existente != null)
                                _correoFijo(existente.correo)
                              else
                                AppTextField(
                                  controller: correoCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  label: 'Correo electrónico *',
                                  hintText: 'Ej: carlos.mendoza@automarket.com',
                                  prefixIcon: Icons.email_outlined,
                                  validator: (val) {
                                    final texto = val?.trim() ?? '';
                                    if (texto.isEmpty) {
                                      return 'Ingrese el correo electrónico';
                                    }
                                    if (!texto.contains('@') ||
                                        !texto.contains('.')) {
                                      return 'Ingrese un correo electrónico válido';
                                    }
                                    return null;
                                  },
                                ),
                              if (existente == null) ...[
                                const SizedBox(height: 16),
                                AppTextField(
                                  controller: contrasenaCtrl,
                                  label: 'Contraseña inicial *',
                                  hintText: 'Mínimo 8 caracteres',
                                  prefixIcon: Icons.lock_outline,
                                  obscureText: true,
                                  validator: (val) {
                                    if (val == null || val.isEmpty) {
                                      return 'Ingrese una contraseña inicial';
                                    }
                                    if (val.length < 8) {
                                      return 'La contraseña debe tener al menos 8 caracteres';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: AppTextField(
                                      controller: telefonoCtrl,
                                      keyboardType: TextInputType.phone,
                                      label: 'Teléfono',
                                      hintText: 'Ej: 318 555 4321',
                                      prefixIcon: Icons.phone_outlined,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: AppTextField(
                                      controller: sucursalCtrl,
                                      label: 'Sede',
                                      hintText: 'Ej: Sede Principal (Cali)',
                                      prefixIcon:
                                          Icons.store_mall_directory_outlined,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              AppDropdownField<String>(
                                label: 'Rol *',
                                value: rol,
                                items: Trabajador.rolesValidos,
                                itemLabel: (r) => r == Trabajador.rolAdministrador
                                    ? 'Administrador'
                                    : 'Empleado',
                                prefixIcon: Icons.verified_user_outlined,
                                onChanged: (nuevo) {
                                  if (nuevo != null) {
                                    setModalState(() => rol = nuevo);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        border: Border(top: BorderSide(color: Colors.grey.shade300)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          AppButton(
                            label: 'Cancelar',
                            variant: AppButtonVariant.ghost,
                            onPressed: guardando
                                ? null
                                : () => Navigator.of(dialogCtx).pop(),
                          ),
                          const SizedBox(width: 12),
                          AppButton(
                            label: editando ? 'Guardar cambios' : 'Crear cuenta',
                            icon: Icons.check,
                            variant: AppButtonVariant.primary,
                            isLoading: guardando,
                            onPressed: guardando ? null : guardar,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nombreCtrl.dispose();
    correoCtrl.dispose();
    contrasenaCtrl.dispose();
    telefonoCtrl.dispose();
    sucursalCtrl.dispose();

    if (!guardado || !mounted) return;

    await _cargar();
    if (!mounted) return;

    if (editando) {
      _avisar('Los datos de la cuenta se actualizaron.');
    } else if (faltaConfirmar) {
      _avisar(
        'La cuenta se creó, pero el proyecto exige confirmar el correo: el '
        'empleado no podrá entrar hasta que lo confirme.',
        esError: true,
      );
    } else {
      _avisar('La cuenta se creó y ya puede iniciar sesión.');
    }
  }

  Widget _correoFijo(String correo) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.email_outlined, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text(
                correo,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'El correo no se puede cambiar desde la aplicación.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  List<Trabajador> _filtrados() {
    final q = _busqueda.trim().toLowerCase();
    if (q.isEmpty) return _trabajadores;
    return _trabajadores.where((t) {
      return t.nombre.toLowerCase().contains(q) ||
          t.correo.toLowerCase().contains(q) ||
          t.rolVisible.toLowerCase().contains(q) ||
          (t.sucursal ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Widget _moduloEmpleados() {
    if (_cargando) {
      return const AppLoading(mensaje: 'Cargando empleados...');
    }
    if (_error != null) {
      return AppErrorView(mensaje: _error!, onRetry: _cargar);
    }
    return WorkerListPage(
      trabajadores: _filtrados(),
      totalSinFiltrar: _trabajadores.length,
      searchQuery: _busqueda,
      idCuentaPropia: _auth.usuarioActual?.id,
      onSearchChanged: (val) => setState(() => _busqueda = val),
      onEditarWorker: (t) => _abrirFormulario(existente: t),
      onCambiarEstadoWorker: _confirmarCambioEstado,
      onCrearWorker: _abrirFormulario,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          AppSidebar(
            title: 'AutoMarket Admin',
            selectedIndex: _pestana,
            onItemSelected: (index) => setState(() => _pestana = index),
            onLogout: _cerrarSesion,
            items: const [
              SidebarItemData(
                icon: Icons.people,
                label: 'Gestión Empleados',
              ),
              SidebarItemData(
                icon: Icons.widgets_outlined,
                label: 'Galería de Widgets',
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: _pestana == 0 ? _moduloEmpleados() : const GalleryPage(),
            ),
          ),
        ],
      ),
    );
  }
}