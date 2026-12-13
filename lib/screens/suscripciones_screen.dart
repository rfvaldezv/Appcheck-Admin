import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SuscripcionesScreen extends StatefulWidget {
  const SuscripcionesScreen({super.key});

  @override
  State<SuscripcionesScreen> createState() => _SuscripcionesScreenState();
}

class _SuscripcionesScreenState extends State<SuscripcionesScreen> {
  Map<String, dynamic>? _suscripcion;
  List<dynamic> _conceptos = [];
  List<dynamic> _sucursales = [];
  List<dynamic> _empresas = [];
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

      // 👇 SuperAdmin y Vendedor pueden ver el selector de Empresa 👇
      if (_rolUsuario == 'SuperAdmin' || _rolUsuario == 'Vendedor') {
        _empresas = await ApiService.listarEmpresasAdmin();
        _empresaSeleccionada = null; // No seleccionar automáticamente
      } else {
        _empresaSeleccionada = contexto['cuentaId'];
      }

      if (_empresaSeleccionada != null) {
        _sucursales = await ApiService.listarSucursales(cuentaId: _empresaSeleccionada);
        if (_sucursales.isNotEmpty) {
          _sucursalSeleccionada = _sucursales[0]['sucursalId'];
        }
      }

      final con = await ApiService.listarConceptos();
      
      if (mounted) {
        setState(() {
          _conceptos = con;
          _cargando = false;
        });
      }
      
      if (_empresaSeleccionada != null && _sucursalSeleccionada != null) {
        _cargarSuscripcion();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _cargarSuscripcion() async {
    if (_empresaSeleccionada == null || _sucursalSeleccionada == null) return;
    try {
      final sub = await ApiService.obtenerSuscripcion(_empresaSeleccionada!, sucursalId: _sucursalSeleccionada);
      if (mounted) setState(() => _suscripcion = sub);
    } catch (_) {
      if (mounted) setState(() => _suscripcion = null);
    }
  }

  Future<void> _cambiarEmpresa(String? cuentaId) async {
    if (cuentaId == null || cuentaId == _empresaSeleccionada) return;
    setState(() {
      _empresaSeleccionada = cuentaId;
      _sucursalSeleccionada = null;
      _suscripcion = null;
      _sucursales = [];
    });

    try {
      _sucursales = await ApiService.listarSucursales(cuentaId: cuentaId);
      if (_sucursales.isNotEmpty) {
        _sucursalSeleccionada = _sucursales[0]['sucursalId'];
      }
    } catch (e) {
      _sucursales = [];
    }
    if (mounted) setState(() {});
    _cargarSuscripcion();
  }

  Future<void> _cambiarSucursal(String? sucursalId) async {
    if (sucursalId == null || sucursalId == _sucursalSeleccionada) return;
    setState(() {
      _sucursalSeleccionada = sucursalId;
      _suscripcion = null;
    });
    _cargarSuscripcion();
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
                      onChanged: (v) => _cambiarSucursal(v),
                    ),
                  ),
                const Divider(),
                Expanded(
                  child: _suscripcion == null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('No hay suscripción activa para esta sucursal.'),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _sucursalSeleccionada != null ? () => _mostrarModalArmarSuscripcion() : null,
                                child: const Text('Armar Suscripción'),
                              ),
                            ],
                          ),
                        )
                      : _buildSuscripcionDetalle(),
                ),
              ],
            ),
    );
  }

  Widget _buildSuscripcionDetalle() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(child: ListTile(title: const Text('Plan'), subtitle: Text(_suscripcion!['plan'] ?? 'Sin plan'))),
          Card(child: ListTile(title: const Text('Sucursal'), subtitle: Text(_suscripcion!['sucursal'] ?? 'Matriz'))),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: () => _mostrarModalArmarSuscripcion(suscripcionActual: _suscripcion),
                icon: const Icon(Icons.edit),
                label: const Text('Editar'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _eliminarSuscripcion,
                icon: const Icon(Icons.cancel, color: Colors.red),
                label: const Text('Cancelar', style: TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _mostrarModalArmarSuscripcion({dynamic suscripcionActual}) {
    int limiteEmpleados = suscripcionActual?['limiteEmpleados'] ?? 10;
    bool tieneSimulador = suscripcionActual?['tieneSimulador'] ?? false;
    List<Map<String, dynamic>> detalles = [];
    if (suscripcionActual != null && suscripcionActual['detalles'] != null) {
      for (var d in suscripcionActual['detalles']) {
        detalles.add({
          'conceptoId': d['conceptoId'],
          'cantidad': d['cantidad'] ?? 1,
          'precioUnitario': d['precioUnitario'] ?? 0,
        });
      }
    }
    final esEdicion = suscripcionActual != null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(esEdicion ? 'Editar Suscripción' : 'Armar Suscripción'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: limiteEmpleados.toString(),
                    decoration: const InputDecoration(labelText: 'Límite de Empleados', border: OutlineInputBorder()),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => limiteEmpleados = int.tryParse(v) ?? 10,
                  ),
                  SwitchListTile(
                    title: const Text('Incluye Simulador de Checadas'),
                    value: tieneSimulador,
                    onChanged: (v) => setDialogState(() => tieneSimulador = v),
                  ),
                  const Divider(),
                  const Text('Conceptos Contratados', style: TextStyle(fontWeight: FontWeight.bold)),
                  ..._conceptos.map((c) {
                    final seleccionado = detalles.any((d) => d['conceptoId'] == c['conceptoId']);
                    return CheckboxListTile(
                      title: Text(c['nombre']),
                      subtitle: Text('\$${c['precioUnitario']}'),
                      value: seleccionado,
                      onChanged: (v) {
                        setDialogState(() {
                          if (v == true) {
                            detalles.add({
                              'conceptoId': c['conceptoId'],
                              'cantidad': 1,
                              'precioUnitario': c['precioUnitario'],
                            });
                          } else {
                            detalles.removeWhere((d) => d['conceptoId'] == c['conceptoId']);
                          }
                        });
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (detalles.isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Selecciona al menos un concepto')));
                  return;
                }
                try {
                  if (esEdicion) {
                    // 👇 Enviar TODOS los campos necesarios 👇
                    await ApiService.editarSuscripcion(
                      id: suscripcionActual['suscripcionId'],
                      cuentaId: _empresaSeleccionada!,
                      sucursalId: _sucursalSeleccionada!,
                      planId: suscripcionActual['planId'] ?? '479773D2-B32D-4FFE-864E-3FAC6406BC4D',
                      limiteEmpleados: limiteEmpleados,
                      tieneSimulador: tieneSimulador,
                      detalles: detalles,
                    );
                  } else {
                    if (_sucursalSeleccionada == null) {
                      ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Selecciona una sucursal')));
                      return;
                    }
                    await ApiService.crearSuscripcion(
                      cuentaId: _empresaSeleccionada!,
                      sucursalId: _sucursalSeleccionada!,
                      planId: '479773D2-B32D-4FFE-864E-3FAC6406BC4D',
                      limiteEmpleados: limiteEmpleados,
                      tieneSimulador: tieneSimulador,
                      detalles: detalles,
                    );
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                  _cargarSuscripcion();
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(esEdicion ? 'Suscripción actualizada' : 'Suscripción creada'), 
                    backgroundColor: Colors.green
                  ));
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

  Future<void> _eliminarSuscripcion() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar Suscripción'),
        content: const Text('¿Estás seguro de cancelar esta suscripción?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      try {
        await ApiService.eliminarSuscripcion(_suscripcion!['suscripcionId']);
        _cargarSuscripcion();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Suscripción cancelada')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e'), backgroundColor: Colors.red));
      }
    }
  }
}
