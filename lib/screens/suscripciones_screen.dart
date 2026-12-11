import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SuscripcionesScreen extends StatefulWidget {
  final String cuentaId;
  const SuscripcionesScreen({super.key, required this.cuentaId});

  @override
  State<SuscripcionesScreen> createState() => _SuscripcionesScreenState();
}

class _SuscripcionesScreenState extends State<SuscripcionesScreen> {
  Map<String, dynamic>? _suscripcion;
  List<dynamic> _conceptosDisponibles = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      final sub = await ApiService.obtenerSuscripcion(widget.cuentaId);
      final con = await ApiService.listarConceptos();
      if (mounted) {
        setState(() {
          _suscripcion = sub;
          _conceptosDisponibles = con;
          _cargando = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Suscripción'),
        backgroundColor: const Color(0xFF0F766E),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _suscripcion == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('No hay suscripción activa para esta empresa.'),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _mostrarModalArmarSuscripcion,
                        child: const Text('Armar Suscripción'),
                      ),
                    ],
                  ),
                )
              : _buildSuscripcionDetalle(),
    );
  }

  Widget _buildSuscripcionDetalle() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(child: ListTile(title: const Text('Plan'), subtitle: Text(_suscripcion!['plan'] ?? 'Sin plan'))),
          Card(child: ListTile(title: const Text('Límite de Empleados'), subtitle: Text('${_suscripcion!['limiteEmpleados']}'))),
          Card(child: ListTile(title: const Text('Total Mensual'), subtitle: Text('\$${_suscripcion!['totalMensual']}'))),
          const SizedBox(height: 16),
          const Text('Conceptos Contratados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...(_suscripcion!['detalles'] as List).map((d) => ListTile(
            leading: const Icon(Icons.check_circle, color: Colors.green),
            title: Text(d['concepto'] ?? 'Concepto'),
            subtitle: Text('Cantidad: ${d['cantidad']} | Precio: \$${d['precioUnitario']}'),
            trailing: Text('\$${d['subtotal']}', style: const TextStyle(fontWeight: FontWeight.bold)),
          )),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _mostrarModalArmarSuscripcion,
            icon: const Icon(Icons.edit),
            label: const Text('Modificar Suscripción'),
          ),
        ],
      ),
    );
  }

  void _mostrarModalArmarSuscripcion() {
    // Aquí iría el modal para seleccionar conceptos del catálogo y armar la suscripción.
    // Por ahora, mostramos un mensaje.
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Módulo de armado de suscripción en desarrollo')));
  }
}
