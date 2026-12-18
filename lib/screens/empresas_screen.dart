import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';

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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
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
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()),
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
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0F766E), foregroundColor: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    decoration: InputDecoration(labelText: 'Buscar empresa...', prefixIcon: const Icon(Icons.search), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                    onChanged: (value) => setState(() => _filtro = value),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: empresasFiltradas.isEmpty
                        ? const Center(child: Text('No hay empresas registradas.'))
                        : ListView.builder(
                            itemCount: empresasFiltradas.length,
                            itemBuilder: (context, index) {
                              final empresa = empresasFiltradas[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: const CircleAvatar(backgroundColor: Color(0xFFE0F2F1), child: Icon(Icons.business, color: Color(0xFF0F766E))),
                                  title: Text(empresa['nombreComercial'] ?? 'Sin nombre', style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text('RFC: ${empresa['rfc'] ?? 'N/A'} • ${empresa['facturacionPorSucursal'] == true ? "Factura por Sucursal" : "Factura Centralizada"}'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _mostrarModalEmpresa(empresa: empresa)),
                                      IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () async {
                                        final confirmar = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Eliminar'), content: Text('¿Eliminar "${empresa['nombreComercial']}"?'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('Eliminar'))]));
                                        if (confirmar == true) { await ApiService.eliminarEmpresa(empresa['cuentaId']); _cargarDatos(); }
                                      }),
                                    ],
                                  ),
                                ),
                              );
                            },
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
    final razonSocialCtrl = TextEditingController(text: empresa?['razonSocial'] ?? '');
    final regimenCtrl = TextEditingController(text: empresa?['regimenFiscal'] ?? '');
    final cpCtrl = TextEditingController(text: empresa?['codigoPostalFiscal'] ?? '');
    final dirFiscalCtrl = TextEditingController(text: empresa?['direccionFiscal'] ?? '');
    final correoCtrl = TextEditingController(text: empresa?['correoFacturacion'] ?? '');
    final registroPatronalCtrl = TextEditingController(text: empresa?['registroPatronal'] ?? '');
    final credencialAltoCtrl = TextEditingController(text: empresa?['credencialAltoCm']?.toString() ?? '');
    final credencialAnchoCtrl = TextEditingController(text: empresa?['credencialAnchoCm']?.toString() ?? '');
    String? logotipoBase64 = empresa?['logotipoBase64'];
    
    String tipoSeleccionado = empresa?['tipoCuenta'] ?? 'Empresa';
    String? vendedorSeleccionado = empresa?['vendedorId'];
    bool facturacionPorSucursal = empresa?['facturacionPorSucursal'] ?? false;
    final esEdicion = empresa != null;

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: Text(esEdicion ? 'Editar Empresa' : 'Nueva Empresa'),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre comercial', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: rfcCtrl, decoration: const InputDecoration(labelText: 'RFC', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: razonSocialCtrl, decoration: const InputDecoration(labelText: 'Razón Social', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: regimenCtrl, decoration: const InputDecoration(labelText: 'Régimen Fiscal', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: cpCtrl, decoration: const InputDecoration(labelText: 'C.P. Fiscal', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: dirFiscalCtrl, decoration: const InputDecoration(labelText: 'Dirección Fiscal', border: OutlineInputBorder())),
                    const SizedBox(height: 12),
                    TextField(controller: correoCtrl, decoration: const InputDecoration(labelText: 'Correo de Facturación', border: OutlineInputBorder())),
                    
                    // 👇 NUEVOS CAMPOS 👇
                    const Divider(height: 30),
                    const Text('Datos de Credencial y Reportes', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    TextField(
                      controller: registroPatronalCtrl,
                      decoration: const InputDecoration(labelText: 'Registro Patronal (IMSS)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: credencialAltoCtrl,
                            decoration: const InputDecoration(labelText: 'Alto Credencial (cm)', border: OutlineInputBorder()),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: credencialAnchoCtrl,
                            decoration: const InputDecoration(labelText: 'Ancho Credencial (cm)', border: OutlineInputBorder()),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Logotipo
                    Row(
                      children: [
                        Expanded(
                          child: Text(logotipoBase64 != null ? 'Logotipo cargado ✅' : 'Sin logotipo'),
                        ),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final picker = ImagePicker();
                            final image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 500);
                            if (image != null) {
                              final bytes = await image.readAsBytes();
                              setStateDialog(() {
                                logotipoBase64 = base64Encode(bytes);
                              });
                            }
                          },
                          icon: const Icon(Icons.upload),
                          label: const Text('Subir Logo'),
                        ),
                      ],
                    ),
                    // 👆 FIN DE NUEVOS CAMPOS 👆
                    
                    const SizedBox(height: 16),
                    const Divider(),
                    SwitchListTile(
                      title: const Text('Facturación por Sucursal'),
                      subtitle: const Text('Si está activo, cada sucursal puede facturar de forma independiente.'),
                      value: facturacionPorSucursal,
                      onChanged: (v) => setStateDialog(() => facturacionPorSucursal = v),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
              ElevatedButton(
                onPressed: () async {
                  if (nombreCtrl.text.trim().isEmpty) return;
                  try {
                    if (esEdicion) {
                      await ApiService.editarEmpresa(
                        id: empresa['cuentaId'],
                        nombreComercial: nombreCtrl.text.trim(),
                        rfc: rfcCtrl.text.trim().isEmpty ? null : rfcCtrl.text.trim(),
                        tipoCuenta: tipoSeleccionado,
                        vendedorId: vendedorSeleccionado,
                        razonSocial: razonSocialCtrl.text.trim(),
                        regimenFiscal: regimenCtrl.text.trim(),
                        codigoPostalFiscal: cpCtrl.text.trim(),
                        direccionFiscal: dirFiscalCtrl.text.trim(),
                        correoFacturacion: correoCtrl.text.trim(),
                        facturacionPorSucursal: facturacionPorSucursal,
                        // 👇 NUEVOS CAMPOS 👇
                        registroPatronal: registroPatronalCtrl.text.trim().isEmpty ? null : registroPatronalCtrl.text.trim(),
                        logotipoBase64: logotipoBase64,
                        credencialAltoCm: double.tryParse(credencialAltoCtrl.text),
                        credencialAnchoCm: double.tryParse(credencialAnchoCtrl.text),
                      );
                    } else {
                      await ApiService.crearEmpresa(
                        nombreComercial: nombreCtrl.text.trim(),
                        rfc: rfcCtrl.text.trim().isEmpty ? null : rfcCtrl.text.trim(),
                        tipoCuenta: tipoSeleccionado,
                        vendedorId: vendedorSeleccionado,
                        razonSocial: razonSocialCtrl.text.trim(),
                        regimenFiscal: regimenCtrl.text.trim(),
                        codigoPostalFiscal: cpCtrl.text.trim(),
                        direccionFiscal: dirFiscalCtrl.text.trim(),
                        correoFacturacion: correoCtrl.text.trim(),
                        facturacionPorSucursal: facturacionPorSucursal,
                        // 👇 NUEVOS CAMPOS 👇
                        registroPatronal: registroPatronalCtrl.text.trim().isEmpty ? null : registroPatronalCtrl.text.trim(),
                        logotipoBase64: logotipoBase64,
                        credencialAltoCm: double.tryParse(credencialAltoCtrl.text),
                        credencialAnchoCm: double.tryParse(credencialAnchoCtrl.text),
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
