import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../services/api_service.dart';

class ImportacionScreen extends StatefulWidget {
  const ImportacionScreen({super.key});

  @override
  State<ImportacionScreen> createState() => _ImportacionScreenState();
}

class _ImportacionScreenState extends State<ImportacionScreen> {
  String? _archivoBase64;
  String? _nombreArchivo;
  List<dynamic> _columnas = [];
  String? _columnaEmpleado;
  String? _columnaTimestamp;
  String? _columnaTipo;
  bool _cargando = false;
  String? _resultado;

  Future<void> _seleccionarArchivo() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xls', 'xlsx'],
      );

      if (result.isEmpty) return;

      final file = result.first;
      // 👇 Leer los bytes con el nuevo método de file_picker v13+ 👇
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return;

      final base64 = base64Encode(bytes);
      
      setState(() {
        _archivoBase64 = base64;
        _nombreArchivo = file.name;
        _cargando = true;
        _resultado = null;
      });

      // El backend devuelve las columnas del Excel
      final columnas = await ApiService.obtenerColumnasExcel(base64);
      
      if (mounted) {
        setState(() {
          _columnas = columnas;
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

  Future<void> _importar() async {
    if (_archivoBase64 == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona un archivo primero')));
      return;
    }
    if (_columnaEmpleado == null || _columnaTimestamp == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mapea las columnas de Empleado y Timestamp')));
      return;
    }

    setState(() {
      _cargando = true;
      _resultado = null;
    });

    try {
      final response = await ApiService.importarChecadas(
        archivoBase64: _archivoBase64!,
        nombreArchivo: _nombreArchivo!,
        columnaNumeroEmpleado: _columnaEmpleado!,
        columnaTimestamp: _columnaTimestamp!,
        columnaTipoChecada: _columnaTipo,
      );
      if (mounted) {
        setState(() {
          _cargando = false;
          _resultado = '✅ Importación completada\n'
              'Total registros: ${response['totalRegistros']}\n'
              'Importados: ${response['importados']}\n'
              'Omitidos: ${response['omitidos']}\n'
              'Errores: ${response['totalErrores']}';
        });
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
        title: const Text('Importar Checadas (Zteco)'),
        backgroundColor: const Color(0xFF0F766E),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('1. Selecciona el archivo Excel de Zteco', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _cargando ? null : _seleccionarArchivo,
              icon: const Icon(Icons.upload_file),
              label: Text(_nombreArchivo ?? 'Seleccionar archivo Excel'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
            ),
            if (_columnas.isNotEmpty) ...[
              const SizedBox(height: 24),
              const Text('2. Mapea las columnas', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _columnaEmpleado,
                decoration: const InputDecoration(labelText: 'Columna de Número de Empleado', border: OutlineInputBorder()),
                items: _columnas.map((c) => DropdownMenuItem(value: c.toString(), child: Text(c.toString()))).toList(),
                onChanged: (v) => setState(() => _columnaEmpleado = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _columnaTimestamp,
                decoration: const InputDecoration(labelText: 'Columna de Fecha y Hora', border: OutlineInputBorder()),
                items: _columnas.map((c) => DropdownMenuItem(value: c.toString(), child: Text(c.toString()))).toList(),
                onChanged: (v) => setState(() => _columnaTimestamp = v),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _columnaTipo,
                decoration: const InputDecoration(labelText: 'Columna de Tipo (Opcional)', border: OutlineInputBorder()),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Sin tipo (asumir Entrada)')),
                  ..._columnas.map((c) => DropdownMenuItem(value: c.toString(), child: Text(c.toString()))),
                ],
                onChanged: (v) => setState(() => _columnaTipo = v),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _cargando ? null : _importar,
                icon: _cargando ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.play_arrow),
                label: Text(_cargando ? 'Importando...' : 'Importar Checadas'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                ),
              ),
            ],
            if (_resultado != null) ...[
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  border: Border.all(color: Colors.green),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_resultado!, style: TextStyle(color: Colors.green.shade900)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
