import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_saver/file_saver.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../services/api_service.dart';
import '../widgets/reportes_filtros.dart';

class RetardosScreen extends StatefulWidget {
  const RetardosScreen({super.key});

  @override
  State<RetardosScreen> createState() => _RetardosScreenState();
}

class _RetardosScreenState extends State<RetardosScreen> {
  Map<String, dynamic>? _datos;
  bool _cargando = false;
  String? _error;

  Future<void> _cargarReporte({
    required DateTime fechaInicio, required DateTime fechaFin,
    String? cuentaId, String? sucursalId, String? empleadoId,
  }) async {
    setState(() { _cargando = true; _error = null; });
    try {
      final data = await ApiService.obtenerReporteRetardos(
        fechaInicio: fechaInicio, fechaFin: fechaFin,
        cuentaId: cuentaId, sucursalId: sucursalId, empleadoId: empleadoId,
      );
      setState(() { _datos = data; _cargando = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _cargando = false; });
    }
  }

  Future<void> _exportarExcel() async {
    if (_datos == null) return;
    final detalle = _datos!['detalle'] as List;
    final resumen = _datos!['resumen'] as Map;
    final buffer = StringBuffer();
    buffer.writeln('<html><head><meta charset="UTF-8"></head><body>');
    buffer.writeln('<h2>Reporte de Retardos - ${_datos!['fechaInicio']} al ${_datos!['fechaFin']}</h2>');
    buffer.writeln('<table border="1"><tr><th>Fecha</th><th>Empleado</th><th>Número</th><th>Turno</th><th>Entrada Turno</th><th>Entrada Real</th><th>Minutos Retardo</th></tr>');
    for (var d in detalle) {
      buffer.writeln('<tr><td>${d['fecha']}</td><td>${d['nombreCompleto']}</td><td>${d['numeroEmpleado']}</td><td>${d['turnoNombre']}</td><td>${d['horaEntradaTurno']}</td><td>${d['horaEntradaReal']}</td><td>${d['minutosRetardo']}</td></tr>');
    }
    buffer.writeln('</table>');
    buffer.writeln('<p><b>Total Retardos:</b> ${resumen['totalRetardos']} | <b>Total Minutos:</b> ${resumen['totalMinutos']}</p></body></html>');
    
    final bytes = Uint8List.fromList(utf8.encode(buffer.toString()));
    await FileSaver.instance.saveFile(name: 'Retardos_${_datos!['fechaInicio']}', bytes: bytes, fileExtension: 'xls', mimeType: MimeType.microsoftExcel);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Excel descargado')));
  }

  Future<void> _exportarPDF() async {
    if (_datos == null) return;

    setState(() => _cargando = true);

    try {
      final detalle = _datos!['detalle'] as List;
      final resumen = _datos!['resumen'] as Map;

      // Cargar logo (opcional)
      pw.MemoryImage? logoImage;
      try {
        final logo = await rootBundle.load('assets/logo.png');
        logoImage = pw.MemoryImage(logo.buffer.asUint8List());
      } catch (_) {}

      // Cargar fuentes explícitas
      final fontData = await rootBundle.load('packages/pdf/assets/fonts/Roboto-Regular.ttf');
      final ttf = pw.Font.ttf(fontData);

      final pdf = pw.Document(
        theme: pw.ThemeData.withFont(
          base: ttf,
          bold: ttf,
        ),
      );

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
                    if (logoImage != null) pw.Image(logoImage, height: 40),
                    if (logoImage != null) pw.SizedBox(width: 10),
                    pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                      pw.Text('AppCheck', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColors.teal)),
                      pw.Text('Reporte de Retardos', style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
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
              _pdfKpi('Total Retardos', resumen['totalRetardos'].toString()),
              _pdfKpi('Total Minutos', resumen['totalMinutos'].toString()),
            ]),
            pw.SizedBox(height: 20),
            pw.Text('Detalle de Retardos', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.TableHelper.fromTextArray(
              headers: ['Fecha', 'Empleado', 'Número', 'Turno', 'Entrada Turno', 'Entrada Real', 'Minutos'],
              data: detalle.map((d) => [d['fecha'], d['nombreCompleto'], d['numeroEmpleado'], d['turnoNombre'], d['horaEntradaTurno'], d['horaEntradaReal'], d['minutosRetardo'].toString()]).toList(),
              cellAlignment: pw.Alignment.centerLeft,
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 10),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.teal),
              oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
              cellStyle: const pw.TextStyle(fontSize: 9),
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            ),
          ],
        ),
      );

      final bytes = await pdf.save();
      await FileSaver.instance.saveFile(
        name: 'Retardos_${_datos!['fechaInicio']}',
        bytes: Uint8List.fromList(bytes),
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );

      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PDF descargado'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _cargando = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al generar PDF: $e'), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reporte de Retardos'), backgroundColor: const Color(0xFF0F766E),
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
              _kpiCard('Total Retardos', _datos!['resumen']['totalRetardos'].toString(), Colors.orange),
              const SizedBox(width: 12),
              _kpiCard('Total Minutos', _datos!['resumen']['totalMinutos'].toString(), Colors.red),
            ]),
            const SizedBox(height: 24),
            Expanded(child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10)]),
              child: (_datos!['detalle'] as List).isEmpty ? const Center(child: Text('No hay retardos en el período seleccionado.'))
              : ListView.separated(itemCount: (_datos!['detalle'] as List).length, separatorBuilder: (_, _) => const Divider(height: 1), itemBuilder: (context, index) {
                final d = _datos!['detalle'][index];
                return ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFFFFF3E0), child: Icon(Icons.warning, color: Colors.orange)),
                  title: Text('${d['fecha']} - ${d['nombreCompleto']} (${d['numeroEmpleado']})'),
                  subtitle: Text('Turno: ${d['turnoNombre']} | Esperada: ${d['horaEntradaTurno']} | Real: ${d['horaEntradaReal']}'),
                  trailing: Text('${d['minutosRetardo']} min', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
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
