import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CuentaCorrienteScreen extends StatefulWidget {
  final String cuentaId;
  const CuentaCorrienteScreen({super.key, required this.cuentaId});

  @override
  State<CuentaCorrienteScreen> createState() => _CuentaCorrienteScreenState();
}

class _CuentaCorrienteScreenState extends State<CuentaCorrienteScreen> {
  List<dynamic> _pagos = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarPagos();
  }

  Future<void> _cargarPagos() async {
    setState(() => _cargando = true);
    try {
      final data = await ApiService.listarPagos(widget.cuentaId);
      if (mounted) setState(() { _pagos = data; _cargando = false; });
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cuenta Corriente'),
        backgroundColor: const Color(0xFF0F766E),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(icon: const Icon(Icons.add), onPressed: _mostrarModalPago, tooltip: 'Registrar Pago'),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : _pagos.isEmpty
              ? const Center(child: Text('No hay pagos registrados.'))
              : ListView.builder(
                  itemCount: _pagos.length,
                  itemBuilder: (context, index) {
                    final p = _pagos[index];
                    return ListTile(
                      leading: const Icon(Icons.payment, color: Colors.green),
                      title: Text('\$${p['monto']}'),
                      subtitle: Text('${p['fechaPago']} | ${p['metodoPago']} | Ref: ${p['referencia'] ?? '-'}'),
                      trailing: Icon(
                        p['conciliado'] == true ? Icons.check_circle : Icons.pending,
                        color: p['conciliado'] == true ? Colors.green : Colors.orange,
                      ),
                    );
                  },
                ),
    );
  }

  void _mostrarModalPago() {
    final montoCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    String metodo = 'Transferencia';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Registrar Pago'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: montoCtrl, decoration: const InputDecoration(labelText: 'Monto', border: OutlineInputBorder()), keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: metodo,
                decoration: const InputDecoration(labelText: 'Método', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'Transferencia', child: Text('Transferencia')),
                  DropdownMenuItem(value: 'Efectivo', child: Text('Efectivo')),
                  DropdownMenuItem(value: 'Tarjeta', child: Text('Tarjeta')),
                ],
                onChanged: (v) => setDialogState(() => metodo = v!),
              ),
              const SizedBox(height: 12),
              TextField(controller: refCtrl, decoration: const InputDecoration(labelText: 'Referencia', border: OutlineInputBorder())),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                try {
                  await ApiService.registrarPago(cuentaId: widget.cuentaId, monto: double.parse(montoCtrl.text), metodo: metodo, referencia: refCtrl.text);
                  if (ctx.mounted) Navigator.pop(ctx);
                  _cargarPagos();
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
