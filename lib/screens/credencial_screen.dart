import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/api_service.dart';

class CredencialScreen extends StatefulWidget {
  final String empleadoId;
  const CredencialScreen({super.key, required this.empleadoId});

  @override
  State<CredencialScreen> createState() => _CredencialScreenState();
}

class _CredencialScreenState extends State<CredencialScreen> {
  Map<String, dynamic>? _datos;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      final data = await ApiService.obtenerDatosCredencial(widget.empleadoId);
      if (mounted) setState(() { _datos = data; _cargando = false; });
    } catch (e) {
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Credencial de Empleado'),
        backgroundColor: const Color(0xFF0F766E),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _datos == null
              ? const Center(child: Text('No se encontraron datos.'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Center(
                        child: Container(
                          width: 300,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10)],
                          ),
                          child: Column(
                            children: [
                              if (_datos!['logotipoBase64'] != null)
                                Image.memory(
                                  Uri.parse('data:image/png;base64,${_datos!['logotipoBase64']}').data!.contentAsBytes(),
                                  height: 40,
                                )
                              else
                                const Text('AppCheck', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                              const SizedBox(height: 8),
                              Text(_datos!['empresa'] ?? 'Empresa', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                              const Divider(),
                              Text(_datos!['nombreCompleto'] ?? '', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                              const SizedBox(height: 4),
                              Text('Nº ${_datos!['numeroEmpleado'] ?? ''}', style: const TextStyle(fontSize: 14, color: Colors.grey)),
                              if (_datos!['puesto'] != null) ...[
                                const SizedBox(height: 4),
                                Text(_datos!['puesto'], style: const TextStyle(fontSize: 12)),
                              ],
                              if (_datos!['curp'] != null) ...[
                                const SizedBox(height: 4),
                                Text('CURP: ${_datos!['curp']}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                              ],
                              const SizedBox(height: 12),
                              QrImageView(
                                data: _datos!['numeroEmpleado'] ?? '',
                                version: QrVersions.auto,
                                size: 120,
                                backgroundColor: Colors.white,
                              ),
                              const SizedBox(height: 8),
                              Text('Sucursal: ${_datos!['sucursal'] ?? 'Matriz'}', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Descarga de credencial en desarrollo')));
                        },
                        icon: const Icon(Icons.download),
                        label: const Text('Descargar Credencial'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F766E),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
