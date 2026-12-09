import 'package:flutter/material.dart';
import '../services/api_service.dart';

class VacacionesIncidenciasScreen extends StatefulWidget {
  const VacacionesIncidenciasScreen({super.key});

  @override
  State<VacacionesIncidenciasScreen> createState() => _VacacionesIncidenciasScreenState();
}

class _VacacionesIncidenciasScreenState extends State<VacacionesIncidenciasScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<dynamic> _empleados = [];
  String? _empleadoSeleccionado;
  bool _cargandoEmpleados = true;

  List<dynamic> _vacaciones = [];
  List<dynamic> _incidencias = [];
  List<dynamic> _faltasJustificadas = [];
  bool _cargandoDatos = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _cargarEmpleados();
    _cargarFaltasJustificadas();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _cargarEmpleados() async {
    setState(() => _cargandoEmpleados = true);
    try {
      final data = await ApiService.listarEmpleados();
      setState(() {
        _empleados = data;
        _cargandoEmpleados = false;
      });
    } catch (e) {
      setState(() => _cargandoEmpleados = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error cargando empleados: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _cargarFaltasJustificadas() async {
    try {
      final data = await ApiService.listarFaltasJustificadas();
      if (mounted) setState(() => _faltasJustificadas = data);
    } catch (_) {}
  }

  Future<void> _cargarDatosEmpleado(String empleadoId) async {
    setState(() {
      _cargandoDatos = true;
      _vacaciones = [];
      _incidencias = [];
    });
    try {
      final vacs = await ApiService.listarVacaciones(empleadoId);
      final incs = await ApiService.listarIncidencias(empleadoId);
      if (mounted) {
        setState(() {
          _vacaciones = vacs;
          _incidencias = incs;
          _cargandoDatos = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cargandoDatos = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _agregarVacacion() async {
    if (_empleadoSeleccionado == null) return;
    final DateTimeRange? rango = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      helpText: 'Selecciona el rango de vacaciones',
    );
    if (rango == null) return;
    try {
      await ApiService.crearVacacion(
        empleadoId: _empleadoSeleccionado!,
        fechaInicio: rango.start,
        fechaFin: rango.end,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Vacación registrada')));
        _cargarDatosEmpleado(_empleadoSeleccionado!);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _eliminarVacacion(String id) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar'),
        content: const Text('¿Eliminar esta vacación?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      try {
        await ApiService.eliminarVacacion(id);
        if (mounted && _empleadoSeleccionado != null) _cargarDatosEmpleado(_empleadoSeleccionado!);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _agregarIncidencia() async {
    if (_empleadoSeleccionado == null) return;
    DateTime fechaSeleccionada = DateTime.now();
    String? faltaSeleccionada;
    final comentarioController = TextEditingController();

    final resultado = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: const Text('Nueva Incidencia'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: const Icon(Icons.calendar_today),
                  title: const Text('Fecha'),
                  subtitle: Text('${fechaSeleccionada.day}/${fechaSeleccionada.month}/${fechaSeleccionada.year}'),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: fechaSeleccionada,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) setStateDialog(() => fechaSeleccionada = picked);
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: faltaSeleccionada,
                  decoration: const InputDecoration(labelText: 'Falta justificada', border: OutlineInputBorder()),
                  items: _faltasJustificadas
                      .map((f) => DropdownMenuItem(value: f['faltaJustificadaId'] as String, child: Text(f['nombre'] ?? '')))
                      .toList(),
                  onChanged: (v) => setStateDialog(() => faltaSeleccionada = v),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: comentarioController,
                  decoration: const InputDecoration(labelText: 'Comentarios (opcional)', border: OutlineInputBorder()),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
          ],
        ),
      ),
    );

    if (resultado == true) {
      try {
        await ApiService.crearIncidencia(
          empleadoId: _empleadoSeleccionado!,
          fecha: fechaSeleccionada,
          faltaJustificadaId: faltaSeleccionada,
          comentarios: comentarioController.text.trim().isEmpty ? null : comentarioController.text.trim(),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Incidencia registrada')));
          _cargarDatosEmpleado(_empleadoSeleccionado!);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  Future<void> _eliminarIncidencia(String id) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar'),
        content: const Text('¿Eliminar esta incidencia?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      try {
        await ApiService.eliminarIncidencia(id);
        if (mounted && _empleadoSeleccionado != null) _cargarDatosEmpleado(_empleadoSeleccionado!);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  String _formatearFecha(dynamic fecha) {
    if (fecha == null) return '-';
    try {
      final dt = DateTime.parse(fecha.toString()).toLocal();
      return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    } catch (_) {
      return fecha.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Vacaciones e Incidencias'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Vacaciones', icon: Icon(Icons.beach_access)),
            Tab(text: 'Incidencias', icon: Icon(Icons.event_busy)),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _cargandoEmpleados
                ? const LinearProgressIndicator()
                : DropdownButtonFormField<String>(
                    initialValue: _empleadoSeleccionado,
                    decoration: const InputDecoration(
                      labelText: 'Selecciona un empleado',
                      border: OutlineInputBorder(),
                    ),
                    items: _empleados
                        .map((e) => DropdownMenuItem(
                              value: e['empleadoId'] as String,
                              child: Text('${e['nombreCompleto']} (${e['numeroEmpleado']})'),
                            ))
                        .toList(),
                    onChanged: (v) {
                      setState(() => _empleadoSeleccionado = v);
                      if (v != null) _cargarDatosEmpleado(v);
                    },
                  ),
          ),
          Expanded(
            child: _empleadoSeleccionado == null
                ? const Center(child: Text('Selecciona un empleado para ver sus registros'))
                : _cargandoDatos
                    ? const Center(child: CircularProgressIndicator())
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildVacacionesTab(),
                          _buildIncidenciasTab(),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildVacacionesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${_vacaciones.length} vacaciones registradas',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _agregarVacacion,
                icon: const Icon(Icons.add),
                label: const Text('Agregar Vacación'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _vacaciones.isEmpty
              ? const Center(child: Text('No hay vacaciones registradas'))
              : ListView.separated(
                  itemCount: _vacaciones.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final v = _vacaciones[index];
                    return ListTile(
                      leading: const Icon(Icons.beach_access, color: Colors.teal),
                      title: Text('Del ${_formatearFecha(v['fechaInicio'])} al ${_formatearFecha(v['fechaFin'])}'),
                      subtitle: Text('${v['diasTotales']} días - Estatus: ${v['estatus']}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _eliminarVacacion(v['vacacionId']),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildIncidenciasTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${_incidencias.length} incidencias registradas',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _agregarIncidencia,
                icon: const Icon(Icons.add),
                label: const Text('Agregar Incidencia'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _incidencias.isEmpty
              ? const Center(child: Text('No hay incidencias registradas'))
              : ListView.separated(
                  itemCount: _incidencias.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final i = _incidencias[index];
                    return ListTile(
                      leading: const Icon(Icons.event_busy, color: Colors.orange),
                      title: Text(_formatearFecha(i['fecha'])),
                      subtitle: Text(
                        i['faltaJustificada'] != null
                            ? 'Falta: ${i['faltaJustificada']}${i['comentarios'] != null ? ' - ${i['comentarios']}' : ''}'
                            : (i['comentarios'] ?? 'Sin comentarios'),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _eliminarIncidencia(i['incidenciaId']),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
