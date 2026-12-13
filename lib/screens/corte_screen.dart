import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CorteScreen extends StatefulWidget {
  const CorteScreen({super.key});

  @override
  State<CorteScreen> createState() => _CorteScreenState();
}

class _CorteScreenState extends State<CorteScreen> {
  List<dynamic> _cargos = [];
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
      _cargarCargos();
    } catch (e) {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _cargarCargos() async {
    try {
      final data = await ApiService.listarCargos();
      if (mounted) setState(() => _cargos = data);
    } catch (e) {
      if (mounted) setState(() => _cargos = []);
    }
  }

  Future<void> _cambiarEmpresa(String? cuentaId) async {
    if (cuentaId == null) return;
    setState(() {
      _empresaSeleccionada = cuentaId;
      _sucursalSeleccionada = null;
      _cargos = [];
      _sucursales = [];
    });
    try {
      _sucursales = await ApiService.listarSucursales(cuentaId: cuentaId);
      if (_sucursales.isNotEmpty) _sucursalSeleccionada = _sucursales[0]['sucursalId'];
    } catch (_) {}
    if (mounted) setState(() {});
    _cargarCargos();
  }

  Future<void> _generarCorte() async {
    final periodoCtrl = TextEditingController(text: DateTime.now().toIso8601String().substring(0, 7));
    final periodo = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Generar Corte Mensual'),
        content: TextField(controller: periodoCtrl, decoration: const InputDecoration(labelText: 'Período (YYYY-MM)', border: OutlineInputBorder())),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, periodoCtrl.text), child: const Text('Generar')),
        ],
      ),
    );

    if (periodo == null || periodo.isEmpty) return;

    setState(() => _cargando = true);
    try {
      final response = await ApiService.generarCorte(periodo);
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${response['mensaje']} Total: \$${response['totalFacturado']}'), backgroundColor: Colors.green));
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
          if (_empresaSeleccionada != null && _sucursalSeleccionada != null)
            IconButton(icon: const Icon(Icons.play_arrow), onPressed: _generarCorte, tooltip: 'Generar Corte del Mes'),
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
                  child: _cargos.isEmpty
                      ? const Center(child: Text('No hay cargos generados.'))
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
                ),
              ],
            ),
    );
  }
}
