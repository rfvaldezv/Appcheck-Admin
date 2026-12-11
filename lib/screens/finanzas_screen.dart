import 'package:flutter/material.dart';
import '../services/api_service.dart';

class FinanzasScreen extends StatefulWidget {
  final String cuentaId;
  const FinanzasScreen({super.key, required this.cuentaId});

  @override
  State<FinanzasScreen> createState() => _FinanzasScreenState();
}

class _FinanzasScreenState extends State<FinanzasScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic>? _suscripcion;
  List<dynamic> _pagos = [];
  List<dynamic> _conceptos = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      final sub = await ApiService.obtenerSuscripcion(widget.cuentaId);
      final pag = await ApiService.listarPagos(widget.cuentaId);
      final con = await ApiService.listarConceptos();
      if (mounted) {
        setState(() {
          _suscripcion = sub;
          _pagos = pag;
          _conceptos = con;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Finanzas'),
        backgroundColor: const Color(0xFF0F766E),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: 'Suscripción'), Tab(text: 'Pagos'), Tab(text: 'Conceptos')],
        ),
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildSuscripcionTab(),
                _buildPagosTab(),
                _buildConceptosTab(),
              ],
            ),
    );
  }

  Widget _buildSuscripcionTab() {
    if (_suscripcion == null) return const Center(child: Text('No hay suscripción activa.'));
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
        ],
      ),
    );
  }

  Widget _buildPagosTab() {
    return Scaffold(
      body: _pagos.isEmpty ? const Center(child: Text('No hay pagos registrados.')) : ListView.builder(
        itemCount: _pagos.length,
        itemBuilder: (context, index) {
          final p = _pagos[index];
          return ListTile(
            leading: const Icon(Icons.payment, color: Colors.green),
            title: Text('\$${p['monto']}'),
            subtitle: Text('${p['fechaPago']} | ${p['metodoPago']} | Ref: ${p['referencia'] ?? '-'}'),
            trailing: Icon(p['conciliado'] == true ? Icons.check_circle : Icons.pending, color: p['conciliado'] == true ? Colors.green : Colors.orange),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: _mostrarModalPago,
      ),
    );
  }

  Widget _buildConceptosTab() {
    return Scaffold(
      body: _conceptos.isEmpty ? const Center(child: Text('No hay conceptos.')) : ListView.builder(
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
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.add),
        onPressed: _mostrarModalConcepto,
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
                  _cargarDatos();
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

  void _mostrarModalConcepto() {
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
                  _cargarDatos();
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
