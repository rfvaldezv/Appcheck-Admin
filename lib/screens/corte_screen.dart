import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CorteScreen extends StatefulWidget {
  const CorteScreen({super.key});

  @override
  State<CorteScreen> createState() => _CorteScreenState();
}

class _CorteScreenState extends State<CorteScreen> {
  List<dynamic> _cargos = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarCargos();
  }

  Future<void> _cargarCargos() async {
    setState(() => _cargando = true);
    try {
      final data = await ApiService.listarCargos();
      if (mounted) setState(() { _cargos = data; _cargando = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _cargando = false; });
    }
  }

  Future<void> _generarCorte() async {
    final periodoCtrl = TextEditingController(text: DateTime.now().toIso8601String().substring(0, 7));
    final periodo = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Generar Corte Mensual'),
        content: TextField(
          controller: periodoCtrl,
          decoration: const InputDecoration(labelText: 'Período (YYYY-MM)', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, periodoCtrl.text),
            child: const Text('Generar'),
          ),
        ],
      ),
    );

    if (periodo == null || periodo.isEmpty) return;

    setState(() => _cargando = true);
    try {
      final response = await ApiService.generarCorte(periodo);
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${response['mensaje']} Total: \$${response['totalFacturado']}'), backgroundColor: Colors.green),
        );
        _cargarCargos();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Corte y Facturación'),
        backgroundColor: const Color(0xFF0F766E),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(icon: const Icon(Icons.play_arrow), onPressed: _generarCorte, tooltip: 'Generar Corte del Mes'),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('Error: $_error', style: const TextStyle(color: Colors.red)))
              : _cargos.isEmpty
                  ? const Center(child: Text('No hay cargos generados. Ejecuta un corte.'))
                  : ListView.builder(
                      itemCount: _cargos.length,
                      itemBuilder: (context, index) {
                        final c = _cargos[index];
                        return ListTile(
                          leading: const Icon(Icons.receipt, color: Colors.blue),
                          title: Text(c['concepto']),
                          subtitle: Text('${c['cuenta']} | Período: ${c['periodo']}'),
                          trailing: Text('\$${c['monto']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        );
                      },
                    ),
    );
  }
}
