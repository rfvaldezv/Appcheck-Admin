import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CuentaCorrienteScreen extends StatefulWidget {
  const CuentaCorrienteScreen({super.key});

  @override
  State<CuentaCorrienteScreen> createState() => _CuentaCorrienteScreenState();
}

class _CuentaCorrienteScreenState extends State<CuentaCorrienteScreen> {
  List<dynamic> _pagos = [];
  List<dynamic> _empresas = [];
  List<dynamic> _sucursales = [];
  String? _empresaSeleccionada;
  String? _sucursalSeleccionada;
  String? _rolUsuario;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargando = true);
    try {
      final contexto = await ApiService.obtenerContexto();
      _rolUsuario = contexto['rol'];

      if (_rolUsuario == 'SuperAdmin' || _rolUsuario == 'Vendedor') {
        _empresas = await ApiService.listarEmpresasAdmin();
        _empresaSeleccionada = null;
      } else {
        _empresaSeleccionada = contexto['cuentaId'];
      }

      if (_empresaSeleccionada != null) {
        _sucursales = await ApiService.listarSucursales(cuentaId: _empresaSeleccionada);
        if (_sucursales.isNotEmpty) {
          _sucursalSeleccionada = _sucursales[0]['sucursalId'];
        }
      }

      if (mounted) setState(() => _cargando = false);
      if (_empresaSeleccionada != null) _cargarPagos();
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _cargarPagos() async {
    if (_empresaSeleccionada == null) return;
    try {
      final data = await ApiService.listarPagos(_empresaSeleccionada!);
      if (mounted) setState(() => _pagos = data);
    } catch (e) {
      if (mounted) setState(() => _pagos = []);
    }
  }

  Future<void> _cambiarEmpresa(String? cuentaId) async {
    if (cuentaId == null) return;
    setState(() {
      _empresaSeleccionada = cuentaId;
      _sucursalSeleccionada = null;
      _pagos = [];
      _sucursales = [];
    });
    try {
      _sucursales = await ApiService.listarSucursales(cuentaId: cuentaId);
      if (_sucursales.isNotEmpty) _sucursalSeleccionada = _sucursales[0]['sucursalId'];
    } catch (_) {}
    if (mounted) setState(() {});
    _cargarPagos();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cuenta Corriente'),
        backgroundColor: const Color(0xFF0F766E),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
        actions: [
          // 👇 ICONO DE ESTADO (campana si debe, palomita si está OK) 👇
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Icon(
              _pagos.isEmpty ? Icons.notifications_active : Icons.check_circle,
              color: _pagos.isEmpty ? Colors.orange : Colors.green,
              size: 28,
            ),
          ),
          if (_empresaSeleccionada != null && _sucursalSeleccionada != null)
            IconButton(icon: const Icon(Icons.add), onPressed: () => _mostrarModalPago(), tooltip: 'Registrar Pago'),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_rolUsuario == 'SuperAdmin' || _rolUsuario == 'Vendedor')
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: DropdownButtonFormField<String>(
                      initialValue: _empresaSeleccionada,
                      decoration: const InputDecoration(labelText: 'Seleccionar Empresa', border: OutlineInputBorder()),
                      items: _empresas.map((e) => DropdownMenuItem(value: e['cuentaId'] as String, child: Text(e['nombreComercial'] ?? ''))).toList(),
                      onChanged: (v) => _cambiarEmpresa(v),
                    ),
                  ),
                if (_sucursales.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: DropdownButtonFormField<String>(
                      initialValue: _sucursalSeleccionada,
                      decoration: const InputDecoration(labelText: 'Seleccionar Sucursal', border: OutlineInputBorder()),
                      items: _sucursales.map((s) => DropdownMenuItem(value: s['sucursalId'] as String, child: Text(s['nombre'] ?? ''))).toList(),
                      onChanged: (v) => setState(() => _sucursalSeleccionada = v),
                    ),
                  ),
                const Divider(),
                Expanded(
                  child: _pagos.isEmpty
                      ? const Center(child: Text('No hay pagos registrados.'))
                      : ListView.builder(
                          itemCount: _pagos.length,
                          itemBuilder: (context, index) {
                            final p = _pagos[index];
                            return ListTile(
                              leading: const Icon(Icons.payment, color: Colors.green),
                              title: Text('\$${p['monto']}'),
                              subtitle: Text('${p['fechaPago']} | ${p['metodoPago']} | Ref: ${p['referencia'] ?? '-'}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(p['conciliado'] == true ? Icons.check_circle : Icons.pending, color: p['conciliado'] == true ? Colors.green : Colors.orange),
                                  IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _mostrarModalPago(pago: p)),
                                  IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _eliminarPago(p)),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  void _mostrarModalPago({dynamic pago}) {
    final montoCtrl = TextEditingController(text: pago?['monto']?.toString() ?? '');
    final refCtrl = TextEditingController(text: pago?['referencia'] ?? '');
    String metodo = pago?['metodoPago'] ?? 'Transferencia';
    final esEdicion = pago != null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(esEdicion ? 'Editar Pago' : 'Registrar Pago'),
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
                  if (esEdicion) {
                    await ApiService.editarPago(id: pago['pagoId'], monto: double.parse(montoCtrl.text), metodo: metodo, referencia: refCtrl.text);
                  } else {
                    await ApiService.registrarPago(cuentaId: _empresaSeleccionada!, sucursalId: _sucursalSeleccionada, monto: double.parse(montoCtrl.text), metodo: metodo, referencia: refCtrl.text);
                  }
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

  Future<void> _eliminarPago(dynamic pago) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar Pago'),
        content: Text('¿Eliminar el pago de \$${pago['monto']}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.red), onPressed: () => Navigator.pop(ctx, true), child: const Text('Eliminar')),
        ],
      ),
    );
    if (confirmar == true) {
      try {
        await ApiService.eliminarPago(pago['pagoId']);
        _cargarPagos();
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: Colors.red));
      }
    }
  }
}
