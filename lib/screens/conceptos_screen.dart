import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ConceptosScreen extends StatefulWidget {
  const ConceptosScreen({super.key});

  @override
  State<ConceptosScreen> createState() => _ConceptosScreenState();
}

class _ConceptosScreenState extends State<ConceptosScreen> {
  List<dynamic> _conceptos = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarConceptos();
  }

  Future<void> _cargarConceptos() async {
    setState(() => _cargando = true);
    try {
      final data = await ApiService.listarConceptos();
      if (mounted) setState(() { _conceptos = data; _cargando = false; });
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo de Conceptos'),
        backgroundColor: const Color(0xFF0F766E),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _mostrarModalCrear, tooltip: 'Nuevo Concepto'),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _conceptos.isEmpty
              ? const Center(child: Text('No hay conceptos en el catálogo.'))
              : ListView.builder(
                  itemCount: _conceptos.length,
                  itemBuilder: (context, index) {
                    final c = _conceptos[index];
                    return ListTile(
                      leading: const Icon(Icons.list_alt, color: Colors.blue),
                      title: Text(c['nombre']),
                      subtitle: Text('\$${c['precioUnitario']} ${c['esRecurrente'] == true ? '(Mensual)' : ''}'),
                    );
                  },
                ),
    );
  }

  void _mostrarModalCrear() {
    final nombreCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final precioCtrl = TextEditingController();
    bool esRecurrente = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Nuevo Concepto'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Descripción', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: precioCtrl, decoration: const InputDecoration(labelText: 'Precio', border: OutlineInputBorder()), keyboardType: TextInputType.number),
              SwitchListTile(title: const Text('Es recurrente (Mensual)'), value: esRecurrente, onChanged: (v) => setDialogState(() => esRecurrente = v)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ApiService.crearConcepto(nombre: nombreCtrl.text, descripcion: descCtrl.text, precio: double.parse(precioCtrl.text), esRecurrente: esRecurrente);
                  if (ctx.mounted) Navigator.pop(ctx);
                  _cargarConceptos();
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
}
