import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_saver/file_saver.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../services/api_service.dart';
import '../widgets/reportes_filtros.dart';

class AusenciasScreen extends StatefulWidget {
  const AusenciasScreen({super.key});

  @override
  State<AusenciasScreen> createState() => _AusenciasScreenState();
}

class _AusenciasScreenState extends State<AusenciasScreen> {
  Map<String, dynamic>? _datos;
  bool _cargando = false;
  String? _error;
  String _filtroTipo = 'Todas';

  Future<void> _cargarReporte({
    required DateTime fechaInicio, required DateTime fechaFin,
    String? cuentaId, String? sucursalId, String? empleadoId,
  }) async {
    setState(() { _cargando = true; _error = null; });
    try {
      final data = await ApiService.obtenerReporteAusencias(
        fechaInicio: fechaInicio, fechaFin: fechaFin,
        cuentaId: cuentaId, sucursalId: sucursalId, empleadoId: empleadoId,
      );
      setState(() { _datos = data; _cargando = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _cargando = false; });
    }
  }

  List<dynamic> _detalleFiltrado() {
    if (_datos == null) return [];
    final detalle = _datos!['detalle'] as List;
    if (_filtroTipo == 'Todas') return detalle;
    return detalle.where((d) {
      final tipo = (d['tipoAusencia'] ?? '').toString();
      if (_filtroTipo == 'Vacaciones') return tipo == 'Vacaciones';
      if (_filtroTipo == 'Justificadas') return tipo == 'Falta Justificada';
      if (_filtroTipo == 'Injustificadas') return tipo == 'Falta Injustificada';
      return true;
    }).toList();
  }

  Future<void> _exportarExcel() async {
    if (_datos == null) return;
    final detalle = _detalleFiltrado();
    final resumen = _datos!['resumen'] as Map;
    final buffer = StringBuffer();
    buffer.writeln('<html><head><meta charset="UTF-8"></head><body>');
    buffer.writeln('<h2>Reporte de Ausencias - ${_datos!['fechaInicio']} al ${_datos!['fechaFin']}</h2>');
    buffer.writeln('<p><b>Total:</b> ${resumen['totalAusencias']} | <b>Justificadas:</b> ${resumen['justificadas'] ?? 0} | <b>Injustificadas:</b> ${resumen['injustificadas'] ?? 0}</p>');
    buffer.writeln('<table border="1"><tr><th>Fecha</th><th>Empleado</th><th>Número</th><th>Turno</th><th>Entrada Turno</th><th>Tipo</th><th>Detalle</th></tr>');
    for (var d in detalle) {
      buffer.writeln('<tr><td>${d['fecha']}</td><td>${d['nombreCompleto']}</td><td>${d['numeroEmpleado']}</td><td>${d['turnoNombre']}</td><td>${d['horaEntradaTurno']}</td><td>${d['tipoAusencia'] ?? '-'}</td><td>${d['detalle'] ?? '-'}</td></tr>');
    }
    buffer.writeln('</table></body></html>');

    final bytes = Uint8List.fromList(utf8.encode(buffer.toString()));
    await FileSaver.instance.saveFile(name: 'Ausencias_${_datos!['fechaInicio']}', bytes: bytes, fileExtension: 'xls', mimeType: MimeType.microsoftExcel);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Excel descargado')));
  }

  Future<void> _exportarPDF() async {
    if (_datos == null) return;
    final detalle = _detalleFiltrado();
    final resumen = _datos!['resumen'] as Map;
    final logo = await rootBundle.load('assets/logo.png');
    final logoImage = pw.MemoryImage(logo.buffer.asUint8List());
    final pdf = pw.Document();
    final fechaGen = DateTime.now();
    final horaGen = '${fechaGen.day}/${fechaGen.month}/${fechaGen.year} ${fechaGen.hour.toString().padLeft(2, '0')}:${fechaGen.minute.toString().padLeft(2, '0')}';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (pw.Context context) => pw.Column(
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Row(children: [
                  pw.Image(logoImage, height: 40), pw.SizedBox(width: 10),
                  pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                    pw.Text('AppCheck', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.teal)),
                    pw.Text('Reporte de Ausencias', style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                  ]),
                ]),
                pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
                  pw.Text('Generado el:', style: pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                  pw.Text(horaGen, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                ]),
              ],
            ),
            pw.Divider(color: PdfColors.teal, thickness: 2),
            pw.SizedBox(height: 10),
            pw.Text('Período: ${_datos!['fechaInicio']} al ${_datos!['fechaFin']}', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
          ],
        ),
        footer: (pw.Context context) => pw.Column(
          children: [
            pw.Divider(color: PdfColors.grey300),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
              pw.Text('AppCheck - Control de Asistencia', style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
              pw.Text('Página ${context.pageNumber} de ${context.pagesCount}', style: pw.TextStyle(fontSize: 9, color: PdfColors.grey600)),
            ]),
          ],
        ),
        build: (pw.Context context) => [
          pw.Text('Resumen Ejecutivo', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceAround, children: [
            _pdfKpi('Total', (resumen['totalAusencias'] ?? 0).toString()),
            _pdfKpi('Justificadas', (resumen['justificadas'] ?? 0).toString()),
            _pdfKpi('Injustificadas', (resumen['injustificadas'] ?? 0).toString()),
          ]),
          pw.SizedBox(height: 20),
          pw.Text('Detalle de Ausencias', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: ['Fecha', 'Empleado', 'Número', 'Turno', 'Entrada', 'Tipo', 'Detalle'],
            data: detalle.map((d) => [
              d['fecha'], d['nombreCompleto'], d['numeroEmpleado'],
              d['turnoNombre'], d['horaEntradaTurno'],
              d['tipoAusencia'] ?? '-', d['detalle'] ?? '-'
            ]).toList(),
            cellAlignment: pw.Alignment.centerLeft,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.teal),
            oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
            cellStyle: const pw.TextStyle(fontSize: 8),
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
          ),
        ],
      ),
    );
    final bytes = await pdf.save();
    await FileSaver.instance.saveFile(name: 'Ausencias_${_datos!['fechaInicio']}', bytes: Uint8List.fromList(bytes), fileExtension: 'pdf', mimeType: MimeType.pdf);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PDF descargado')));
  }

  Color _colorPorTipo(String? tipo) {
    switch (tipo) {
      case 'Vacaciones': return Colors.blue;
      case 'Falta Justificada': return Colors.orange;
      case 'Falta Injustificada': return Colors.red;
      default: return Colors.grey;
    }
  }

  IconData _iconoPorTipo(String? tipo) {
    switch (tipo) {
      case 'Vacaciones': return Icons.beach_access;
      case 'Falta Justificada': return Icons.verified;
      case 'Falta Injustificada': return Icons.person_off;
      default: return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final detalleFiltrado = _detalleFiltrado();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reporte de Ausencias'), backgroundColor: const Color(0xFF0F766E),
        actions: [PopupMenuButton<String>(onSelected: (v) { if (v == 'excel') _exportarExcel(); if (v == 'pdf') _exportarPDF(); }, itemBuilder: (context) => [const PopupMenuItem(value: 'excel', child: Text('Descargar Excel')), const PopupMenuItem(value: 'pdf', child: Text('Descargar PDF'))])],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ReportesFiltros(fechaInicio: DateTime.now().subtract(const Duration(days: 7)), fechaFin: DateTime.now(), onGenerar: ({required DateTime fechaInicio, required DateTime fechaFin, String? cuentaId, String? sucursalId, String? empleadoId}) {
            _cargarReporte(fechaInicio: fechaInicio, fechaFin: fechaFin, cuentaId: cuentaId, sucursalId: sucursalId, empleadoId: empleadoId);
          }),
          const SizedBox(height: 24),
          if (_cargando) const Center(child: CircularProgressIndicator())
          else if (_error != null) Center(child: Text('Error: $_error', style: const TextStyle(color: Colors.red)))
          else if (_datos != null) ...[
            Row(children: [
              _kpiCard('Total', (_datos!['resumen']['totalAusencias'] ?? 0).toString(), Colors.blueGrey),
              const SizedBox(width: 12),
              _kpiCard('Justificadas', (_datos!['resumen']['justificadas'] ?? 0).toString(), Colors.orange),
              const SizedBox(width: 12),
              _kpiCard('Injustificadas', (_datos!['resumen']['injustificadas'] ?? 0).toString(), Colors.red),
            ]),
            const SizedBox(height: 24),
            // Filtro por tipo
            Row(children: [
              const Text('Filtrar:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: _filtroTipo,
                items: const [
                  DropdownMenuItem(value: 'Todas', child: Text('Todas')),
                  DropdownMenuItem(value: 'Vacaciones', child: Text('Vacaciones')),
                  DropdownMenuItem(value: 'Justificadas', child: Text('Faltas Justificadas')),
                  DropdownMenuItem(value: 'Injustificadas', child: Text('Faltas Injustificadas')),
                ],
                onChanged: (v) => setState(() => _filtroTipo = v ?? 'Todas'),
              ),
              const Spacer(),
              Text('Mostrando: ${detalleFiltrado.length} registros', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ]),
            const SizedBox(height: 12),
            Expanded(child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)]),
              child: detalleFiltrado.isEmpty ? const Center(child: Text('No hay ausencias en el período seleccionado.'))
              : ListView.separated(itemCount: detalleFiltrado.length, separatorBuilder: (_, _) => const Divider(height: 1), itemBuilder: (context, index) {
                final d = detalleFiltrado[index];
                final tipo = d['tipoAusencia'] as String?;
                final color = _colorPorTipo(tipo);
                return ListTile(
                  leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.15), child: Icon(_iconoPorTipo(tipo), color: color)),
                  title: Text('${d['fecha']} - ${d['nombreCompleto']} (${d['numeroEmpleado']})'),
                  subtitle: Text('Turno: ${d['turnoNombre']} | Entrada esperada: ${d['horaEntradaTurno']}${d['detalle'] != null ? '\n${d['detalle']}' : ''}'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
                    child: Text(tipo ?? '-', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
                  ),
                );
              }),
            )),
          ],
        ]),
      ),
    );
  }

  Widget _kpiCard(String label, String valor, Color color) => Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: color.withValues(alpha: 0.3)), boxShadow: [BoxShadow(color: color.withValues(alpha: 0.1), blurRadius: 8)]), child: Column(children: [Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14)), const SizedBox(height: 8), Text(valor, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 28))])));

  pw.Widget _pdfKpi(String label, String valor) => pw.Container(padding: const pw.EdgeInsets.all(10), decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.teal, width: 1), borderRadius: pw.BorderRadius.circular(8), color: PdfColors.grey50), child: pw.Column(children: [pw.Text(valor, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.teal)), pw.SizedBox(height: 4), pw.Text(label, style: pw.TextStyle(fontSize: 9, color: PdfColors.grey700))]));
}
