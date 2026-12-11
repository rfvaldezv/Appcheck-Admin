import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SimuladorChecadasScreen extends StatefulWidget {
  const SimuladorChecadasScreen({super.key});

  @override
  State<SimuladorChecadasScreen> createState() => _SimuladorChecadasScreenState();
}

class _SimuladorChecadasScreenState extends State<SimuladorChecadasScreen> {
  DateTime _fechaInicio = DateTime.now().subtract(const Duration(days: 7));
  DateTime _fechaFin = DateTime.now();
  String? _sucursalSeleccionada;
  bool _generarRetardos = false;
  bool _generarFaltas = false;
  bool _cargando = false;
  String? _resultado;
  bool _error = false;

  List<dynamic> _sucursales = [];
  List<dynamic> _empleados = [];
  final Set<String> _empleadosSeleccionados = {};
  bool _cargandoDatos = true;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() => _cargandoDatos = true);
    try {
      final sucs = await ApiService.listarSucursales();
      final emps = await ApiService.listarEmpleados();
      if (mounted) {
        setState(() {
          _sucursales = sucs;
          _empleados = emps;
          _cargandoDatos = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cargandoDatos = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error cargando catálogos: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  List<dynamic> _empleadosFiltrados() {
    if (_sucursalSeleccionada == null) return _empleados;
    return _empleados.where((e) => e['sucursalId'] == _sucursalSeleccionada).toList();
  }

  Future<void> _seleccionarFecha({required bool esInicio}) async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: esInicio ? _fechaInicio : _fechaFin,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      helpText: esInicio ? 'Fecha Inicio' : 'Fecha Fin',
    );
    if (fecha != null) {
      setState(() {
        if (esInicio) {
          _fechaInicio = fecha;
          if (_fechaFin.isBefore(_fechaInicio)) _fechaFin = _fechaInicio;
        } else {
          _fechaFin = fecha;
        }
      });
    }
  }

  Future<void> _generar() async {
    if (_empleadosSeleccionados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona al menos un empleado.'), backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() {
      _cargando = true;
      _resultado = null;
      _error = false;
    });

    try {
      final response = await ApiService.generarChecadas(
        fechaInicio: _fechaInicio,
        fechaFin: _fechaFin,
        sucursalId: _sucursalSeleccionada,
        empleadoIds: _empleadosSeleccionados.toList(),
        generarRetardos: _generarRetardos,
        generarFaltas: _generarFaltas,
      );
      if (mounted) {
        setState(() {
          _cargando = false;
          _resultado = '✅ Generación completada\n'
              'Empleados procesados: ${response['totalEmpleados']}\n'
              'Registros creados: ${response['totalRegistrosCreados']}\n'
              'Días omitidos: ${response['totalDiasOmitidos']}\n'
              'Rango: ${response['fechaInicio']} al ${response['fechaFin']}';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _cargando = false;
          _error = true;
          // Si el backend devuelve error 403 (no contratado), mostramos mensaje amigable
          if (e.toString().contains('No tienes acceso') || e.toString().contains('403')) {
            _resultado = '🚫 Módulo no contratado.\n\nContacta a ventas para adquirir el Simulador de Checadas.';
          } else {
            _resultado = '❌ Error: $e';
          }
        });
      }
    }
  }

  String _formatearFecha(DateTime f) => '${f.day.toString().padLeft(2, '0')}/${f.month.toString().padLeft(2, '0')}/${f.year}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Simulador de Checadas'),
        backgroundColor: const Color(0xFF0F766E),
      ),
      body: _cargandoDatos
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Rango de fechas
                  const Text('1. Rango de Fechas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _seleccionarFecha(esInicio: true),
                          icon: const Icon(Icons.calendar_today),
                          label: Text('Inicio: ${_formatearFecha(_fechaInicio)}'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _seleccionarFecha(esInicio: false),
                          icon: const Icon(Icons.calendar_today),
                          label: Text('Fin: ${_formatearFecha(_fechaFin)}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Filtros
                  const Text('2. Filtros', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _sucursalSeleccionada,
                    decoration: const InputDecoration(
                      labelText: 'Sucursal (opcional)',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Todas las sucursales')),
                      ..._sucursales.map((s) => DropdownMenuItem(
                            value: s['sucursalId'] as String,
                            child: Text(s['nombre'] ?? 'Sin nombre'),
                          )),
                    ],
                    onChanged: (v) => setState(() {
                      _sucursalSeleccionada = v;
                      _empleadosSeleccionados.clear();
                    }),
                  ),
                  const SizedBox(height: 16),

                  // Opciones
                  const Text('3. Opciones de Simulación', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    title: const Text('Generar retardos aleatorios (15% de probabilidad)'),
                    subtitle: const Text('Agrega 5-20 minutos de retraso a algunas entradas'),
                    value: _generarRetardos,
                    onChanged: (v) => setState(() => _generarRetardos = v),
                  ),
                  SwitchListTile(
                    title: const Text('Generar faltas aleatorias (10% de probabilidad)'),
                    subtitle: const Text('Omite la checada de algunos días (respetando vacaciones y faltas justificadas)'),
                    value: _generarFaltas,
                    onChanged: (v) => setState(() => _generarFaltas = v),
                  ),
                  const SizedBox(height: 24),

                  // Empleados
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('4. Empleados', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      TextButton.icon(
                        onPressed: () {
                          setState(() {
                            final lista = _empleadosFiltrados();
                            if (_empleadosSeleccionados.length == lista.length) {
                              _empleadosSeleccionados.clear();
                            } else {
                              _empleadosSeleccionados.addAll(lista.map((e) => e['empleadoId'] as String));
                            }
                          });
                        },
                        icon: const Icon(Icons.select_all),
                        label: Text(_empleadosSeleccionados.length == _empleadosFiltrados().length ? 'Deseleccionar todos' : 'Seleccionar todos'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: _empleadosFiltrados().isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: Text('No hay empleados con estos filtros')),
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            itemCount: _empleadosFiltrados().length,
                            itemBuilder: (context, index) {
                              final emp = _empleadosFiltrados()[index];
                              final id = emp['empleadoId'] as String;
                              return CheckboxListTile(
                                title: Text(emp['nombreCompleto'] ?? ''),
                                subtitle: Text('Número: ${emp['numeroEmpleado']}'),
                                value: _empleadosSeleccionados.contains(id),
                                onChanged: (v) {
                                  setState(() {
                                    if (v == true) {
                                      _empleadosSeleccionados.add(id);
                                    } else {
                                      _empleadosSeleccionados.remove(id);
                                    }
                                  });
                                },
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${_empleadosSeleccionados.length} empleados seleccionados',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.teal),
                  ),
                  const SizedBox(height: 24),

                  // Botón generar
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _cargando || _empleadosSeleccionados.isEmpty ? null : _generar,
                      icon: _cargando
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.play_arrow),
                      label: Text(_cargando ? 'Generando...' : 'GENERAR CHECADAS'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),

                  // Resultado
                  if (_resultado != null) ...[
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _error ? Colors.red.shade50 : Colors.green.shade50,
                        border: Border.all(color: _error ? Colors.red : Colors.green),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _resultado!,
                        style: TextStyle(
                          color: _error ? Colors.red.shade900 : Colors.green.shade900,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
