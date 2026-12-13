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
          IconButton(icon: const Icon(Icons.add), onPressed: () => _mostrarModalConcepto(), tooltip: 'Nuevo Concepto'),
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
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(icon: const Icon(Icons.edit, color: Colors.orange), onPressed: () => _mostrarModalConcepto(concepto: c)),
                          IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _eliminarConcepto(c)),
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  void _mostrarModalConcepto({dynamic concepto}) {
    final nombreCtrl = TextEditingController(text: concepto?['nombre']);
    final descCtrl = TextEditingController(text: concepto?['descripcion']);
    final precioCtrl = TextEditingController(text: concepto?['precioUnitario']?.toString());
    bool esRecurrente = concepto?['esRecurrente'] ?? true;
    final esEdicion = concepto != null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(esEdicion ? 'Editar Concepto' : 'Nuevo Concepto'),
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
                  if (esEdicion) {
                    await ApiService.editarConcepto(
                      id: concepto['conceptoId'],
                      nombre: nombreCtrl.text,
                      descripcion: descCtrl.text,
                      precio: double.parse(precioCtrl.text),
                      esRecurrente: esRecurrente,
                    );
                  } else {
                    await ApiService.crearConcepto(
                      nombre: nombreCtrl.text,
                      descripcion: descCtrl.text,
                      precio: double.parse(precioCtrl.text),
                      esRecurrente: esRecurrente,
                    );
                  }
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

  Future<void> _eliminarConcepto(dynamic concepto) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Concepto'),
        content: Text('¿Eliminar "${concepto['nombre']}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmar == true) {
      try {
        await ApiService.eliminarConcepto(concepto['conceptoId']);
        _cargarConceptos();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: Colors.red));
      }
    }
  }
}
