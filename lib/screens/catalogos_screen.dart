import 'package:flutter/material.dart';
import '../services/api_service.dart';

class CatalogosScreen extends StatefulWidget {
  const CatalogosScreen({super.key});

  @override
  State<CatalogosScreen> createState() => _CatalogosScreenState();
}

class _CatalogosScreenState extends State<CatalogosScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Catálogos'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Áreas', icon: Icon(Icons.business)),
            Tab(text: 'Puestos', icon: Icon(Icons.work)),
            Tab(text: 'Sexos', icon: Icon(Icons.people)),
            Tab(text: 'Faltas Justificadas', icon: Icon(Icons.event_busy)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _CatalogoSimpleTab(
            titulo: 'Áreas',
            endpointListar: 'area',
            permiteEditar: true,
          ),
          _CatalogoSimpleTab(
            titulo: 'Puestos',
            endpointListar: 'puesto',
            permiteEditar: true,
          ),
          _CatalogoSimpleTab(
            titulo: 'Sexos',
            endpointListar: 'sexo',
            permiteEditar: false,
            permiteAgregar: false,
            permiteEliminar: false,
          ),
          _CatalogoSimpleTab(
            titulo: 'Faltas Justificadas',
            endpointListar: 'faltajustificada',
            permiteEditar: false,
          ),
        ],
      ),
    );
  }
}

/// Tab genérica para catálogos que siguen el mismo patrón (listar, crear, editar, eliminar)
class _CatalogoSimpleTab extends StatefulWidget {
  final String titulo;
  final String endpointListar;
  final bool permiteAgregar;
  final bool permiteEditar;
  final bool permiteEliminar;

  const _CatalogoSimpleTab({
    required this.titulo,
    required this.endpointListar,
    this.permiteAgregar = true,
    this.permiteEditar = true,
    this.permiteEliminar = true,
  });

  @override
  State<_CatalogoSimpleTab> createState() => _CatalogoSimpleTabState();
}

class _CatalogoSimpleTabState extends State<_CatalogoSimpleTab> {
  List<dynamic> _items = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final data = await _listar();
      setState(() {
        _items = data;
        _cargando = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  Future<List<dynamic>> _listar() async {
    switch (widget.endpointListar) {
      case 'area':
        return await ApiService.listarAreas();
      case 'puesto':
        return await ApiService.listarPuestos();
      case 'sexo':
        return await ApiService.listarSexos();
      case 'faltajustificada':
        return await ApiService.listarFaltasJustificadas();
      default:
        throw Exception('Endpoint no soportado: ${widget.endpointListar}');
    }
  }

  Future<void> _crear(String nombre) async {
    switch (widget.endpointListar) {
      case 'area':
        await ApiService.crearArea(nombre);
        break;
      case 'puesto':
        await ApiService.crearPuesto(nombre);
        break;
      case 'faltajustificada':
        await ApiService.crearFaltaJustificada(nombre);
        break;
      default:
        throw Exception('No se puede crear en este catálogo');
    }
    await _cargar();
  }

  Future<void> _editar(String id, String nombre) async {
    switch (widget.endpointListar) {
      case 'area':
        await ApiService.editarArea(id, nombre);
        break;
      case 'puesto':
        await ApiService.editarPuesto(id, nombre);
        break;
      default:
        throw Exception('No se puede editar este catálogo');
    }
    await _cargar();
  }

  Future<void> _eliminar(String id) async {
    switch (widget.endpointListar) {
      case 'area':
        await ApiService.eliminarArea(id);
        break;
      case 'puesto':
        await ApiService.eliminarPuesto(id);
        break;
      case 'faltajustificada':
        await ApiService.eliminarFaltaJustificada(id);
        break;
      default:
        throw Exception('No se puede eliminar en este catálogo');
    }
    await _cargar();
  }

  Future<void> _mostrarDialogoCrear() async {
    final controller = TextEditingController();
    final nombre = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Nueva ${widget.titulo}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (nombre != null && nombre.isNotEmpty) {
      try {
        await _crear(nombre);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Creado correctamente')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _mostrarDialogoEditar(String id, String nombreActual) async {
    final controller = TextEditingController(text: nombreActual);
    final nombre = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Editar ${widget.titulo}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Nombre', border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (nombre != null && nombre.isNotEmpty) {
      try {
        await _editar(id, nombre);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Actualizado correctamente')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  Future<void> _confirmarEliminar(String id, String nombre) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text('¿Eliminar "$nombre"?'),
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
        await _eliminar(id);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Eliminado correctamente')));
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
      }
    }
  }

  String _obtenerId(Map item) {
    // Los IDs vienen como 'areaId', 'puestoId', 'sexoId', 'faltaJustificadaId'
    if (item.containsKey('areaId')) return item['areaId'];
    if (item.containsKey('puestoId')) return item['puestoId'];
    if (item.containsKey('sexoId')) return item['sexoId'];
    if (item.containsKey('faltaJustificadaId')) return item['faltaJustificadaId'];
    return '';
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error, color: Colors.red, size: 48),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            ElevatedButton(onPressed: _cargar, child: const Text('Reintentar')),
          ],
        ),
      );
    }

    return Column(
      children: [
        if (widget.permiteAgregar)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_items.length} ${widget.titulo} registradas',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _mostrarDialogoCrear,
                  icon: const Icon(Icons.add),
                  label: Text('Nueva ${widget.titulo}'),
                ),
              ],
            ),
          ),
        Expanded(
          child: _items.isEmpty
              ? Center(child: Text('No hay ${widget.titulo} registradas'))
              : ListView.separated(
                  itemCount: _items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = Map<String, dynamic>.from(_items[index]);
                    final nombre = item['nombre'] ?? '';
                    final id = _obtenerId(item);
                    return ListTile(
                      leading: const Icon(Icons.circle, size: 12, color: Colors.teal),
                      title: Text(nombre),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.permiteEditar)
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => _mostrarDialogoEditar(id, nombre),
                              tooltip: 'Editar',
                            ),
                          if (widget.permiteEliminar)
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _confirmarEliminar(id, nombre),
                              tooltip: 'Eliminar',
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
