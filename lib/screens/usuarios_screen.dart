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
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      final users = await ApiService.listarUsuarios();
      final sucs = await ApiService.listarSucursales();
      if (mounted) {
        setState(() {
          _usuarios = users;
          _sucursales = sucs;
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

  void _mostrarModalCrear() {
    final nombreCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String rolSeleccionado = 'SucursalAdmin';
    String? sucursalSeleccionada;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Nuevo Usuario'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre completo', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Correo electrónico', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Contraseña', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: rolSeleccionado,
                    decoration: const InputDecoration(labelText: 'Rol', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'TenantAdmin', child: Text('Administrador de Empresa')),
                      DropdownMenuItem(value: 'SucursalAdmin', child: Text('Administrador de Sucursal')),
                      DropdownMenuItem(value: 'RH', child: Text('Recursos Humanos')),
                    ],
                    onChanged: (v) => setDialogState(() => rolSeleccionado = v!),
                  ),
                  if (rolSeleccionado == 'SucursalAdmin') ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: sucursalSeleccionada,
                      decoration: const InputDecoration(labelText: 'Sucursal asignada', border: OutlineInputBorder()),
                      items: _sucursales.map((s) => DropdownMenuItem(value: s['sucursalId'] as String, child: Text(s['nombre'] ?? ''))).toList(),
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
                if (nombreCtrl.text.isEmpty || emailCtrl.text.isEmpty || passCtrl.text.isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Llena todos los campos')));
                  return;
                }
                if (rolSeleccionado == 'SucursalAdmin' && sucursalSeleccionada == null) {
                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Selecciona una sucursal')));
                  return;
                }
                try {
                  await ApiService.crearUsuario(
                    nombre: nombreCtrl.text,
                    email: emailCtrl.text,
                    password: passCtrl.text,
                    rol: rolSeleccionado,
                    sucursalId: sucursalSeleccionada,
                  );
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    _cargarDatos();
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Usuario creado'), backgroundColor: Colors.green));
                  }
                } catch (e) {
                  if (ctx.mounted) ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: Colors.red));
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        title: const Text('Catálogo de Usuarios'),
        backgroundColor: const Color(0xFF0F766E),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _mostrarModalCrear, tooltip: 'Nuevo Usuario'),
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
                  trailing: Switch(
                    value: u['activo'] ?? true,
                    onChanged: (_) async {
                      await ApiService.cambiarEstadoUsuario(u['usuarioId']);
                      _cargarDatos();
                    },
                  ),
                );
              },
            ),
    );
  }
}
