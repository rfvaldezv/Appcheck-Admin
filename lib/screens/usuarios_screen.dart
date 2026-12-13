import 'package:flutter/material.dart';
import '../services/api_service.dart';

class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  List<dynamic> _usuarios = [];
  List<dynamic> _sucursales = [];
  List<dynamic> _empresas = [];
  bool _cargando = true;
  String? _rolUsuarioActual;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      final contexto = await ApiService.obtenerContexto();
      _rolUsuarioActual = contexto['rol'];

      final users = await ApiService.listarUsuarios();
      final sucs = await ApiService.listarSucursales();
      final emps = await ApiService.listarEmpresasAdmin();
      
      if (mounted) {
        setState(() {
          _usuarios = users;
          _sucursales = sucs;
          _empresas = emps;
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  void _mostrarModalUsuario({dynamic usuario}) {
    final nombreCtrl = TextEditingController(text: usuario?['nombre'] ?? '');
    final emailCtrl = TextEditingController(text: usuario?['email'] ?? '');
    final passCtrl = TextEditingController();
    String rolSeleccionado = usuario?['rol'] ?? 'SucursalAdmin';
    String? empresaSeleccionada = usuario?['cuentaId'];
    String? sucursalSeleccionada = usuario?['sucursalId'];
    bool verPassword = false;
    final esEdicion = usuario != null;
    
    // 👇 Vendedor y SuperAdmin se comportan igual (ven todas sus empresas) 👇
    final esSuperAdmin = _rolUsuarioActual == 'SuperAdmin';
    final esVendedor = _rolUsuarioActual == 'Vendedor';
    final esAdminGlobal = esSuperAdmin || esVendedor;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final mostrarDropdownSucursal = (rolSeleccionado == 'SucursalAdmin' || rolSeleccionado == 'RH');

          final sucursalesFiltradas = _sucursales.where((s) {
            if (empresaSeleccionada == null) return false;
            return s['cuentaId'] == empresaSeleccionada;
          }).toList();

          return AlertDialog(
            title: Text(esEdicion ? 'Editar Usuario' : 'Nuevo Usuario'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 👇 Dropdown de Empresa (siempre para AdminGlobal) 👇
                    if (esAdminGlobal) ...[
                      DropdownButtonFormField<String>(
                        initialValue: empresaSeleccionada,
                        decoration: const InputDecoration(labelText: 'Empresa', border: OutlineInputBorder()),
                        items: _empresas.map((e) => DropdownMenuItem(
                          value: e['cuentaId'] as String,
                          child: Text(e['nombreComercial'] ?? ''),
                        )).toList(),
                        onChanged: (v) => setDialogState(() {
                          empresaSeleccionada = v;
                          sucursalSeleccionada = null;
                        }),
                      ),
                      const SizedBox(height: 12),
                    ],
                    
                    TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre completo', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Correo electrónico', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(
                      controller: passCtrl,
                      obscureText: !verPassword,
                      decoration: InputDecoration(
                        labelText: esEdicion ? 'Nueva contraseña (opcional)' : 'Contraseña',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(verPassword ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setDialogState(() => verPassword = !verPassword),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: rolSeleccionado,
                      decoration: const InputDecoration(labelText: 'Rol', border: OutlineInputBorder()),
                      items: [
                        // 👇 Solo SuperAdmin puede crear Vendedores y SuperAdmins 👇
                        if (esSuperAdmin)
                          const DropdownMenuItem(value: 'SuperAdmin', child: Text('SuperAdministrador')),
                        if (esSuperAdmin)
                          const DropdownMenuItem(value: 'Vendedor', child: Text('Vendedor')),
                        
                        const DropdownMenuItem(value: 'TenantAdmin', child: Text('Administrador de Empresa')),
                        const DropdownMenuItem(value: 'SucursalAdmin', child: Text('Administrador de Sucursal')),
                        const DropdownMenuItem(value: 'RH', child: Text('Recursos Humanos')),
                      ],
                      onChanged: (v) => setDialogState(() {
                        rolSeleccionado = v!;
                        if (v == 'TenantAdmin' || v == 'SuperAdmin' || v == 'Vendedor') {
                          sucursalSeleccionada = null;
                        }
                      }),
                    ),
                    if (mostrarDropdownSucursal) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: sucursalSeleccionada,
                        decoration: const InputDecoration(labelText: 'Sucursal asignada', border: OutlineInputBorder()),
                        items: sucursalesFiltradas.map((s) => DropdownMenuItem(
                          value: s['sucursalId'] as String,
                          child: Text(s['nombre'] ?? ''),
                        )).toList(),
                        onChanged: (v) => setDialogState(() => sucursalSeleccionada = v),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
              ElevatedButton(
                onPressed: () async {
                  if (nombreCtrl.text.isEmpty || emailCtrl.text.isEmpty) {
                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Llena los campos obligatorios')));
                    return;
                  }
                  if (esAdminGlobal && empresaSeleccionada == null) {
                    ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Selecciona una empresa')));
                    return;
                  }
                  try {
                    if (esEdicion) {
                      await ApiService.editarUsuario(
                        id: usuario['usuarioId'],
                        nombre: nombreCtrl.text,
                        email: emailCtrl.text,
                        password: passCtrl.text.isEmpty ? null : passCtrl.text,
                        rol: rolSeleccionado,
                        sucursalId: mostrarDropdownSucursal ? sucursalSeleccionada : null,
                      );
                    } else {
                      await ApiService.crearUsuario(
                        nombre: nombreCtrl.text,
                        email: emailCtrl.text,
                        password: passCtrl.text,
                        rol: rolSeleccionado,
                        sucursalId: mostrarDropdownSucursal ? sucursalSeleccionada : null,
                        cuentaId: esAdminGlobal ? empresaSeleccionada : null,
                      );
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    _cargarDatos();
                  } catch (e) {
                    if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: Colors.red));
                  }
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _eliminarUsuario(dynamic usuario) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Desactivar Usuario'),
        content: Text('¿Desactivar a "${usuario['nombre']}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('Desactivar')),
        ],
      ),
    );
    if (confirmar == true) {
      try {
        await ApiService.eliminarUsuario(usuario['usuarioId']);
        _cargarDatos();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        title: const Text('Catálogo de Usuarios'),
        backgroundColor: const Color(0xFF0F766E),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: () => _mostrarModalUsuario(), tooltip: 'Nuevo Usuario'),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              itemCount: _usuarios.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (context, index) {
                final u = _usuarios[index];
                return ListTile(
                  leading: CircleAvatar(child: Text(u['nombre'][0].toUpperCase())),
                  title: Text(u['nombre']),
                  subtitle: Text('${u['email']} | Rol: ${u['rol']} ${u['sucursal'] != null ? '- Sucursal: ${u['sucursal']}' : ''}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _mostrarModalUsuario(usuario: u)),
                      IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _eliminarUsuario(u)),
                      Switch(
                        value: u['activo'] ?? true,
                        onChanged: (_) async {
                          await ApiService.cambiarEstadoUsuario(u['usuarioId']);
                          _cargarDatos();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
