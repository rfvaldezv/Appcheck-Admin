import 'package:flutter/material.dart';
import '../services/api_service.dart';

class EmpresasScreen extends StatefulWidget {
  const EmpresasScreen({super.key});

  @override
  State<EmpresasScreen> createState() => _EmpresasScreenState();
}

class _EmpresasScreenState extends State<EmpresasScreen> {
  List<dynamic> _empresas = [];
  List<dynamic> _vendedores = [];
  bool _loading = true;
  String _filtro = '';

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _loading = true);
    try {
      final empresas = await ApiService.listarEmpresasAdmin();
      final vendedores = await ApiService.listarVendedores();
      setState(() {
        _empresas = empresas;
        _vendedores = vendedores;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final empresasFiltradas = _empresas.where((e) {
      final nombre = (e['nombreComercial'] ?? '').toString().toLowerCase();
      return nombre.contains(_filtro.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Empresas'),
        backgroundColor: const Color(0xFF0F766E),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total: ${empresasFiltradas.length} empresas', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ElevatedButton.icon(
                        onPressed: () => _mostrarModalEmpresa(),
                        icon: const Icon(Icons.add_business),
                        label: const Text('Nueva Empresa'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    decoration: InputDecoration(
                      labelText: 'Buscar empresa por nombre...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    onChanged: (value) => setState(() => _filtro = value),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: empresasFiltradas.isEmpty
                        ? const Center(child: Text('No hay empresas registradas.'))
                        : Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)],
                            ),
                            child: ListView.separated(
                              itemCount: empresasFiltradas.length,
                              separatorBuilder: (_, _) => const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final empresa = empresasFiltradas[index];
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: const Color(0xFF0F766E).withValues(alpha: 0.1),
                                    child: const Icon(Icons.business, color: Color(0xFF0F766E)),
                                  ),
                                  title: Text(empresa['nombreComercial'] ?? 'Sin nombre', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text(
                                    'RFC: ${empresa['rfc'] ?? 'N/A'} • Tipo: ${empresa['tipoCuenta'] ?? 'N/A'} • Sucursales: ${empresa['totalSucursales'] ?? 0}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
trailing: Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green),
      ),
      child: Text(empresa['estado'] ?? 'Activa', style: const TextStyle(color: Colors.green, fontSize: 12, fontWeight: FontWeight.bold)),
    ),
    const SizedBox(width: 8),
    IconButton(
      icon: const Icon(Icons.edit, color: Colors.blue),
      onPressed: () => _mostrarModalEmpresa(empresa: empresa),
    ),
    IconButton(
      icon: const Icon(Icons.delete, color: Colors.red),
      onPressed: () async {
        final confirmar = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Eliminar empresa'),
            content: Text('¿Eliminar "${empresa['nombreComercial']}"? Esta acción no se puede deshacer.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Eliminar', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
        if (confirmar == true) {
          try {
            await ApiService.eliminarEmpresa(empresa['cuentaId']);
            _cargarDatos();
          } catch (e) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
              );
            }
          }
        }
      },
    ),
  ],
),
                                );
                              },
                            ),
                          ),
                  ),
                ],
              ),
            ),
    );
  }

  void _mostrarModalEmpresa({dynamic empresa}) async {
    final nombreCtrl = TextEditingController(text: empresa?['nombreComercial'] ?? '');
    final rfcCtrl = TextEditingController(text: empresa?['rfc'] ?? '');
    String tipoSeleccionado = empresa?['tipoCuenta'] ?? 'Empresa';
    String? vendedorSeleccionado = empresa?['vendedorId'];
    final esEdicion = empresa != null;

    // Cargar vendedores
    List<dynamic> vendedores = [];
    try {
      vendedores = await ApiService.listarVendedores();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error cargando vendedores: $e'), backgroundColor: Colors.red));
    }

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: Text(esEdicion ? 'Editar Empresa' : 'Nueva Empresa'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre comercial', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  TextField(controller: rfcCtrl, decoration: const InputDecoration(labelText: 'RFC', border: OutlineInputBorder())),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: tipoSeleccionado,
                    decoration: const InputDecoration(labelText: 'Tipo de cuenta', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'Empresa', child: Text('Empresa')),
                      DropdownMenuItem(value: 'Independiente', child: Text('Independiente')),
                    ],
                    onChanged: (value) { if (value != null) setStateDialog(() => tipoSeleccionado = value); },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: vendedorSeleccionado,
                    decoration: const InputDecoration(labelText: 'Vendedor (opcional)', border: OutlineInputBorder()),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Sin vendedor')),
                      ...vendedores.map((v) => DropdownMenuItem(
                        value: v['usuarioId'] as String,
                        child: Text(v['nombre'] ?? 'Sin nombre'),
                      )),
                    ],
                    onChanged: (value) => setStateDialog(() => vendedorSeleccionado = value),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
              ElevatedButton(
                onPressed: () async {
                  if (nombreCtrl.text.trim().isEmpty) return;
                  try {
                    if (esEdicion) {
                      // 👇 Asegurarse de que el ID se envía correctamente
                      await ApiService.editarEmpresa(
                        id: empresa['cuentaId'], // 👈 Usar el ID de la empresa
                        nombreComercial: nombreCtrl.text.trim(),
                        rfc: rfcCtrl.text.trim().isEmpty ? null : rfcCtrl.text.trim(),
                        tipoCuenta: tipoSeleccionado,
                        vendedorId: vendedorSeleccionado,
                      );
                    } else {
                      await ApiService.crearEmpresa(
                        nombreComercial: nombreCtrl.text.trim(),
                        rfc: rfcCtrl.text.trim().isEmpty ? null : rfcCtrl.text.trim(),
                        tipoCuenta: tipoSeleccionado,
                        vendedorId: vendedorSeleccionado,
                      );
                    }
                    if (context.mounted) Navigator.pop(context);
                    _cargarDatos();
                  } catch (e) {
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F766E)),
                child: Text(esEdicion ? 'Guardar' : 'Crear', style: const TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }
}