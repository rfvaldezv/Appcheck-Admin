import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_saver/file_saver.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'dashboard_home_screen.dart';
import 'empresas_screen.dart';
import 'catalogo_sucursales_screen.dart';
import 'catalogo_turnos_screen.dart';
import 'catalogos_screen.dart';
import 'dias_feriados_screen.dart';
import 'vacaciones_incidencias_screen.dart';
import 'asistencia_diaria_screen.dart';
import 'horas_extra_screen.dart';
import 'retardos_screen.dart';
import 'ausencias_screen.dart';
import 'simulador_checadas_screen.dart';
import 'usuarios_screen.dart';
import 'finanzas_screen.dart';
import 'conceptos_screen.dart';
import 'suscripciones_screen.dart';
import 'cuenta_corriente_screen.dart';
import 'corte_screen.dart';
import 'importacion_screen.dart';
import '../widgets/empleado_modal.dart';
import '../widgets/kiosko_modal.dart';
import '../widgets/reportes_ui.dart';
import '../widgets/empleados_ui.dart';
import 'package:flutter/services.dart';
import 'package:file_saver/file_saver.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class DashboardScreen extends StatefulWidget {
  final Map<String, dynamic> usuario;
  const DashboardScreen({super.key, required this.usuario});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _seccionActual = 0;
  bool _tieneSimulador = false;
  bool _cargando = true;
  String? _error;
  String? _rolUsuario;

  List<dynamic> _kioskos = [];
  bool _cargandoKioskos = false;
  String _filtroKioskos = '';

  List<dynamic> _empleados = [];
  bool _cargandoEmpleados = false;
  String _filtroEmpleados = '';
  String _filtroEstadoEmpleados = 'Todos';
  String _filtroEmpresaEmpleados = 'Todas';
  String _filtroVendedorEmpleados = 'Todos';

  // Filtros de reporte
  String? _filtroEmpresa;
  String? _filtroVendedor;
  String? _filtroMetodo;
  List<dynamic> _empresas = [];
  List<dynamic> _vendedores = [];
  final List<String> _metodos = [
    'QR',
    'QR+Rostro',
    'ID+PIN',
    'ID+Rostro',
    'Rostro',
    'Huella',
  ];

  Map<String, dynamic>? _suscripcionActual;
  bool _cargandoSuscripcion = false;

  List<dynamic> _facturas = [];
  bool _cargandoFacturas = false;

  DateTime _fechaInicio = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    1,
  );
  DateTime _fechaFin = DateTime.now();
  bool _cargandoReporte = false;
  Map<String, dynamic>? _reporteActual;

  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _cargarDatos();
    //_cargarFacturas();
    _cargarEmpresasYVendedores();
    _cargarFeatures();
    _cargarContexto();
  }

  Future<void> _cargarContexto() async {
    final ctx = await ApiService.obtenerContexto();
    if (mounted) setState(() => _rolUsuario = ctx['rol']);
  }

  Future<void> _cargarFeatures() async {
    try {
      // Usa el mismo cuentaId que pusiste en el menú de Finanzas
      final features = await ApiService.obtenerFeatures('D5A470D4-A034-4EFA-BFB5-9DFD4FF09A03');
      if (mounted) setState(() => _tieneSimulador = features['tieneSimulador'] ?? false);
    } catch (_) {}
  }

  Future<void> _cargarEmpresasYVendedores() async {
    try {
      final empresas = await ApiService.listarEmpresas();
      final vendedores = await ApiService.listarVendedores();
      if (!mounted) return;
      setState(() {
        _empresas = empresas;
        _vendedores = vendedores;
      });
    } catch (e) {
      debugPrint('Error cargando empresas/vendedores: $e');
    }
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final kioskos = await ApiService.listarKioskos();
      final empleados = await ApiService.listarEmpleados();
      if (!mounted) return;
      setState(() {
        _kioskos = kioskos;
        _empleados = empleados;
        _cargando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _cargando = false;
      });
    }
  }

  Future<void> _cargarKioskos() async {
    setState(() => _cargandoKioskos = true);
    try {
      final kioskos = await ApiService.listarKioskos();
      if (!mounted) return;
      setState(() => _kioskos = kioskos);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargandoKioskos = false);
    }
  }

  Future<void> _cargarEmpleados() async {
    setState(() => _cargandoEmpleados = true);
    try {
      final empleados = await ApiService.listarEmpleados();
      if (!mounted) return;
      setState(() => _empleados = empleados);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _cargandoEmpleados = false);
    }
  }

  Future<void> _cargarSuscripcion() async {
    setState(() => _cargandoSuscripcion = true);
    try {
      final suscripcion = await ApiService.miSuscripcion();
      if (!mounted) return;
      setState(() => _suscripcionActual = suscripcion);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _cargandoSuscripcion = false);
    }
  }

  //Future<void> _cargarFacturas() async {
  //  setState(() => _cargandoFacturas = true);
  //  try {
  //    final facturas = await ApiService.listarFacturas();
  //    if (!mounted) return;
  //    setState(() => _facturas = facturas);
  //  } catch (e) {
  //    // Silencioso
  //  } finally {
  //    if (mounted) setState(() => _cargandoFacturas = false);
  //  }
  //}

  void _mostrarModalKiosko() {
    // Si tienes un modal de Kiosko, llámalo aquí.
    // Por ahora, mostramos un mensaje temporal.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Módulo de Kioskos: selecciona uno desde el Dashboard.')),
    );
  }

  void _cerrarSesion() {
    ApiService.setToken('');
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Forzar la compilación del botón rojo (DEBUG)
    // ignore: unnecessary_statements
    ElevatedButton; // 👈 Referencia explícita

    final isDesktop = MediaQuery.of(context).size.width >= 800;

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
        leading: !isDesktop
            ? IconButton(
                icon: const Icon(Icons.menu),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              )
            : null,
        title: FutureBuilder<Map<String, String>>(
          future: ApiService.obtenerContexto(),
          builder: (ctx, snap) {
            if (!snap.hasData) return Text(_getTituloSeccion());
            final data = snap.data!;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Título de la sección (Resumen General, etc.)
                Text(_getTituloSeccion(), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                // Contexto del usuario: Nombre (Email) | Empresa | Sucursal
                Text(
                  '${data['nombre']} (${data['email']}) | ${data['empresa']} | ${data['sucursal']}',
                  style: const TextStyle(fontSize: 13, color: Colors.white70),
                ),
              ],
            );
          },
        ),
        // 👇 BOTONES DE ACCIÓN 👇
        actions: [
          IconButton(
            icon: const Icon(Icons.password),
            tooltip: 'Cambiar Contraseña',
            onPressed: _mostrarModalCambiarPassword,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar Sesión',
            onPressed: _cerrarSesion,
          ),
        ],
        // 👆 FIN DE BOTONES 👆
      ),
      drawer: !isDesktop ? _buildDrawer() : null,
      body: Row(
        children: [
          if (isDesktop) _buildSidebar(),
          Expanded(
            child: Container(
              color: const Color(0xFFF3F4F6),
              child: Column(
                children: [
                  if (isDesktop) _buildHeader(),
                  Expanded(
                    child: _cargando
                        ? const Center(child: CircularProgressIndicator())
                        : _error != null
                        ? Center(
                            child: Text(
                              'Error: $_error',
                              style: const TextStyle(color: Colors.red),
                            ),
                          )
                        : _buildContenido(isDesktop),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      child: Container(
        color: const Color(0xFF0F766E),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const SizedBox(height: 30),
            Center(
              child: Column(
                children: [
                  const Icon(Icons.qr_code_scanner, size: 60, color: Colors.white),
                  const SizedBox(height: 12),
                  const Text(
                    'AppCheck',
                    style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Admin Panel',
                    style: TextStyle(color: Colors.white70, fontSize: 13, letterSpacing: 1.0),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // --- PRINCIPAL ---
            _menuItem(0, Icons.dashboard, 'Resumen'),

            // --- CONFIGURACIÓN Y CATÁLOGOS ---
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: const Icon(Icons.settings, color: Colors.white70),
                title: const Text('Configuración', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                iconColor: Colors.white,
                collapsedIconColor: Colors.white70,
                children: [
                  _buildSubMenu('Empresas Clientes', () => const EmpresasScreen()),
                  _buildSubMenu('Sucursales', () => const CatalogoSucursalesScreen()),
                  _buildSubMenu('Kioskos', null, onTap: () => _mostrarModalKiosko()),
                  _buildSubMenu('Usuarios', () => const UsuariosScreen()),
                  _buildSubMenu('Turnos', () => const CatalogoTurnosScreen()),
                  _buildSubMenu('Días Feriados', () => const DiasFeriadosScreen()),
                  _buildSubMenu('Vacaciones e Incidencias', () => const VacacionesIncidenciasScreen()),
                ],
              ),
            ),

            // --- CAPITAL HUMANO ---
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: const Icon(Icons.people, color: Colors.white70),
                title: const Text('Capital Humano', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                iconColor: Colors.white,
                collapsedIconColor: Colors.white70,
                children: [
                  _buildSubMenu('Empleados', null, onTap: () {
                    Navigator.pop(context);
                    setState(() => _seccionActual = 2);
                  }),
                  _buildSubMenu('Catálogos Generales', () {
                    Navigator.pop(context);
                    return const CatalogosScreen();
                  }),
                ],
              ),
            ),

            // --- OPERACIÓN ---
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: const Icon(Icons.build, color: Colors.white70),
                title: const Text('Operación', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                iconColor: Colors.white,
                collapsedIconColor: Colors.white70,
                children: [
                  if (_tieneSimulador)
                    _buildSubMenu('Simulador de Checadas', () => const SimuladorChecadasScreen()),
                  _buildSubMenu('Importar Checadas (Zteco)', () => const ImportacionScreen()),
                ],
              ),
            ),

            // --- REPORTES ---
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: const Icon(Icons.file_download, color: Colors.white70),
                title: const Text('Reportes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                iconColor: Colors.white,
                collapsedIconColor: Colors.white70,
                children: [
                  _buildSubMenu('Reportes STPS', null, onTap: () {
                    Navigator.pop(context);
                    setState(() => _seccionActual = 3);
                  }),
                  _buildSubMenu('Asistencia Diaria', () {
                    Navigator.pop(context);
                    return const AsistenciaDiariaScreen();
                  }),
                  _buildSubMenu('Horas Extra', () {
                    Navigator.pop(context);
                    return const HorasExtraScreen();
                  }),
                  _buildSubMenu('Retardos', () {
                    Navigator.pop(context);
                    return const RetardosScreen();
                  }),
                  _buildSubMenu('Ausencias', () {
                    Navigator.pop(context);
                    return const AusenciasScreen();
                  }),
                ],
              ),
            ),

            // --- FINANZAS ---
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: const Icon(Icons.account_balance_wallet, color: Colors.white70),
                title: const Text('Finanzas', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                iconColor: Colors.white,
                collapsedIconColor: Colors.white70,
                children: [
                  _buildSubMenu('Catálogo de Conceptos', () => const ConceptosScreen()),
		  _buildSubMenu('Suscripciones', () => const SuscripcionesScreen()),
		  _buildSubMenu('Cuenta Corriente', () => const CuentaCorrienteScreen()),
		  _buildSubMenu('Corte y Facturación', () => const CorteScreen()),
                ],
              ),
            ),

            const Divider(color: Colors.white24),

            // 👇 BOTÓN DE CAMBIAR CONTRASEÑA (MÓVIL) 👇
            ListTile(
              leading: const Icon(Icons.password, color: Colors.white70),
              title: const Text('Cambiar Contraseña', style: TextStyle(color: Colors.white70)),
              onTap: () {
                Navigator.pop(context); // Cerrar el Drawer
                _mostrarModalCambiarPassword();
              },
            ),
            // 👆 FIN 👆

            ListTile(
              leading: const Icon(Icons.logout, color: Colors.white70),
              title: const Text('Cerrar Sesión', style: TextStyle(color: Colors.white70)),
              onTap: _cerrarSesion,
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 250,
      color: const Color(0xFF0F766E),
      child: ListView( // 👈 Cambiamos Column por ListView para permitir scroll
        padding: EdgeInsets.zero,
        children: [
          const SizedBox(height: 30),
          // Encabezado Centrado
          Center(
            child: Column(
              children: [
                const Icon(Icons.qr_code_scanner, size: 60, color: Colors.white),
                const SizedBox(height: 12),
                const Text(
                  'AppCheck',
                  style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.2),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Admin Panel',
                  style: TextStyle(color: Colors.white70, fontSize: 13, letterSpacing: 1.0),
                ),
              ],
            ),
          ),
          const SizedBox(height: 30),

          // --- PRINCIPAL ---
          _menuItem(0, Icons.dashboard, 'Resumen'),
          _menuItem(1, Icons.devices, 'Kioskos'),

          // --- CONFIGURACIÓN Y CATÁLOGOS ---
          ExpansionTile(
            leading: const Icon(Icons.settings, color: Colors.white70),
            title: const Text('Configuración', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            iconColor: Colors.white,
            collapsedIconColor: Colors.white70,
            children: [
              _buildSubMenu('Empresas', () => const EmpresasScreen()),
              _buildSubMenu('Sucursales', () => const CatalogoSucursalesScreen()),
              _buildSubMenu('Turnos', () => const CatalogoTurnosScreen()),
              _buildSubMenu('Días Feriados', () => const DiasFeriadosScreen()),
              _buildSubMenu('Vacaciones e Incidencias', () => const VacacionesIncidenciasScreen()),
              _buildSubMenu('Usuarios', () => const UsuariosScreen()),
            ],
          ),

          // --- CAPITAL HUMANO ---
          ExpansionTile(
            leading: const Icon(Icons.people, color: Colors.white70),
            title: const Text('Capital Humano', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            iconColor: Colors.white,
            collapsedIconColor: Colors.white70,
            children: [
              _buildSubMenu('Empleados', null, onTap: () => setState(() => _seccionActual = 2)),
              _buildSubMenu('Catálogos Generales', () => const CatalogosScreen()),
            ],
          ),

          // --- OPERACIÓN ---
          ExpansionTile(
            leading: const Icon(Icons.build, color: Colors.white70),
            title: const Text('Operación', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            iconColor: Colors.white,
            collapsedIconColor: Colors.white70,
            children: [
              if (_tieneSimulador)
                _buildSubMenu('Simulador de Checadas', () => const SimuladorChecadasScreen()),
            ],
          ),

          // --- REPORTES ---
          ExpansionTile(
            leading: const Icon(Icons.file_download, color: Colors.white70),
            title: const Text('Reportes', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            iconColor: Colors.white,
            collapsedIconColor: Colors.white70,
            children: [
              _buildSubMenu('Reportes STPS', null, onTap: () => setState(() => _seccionActual = 3)),
              _buildSubMenu('Asistencia Diaria', () => const AsistenciaDiariaScreen()),
              _buildSubMenu('Horas Extra', () => const HorasExtraScreen()),
              _buildSubMenu('Retardos', () => const RetardosScreen()),
              _buildSubMenu('Ausencias', () => const AusenciasScreen()),
            ],
          ),

          // --- FINANZAS ---
          ExpansionTile(
            leading: const Icon(Icons.account_balance_wallet, color: Colors.white70),
            title: const Text('Finanzas', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            iconColor: Colors.white,
            collapsedIconColor: Colors.white70,
            children: [
              // 👇 Solo SuperAdmin y Vendedor ven todo 👇
              if (_rolUsuario == 'SuperAdmin' || _rolUsuario == 'Vendedor') ...[
                _buildSubMenu('Catálogo de Conceptos', () => const ConceptosScreen()),
                _buildSubMenu('Suscripciones', () => const SuscripcionesScreen()),
                _buildSubMenu('Corte y Facturación', () => const CorteScreen()),
              ],
              // 👇 Todos ven Estado de Cuenta 👇
              _buildSubMenu('Estado de Cuenta', () => const CuentaCorrienteScreen()),
            ],
          ),

          const Divider(color: Colors.white24),

          // 👇 BOTÓN DE CAMBIAR CONTRASEÑA 👇
          ListTile(
            leading: const Icon(Icons.password, color: Colors.white70),
            title: const Text('Cambiar Contraseña', style: TextStyle(color: Colors.white70)),
            onTap: _mostrarModalCambiarPassword,
          ),
          // 👆 FIN 👆

          ListTile(
            leading: const Icon(Icons.logout, color: Colors.white70),
            title: const Text('Cerrar Sesión', style: TextStyle(color: Colors.white70)),
            onTap: _cerrarSesion,
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // 👇 HELPER: Para construir los submenús
  Widget _buildSubMenu(String title, Widget Function()? screenBuilder, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(left: 20.0),
      child: ListTile(
        dense: true,
        title: Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13)),
        onTap: () {
          if (onTap != null) {
            onTap();
          } else if (screenBuilder != null) {
            Navigator.push(context, MaterialPageRoute(builder: (context) => screenBuilder()));
          }
        },
      ),
    );
  }

  Widget _menuItem(int index, IconData icono, String titulo) {
    final seleccionado = _seccionActual == index;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: seleccionado
            ? Colors.white.withValues(alpha: 0.2)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(icono, color: Colors.white),
        title: Text(titulo, style: const TextStyle(color: Colors.white)),
        onTap: () {
          setState(() => _seccionActual = index);
          if (MediaQuery.of(context).size.width < 800) {
            Navigator.pop(context);
          }
        },
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.black12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _getTituloSeccion(),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Row(
            children: [
              const Icon(Icons.person, color: Colors.black54),
              const SizedBox(width: 8),
              Text(
                widget.usuario['nombre'] ?? 'Usuario',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 16),
              Chip(
                label: Text(widget.usuario['rol'] ?? 'Rol'),
                backgroundColor: const Color(0xFF0F766E).withValues(alpha: 0.1),
                labelStyle: const TextStyle(color: Color(0xFF0F766E)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _getTituloSeccion() {
    switch (_seccionActual) {
      case 0:
        return 'Resumen General';
      case 1:
        return 'Gestión de Kioskos';
      case 2:
        return 'Gestión de Empleados';
      case 3:
        return 'Reportes STPS';
      case 4:
        return 'Mi Suscripción';
      case 5:
        return 'Facturas';
      default:
        return 'Dashboard';
    }
  }

  Widget _buildContenido(bool isDesktop) {
    switch (_seccionActual) {
      case 0:
        return const DashboardHomeScreen();
      case 1:
        return _buildKioskos(isDesktop);
      case 2:
	  return buildEmpleadosUI(
	    context: context,
	    isDesktop: isDesktop,
	    empleados: _empleados,
	    cargandoEmpleados: _cargandoEmpleados,
	    filtroEmpleados: _filtroEmpleados,
	    filtroEstadoEmpleados: _filtroEstadoEmpleados,
	    filtroEmpresaEmpleados: _filtroEmpresaEmpleados,
	    filtroVendedorEmpleados: _filtroVendedorEmpleados,
	    onFiltroEmpleadosChanged: (v) => setState(() => _filtroEmpleados = v),
	    onFiltroEstadoChanged: (v) => setState(() => _filtroEstadoEmpleados = v),
	    onFiltroEmpresaChanged: (v) => setState(() => _filtroEmpresaEmpleados = v),
	    onFiltroVendedorChanged: (v) => setState(() => _filtroVendedorEmpleados = v),
	    onAltaEmpleado: () => mostrarModalAltaEmpleado(context, onGuardado: () => _cargarEmpleados()),
	    onEditarEmpleado: (empleado) => mostrarModalEditarEmpleado(context, empleado, onGuardado: () => _cargarEmpleados()),
	    onEliminarEmpleado: _eliminarEmpleado,
	    chipEstado: _chipEstado,
	  );
      case 3:
  	return buildReportesUI(
	    context: context,
	    isDesktop: isDesktop,
	    rolUsuario: widget.usuario['rol'] ?? '',
	    fechaInicio: _fechaInicio,
	    fechaFin: _fechaFin,
	    onFechaInicioChanged: (d) => setState(() => _fechaInicio = d),
	    onFechaFinChanged: (d) => setState(() => _fechaFin = d),
	    filtroEmpresa: _filtroEmpresa,
	    filtroVendedor: _filtroVendedor,
	    filtroMetodo: _filtroMetodo,
	    empresas: _empresas,
	    vendedores: _vendedores,
	    metodos: _metodos,
	    onFiltroEmpresaChanged: (v) => setState(() => _filtroEmpresa = v),
	    onFiltroVendedorChanged: (v) => setState(() => _filtroVendedor = v),
	    onFiltroMetodoChanged: (v) => setState(() => _filtroMetodo = v),
	    cargandoReporte: _cargandoReporte,
	    onGenerarReporte: _generarReporte,
	    onNuevaChecada: _nuevaChecada,
	    reporteActual: _reporteActual,
	    onExportarCSV: _exportarCSV,
	    onExportarExcel: _exportarExcel,
            onExportarPDF: _exportarPDF,
	    onExportarJSON: _exportarJSON,
	    onEditarChecada: _editarChecada,
	    onEliminarChecada: _eliminarChecada,
	    formatearFechaSimple: _formatearFechaSimple,
	    formatearFecha: _formatearFecha,
	  );
      case 4:
        return _buildMiSuscripcion();
      case 5:
        return _buildFacturas();
      default:
        return const SizedBox();
    }
  }

  Widget _buildKioskos(bool isDesktop) {
    final kioskosFiltrados = _kioskos.where((k) {
      final nombre = (k['nombre'] ?? '').toString().toLowerCase();
      return nombre.contains(_filtroKioskos.toLowerCase());
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kioskos',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: () => mostrarModalAltaKiosko(context, onGuardado: () => _cargarKioskos()),
                    icon: const Icon(Icons.add_circle),
                    label: const Text('Alta Directa'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () async {
                      try {
                        final response = await ApiService.limpiarInactivos();
                        await _cargarKioskos();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(response['mensaje']),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.cleaning_services),
                    label: const Text('Limpiar Inactivos'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: InputDecoration(
              labelText: 'Buscar kiosko por nombre...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (value) => setState(() => _filtroKioskos = value),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _cargandoKioskos
                ? const Center(child: CircularProgressIndicator())
                : kioskosFiltrados.isEmpty
                ? Center(
                    child: Text(
                      _kioskos.isEmpty
                          ? 'No hay kioskos registrados todavía.\nUsa "Alta Directa" para crear uno.'
                          : 'No se encontraron kioskos con ese nombre.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 16,
                      ),
                    ),
                  )
                : Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: ListView.separated(
                      itemCount: kioskosFiltrados.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final kiosko = kioskosFiltrados[index];
                        return ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF0F766E,
                              ).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.devices,
                              color: Color(0xFF0F766E),
                            ),
                          ),
                          title: Text(
                            kiosko['nombre'] ?? 'Kiosko sin nombre',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            '${kiosko['tipo']} - Device: ${kiosko['deviceId'] ?? 'N/A'}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isDesktop)
                                _chipEstado(
                                  kiosko['estadoLicencia'] ?? 'Desconocido',
                                ),
                              const SizedBox(width: 8),
                              if (kiosko['estadoLicencia'] == 'Pendiente' ||
                                  kiosko['estadoLicencia'] == 'Suspendido')
                                IconButton(
                                  icon: const Icon(
                                    Icons.vpn_key,
                                    color: Colors.purple,
                                  ),
                                  tooltip: 'Regenerar código',
                                  onPressed: () =>
                                      mostrarModalRegenerarCodigo(context, kiosko, onGuardado: () => _cargarKioskos()),
                                ),
                              IconButton(
                                icon: const Icon(
                                  Icons.edit,
                                  color: Colors.blue,
                                ),
                                tooltip: 'Editar',
                                onPressed: () =>
                                    mostrarModalEditarKiosko(context, kiosko, onGuardado: () => _cargarKioskos()),
                              ),
                              if (kiosko['estadoLicencia'] == 'Activa')
                                IconButton(
                                  icon: const Icon(
                                    Icons.block,
                                    color: Colors.orange,
                                  ),
                                  tooltip: 'Revocar',
                                  onPressed: () =>
                                      mostrarModalRevocarKiosko(context, kiosko['puntoLecturaId'], onGuardado: () => _cargarKioskos()),
                                ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_forever,
                                  color: Colors.red,
                                ),
                                tooltip: 'Eliminar',
                                onPressed: () =>
                                    _eliminarKiosko(kiosko['puntoLecturaId']),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiSuscripcion() {
    if (_suscripcionActual == null && !_cargandoSuscripcion) {
      _cargarSuscripcion();
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mi Suscripción',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          if (_cargandoSuscripcion)
            const Center(child: CircularProgressIndicator())
          else if (_suscripcionActual == null ||
              _suscripcionActual!['plan'] == null)
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                children: [
                  Icon(Icons.warning_amber, size: 64, color: Colors.orange),
                  SizedBox(height: 16),
                  Text(
                    'No tienes una suscripción activa.',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.verified, color: Colors.green, size: 32),
                      const SizedBox(width: 12),
                      Text(
                        _suscripcionActual!['plan']['nombre'] ?? 'Sin plan',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  _infoRow(
                    'Precio base',
                    '\$${_suscripcionActual!['plan']['precioBase']} MXN/mes',
                  ),
                  _infoRow(
                    'L­ímite de empleados',
                    '${_suscripcionActual!['plan']['limiteEmpleados']} empleados',
                  ),
                  _infoRow(
                    'Lí­mite de kioskos',
                    '${_suscripcionActual!['plan']['limiteKioskos']} kioskos',
                  ),
                  _infoRow('Estado', _suscripcionActual!['estado'] ?? 'Activa'),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.black54)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildFacturas() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Facturas',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              ElevatedButton.icon(
                onPressed: _cargandoFacturas ? null : _generarFacturaDelMes,
                icon: const Icon(Icons.receipt),
                label: const Text('Generar'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _cargandoFacturas
                ? const Center(child: CircularProgressIndicator())
                : _facturas.isEmpty
                ? const Center(
                    child: Text(
                      'No hay facturas generadas.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  )
                : Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: ListView.separated(
                      itemCount: _facturas.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final factura = _facturas[index];
                        final periodo = DateTime.parse(
                          factura['periodoInicio'],
                        );
                        final mesAnio =
                            '${periodo.month.toString().padLeft(2, '0')}/${periodo.year}';
                        return ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF0F766E,
                              ).withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.receipt,
                              color: Color(0xFF0F766E),
                            ),
                          ),
                          title: Text(
                            'Factura $mesAnio',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Total: \$${factura['total']}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _chipEstado(factura['estado'] ?? 'Emitida'),
                              PopupMenuButton<String>(
                                onSelected: (value) async {
                                  if (value == 'pagar') {
                                    await _marcarFacturaPagada(
                                      factura['facturaId'],
                                    );
                                  }
                                },
                                itemBuilder: (context) => [
                                  if (factura['estado'] == 'Emitida')
                                    const PopupMenuItem(
                                      value: 'pagar',
                                      child: Text('Marcar Pagada'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _chipEstado(String estado) {
    Color color;
    switch (estado) {
      case 'Activa':
      case 'Activo':
      case 'Pagada':
        color = Colors.green;
        break;
      case 'Emitida':
        color = Colors.blue;
        break;
      case 'Pendiente':
        color = Colors.orange;
        break;
      case 'Vencida':
      case 'Suspendido':
        color = Colors.red;
        break;
      default:
        color = Colors.grey;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        estado,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _formatearFecha(DateTime dt) {
    final local = dt.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _generarReporte() async {
    setState(() {
      _cargandoReporte = true;
      _reporteActual = null;
    });
    try {
      final reporte = await ApiService.obtenerReporteJornada(
        fechaInicio: _fechaInicio,
        fechaFin: _fechaFin.add(const Duration(days: 1)),
        cuentaId: _filtroEmpresa,
        vendedorId: _filtroVendedor,
        metodoUsado: _filtroMetodo,
      );
      if (!mounted) return;
      setState(() => _reporteActual = reporte);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _cargandoReporte = false);
    }
  }

  Future<void> _generarFacturaDelMes() async {
    setState(() => _cargandoFacturas = true);
    try {
      final factura = await ApiService.generarFactura();
      if (!mounted) return;
      setState(() {
        _facturas.insert(0, factura);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Factura generada: ${factura['folio'] ?? 'N/A'}'),
          backgroundColor: Colors.green.shade700,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _cargandoFacturas = false);
    }
  }

  Future<void> _exportarCSV() async {
    if (_reporteActual == null) return;
    final registros = _reporteActual!['registros'] as List;
    final buffer = StringBuffer();

    buffer.writeln(
      'Empleado,NumeroEmpleado,TipoChecada,Timestamp,Metodo,Latitud,Longitud,Hash',
    );

    for (final r in registros) {
      final empleado = (r['empleado'] as String? ?? '').replaceAll(',', ' ');
      final tipo = (r['tipoChecada'] as String? ?? '');
      final timestamp = (r['timestampServidor'] as String? ?? '');
      final metodo = (r['metodoUsado'] as String? ?? '');
      final latitud = r['latitud']?.toString() ?? '';
      final longitud = r['longitud']?.toString() ?? '';
      final hash = (r['hashRegistro'] as String? ?? '');
      final numero = (r['numeroEmpleado'] as String? ?? '');

      buffer.writeln(
        '$empleado,$numero,$tipo,$timestamp,$metodo,$latitud,$longitud,$hash',
      );
    }

    final ahora = DateTime.now();
    final nombreArchivo =
        'Reporte_STPS_${ahora.year}${ahora.month.toString().padLeft(2, '0')}${ahora.day.toString().padLeft(2, '0')}.csv';

    final bytes = Uint8List.fromList(utf8.encode(buffer.toString()));

    await FileSaver.instance.saveFile(
      name: nombreArchivo,
      bytes: bytes,
      fileExtension: 'csv',
      mimeType: MimeType.csv,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Reporte descargado: $nombreArchivo'),
          backgroundColor: Colors.green.shade700,
        ),
      );
    }
  }

  Future<void> _marcarFacturaPagada(String facturaId) async {
    try {
      await ApiService.marcarFacturaPagada(facturaId);
      //await _cargarFacturas();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Factura marcada como pagada'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _eliminarKiosko(String id) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar kiosko?'),
        content: const Text('Esta acción es permanente.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text(
              'Eliminar',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      try {
        await ApiService.eliminarKiosko(id);
        await _cargarKioskos();
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Kiosko eliminado')));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _eliminarEmpleado(String id) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar empleado?'),
        content: const Text('Esta acción es permanente.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text(
              'Eliminar',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      try {
        await ApiService.eliminarEmpleado(id);
        await _cargarEmpleados();
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Empleado eliminado')));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _exportarExcel() async {
    if (_reporteActual == null) return;
    final registros = _reporteActual!['registros'] as List;

    // 👇 Obtener el logo de la empresa (Base64) del contexto 👇
    String? logoBase64;
    try {
      final contexto = await ApiService.obtenerContexto();
      final empresaId = contexto['cuentaId'];
      if (empresaId != null && empresaId.isNotEmpty) {
        final empresas = await ApiService.listarEmpresasAdmin();
        final empresa = empresas.firstWhere((e) => e['cuentaId'] == empresaId, orElse: () => null);
        logoBase64 = empresa?['logotipoBase64'];
      }
    } catch (_) {}

    final buffer = StringBuffer();
    buffer.writeln('<html><head><meta charset="UTF-8"></head><body>');
    // 👇 Logo en el reporte 👇
    if (logoBase64 != null) {
      buffer.writeln('<img src="data:image/png;base64,$logoBase64" height="40" />');
    }
    buffer.writeln('<h2>Reporte STPS</h2>');
    buffer.writeln('<table border="1">');
    buffer.writeln('<tr>');
    buffer.writeln('<th>Fecha y Hora</th>'); // 👈 Ahora incluye hora
    buffer.writeln('<th>Empleado</th>');
    buffer.writeln('<th>Número</th>');
    buffer.writeln('<th>Tipo</th>');
    buffer.writeln('<th>Método</th>');
    buffer.writeln('<th>Latitud</th>');
    buffer.writeln('<th>Longitud</th>');
    buffer.writeln('<th>Hash</th>');
    buffer.writeln('</tr>');

    for (var r in registros) {
      final empleado = (r['empleado'] as String? ?? '');
      final numero = (r['numeroEmpleado'] as String? ?? '');
      final tipo = (r['tipoChecada'] as String? ?? '');
      // 👇 Formatear la fecha y hora bonita 👇
      String fechaHora = '-';
      if (r['timestampServidor'] != null) {
        try {
          final dt = DateTime.parse(r['timestampServidor'].toString()).toLocal();
          fechaHora = '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
        } catch (_) {}
      }
      final metodo = (r['metodoUsado'] as String? ?? '');
      final latitud = r['latitud']?.toString() ?? '';
      final longitud = r['longitud']?.toString() ?? '';
      final hash = (r['hashRegistro'] as String? ?? '');

      buffer.writeln('<tr>');
      buffer.writeln('<td>$fechaHora</td>');
      buffer.writeln('<td>$empleado</td>');
      buffer.writeln('<td>$numero</td>');
      buffer.writeln('<td>$tipo</td>');
      buffer.writeln('<td>$metodo</td>');
      buffer.writeln('<td>$latitud</td>');
      buffer.writeln('<td>$longitud</td>');
      buffer.writeln('<td>$hash</td>');
      buffer.writeln('</tr>');
    }

    buffer.writeln('</table></body></html>');

    final ahora = DateTime.now();
    final nombreArchivo =
        'Reporte_STPS_${ahora.year}${ahora.month.toString().padLeft(2, '0')}${ahora.day.toString().padLeft(2, '0')}';

    final bytes = Uint8List.fromList(utf8.encode(buffer.toString()));

    await FileSaver.instance.saveFile(
      name: nombreArchivo,
      bytes: bytes,
      fileExtension: 'xls',
      mimeType: MimeType.microsoftExcel,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Reporte Excel descargado: $nombreArchivo.xls'),
          backgroundColor: Colors.green.shade700,
        ),
      );
    }
  }

  Future<void> _exportarJSON() async {
    if (_reporteActual == null) return;
    final registros = _reporteActual!['registros'] as List? ?? [];
    
    final jsonData = jsonEncode({
      'fechaInicio': _reporteActual!['fechaInicio'],
      'fechaFin': _reporteActual!['fechaFin'],
      'totalRegistros': registros.length,
      'registros': registros.map((r) => {
        'fechaHora': r['timestampServidor'],
        'empleado': r['empleado'],
        'numeroEmpleado': r['numeroEmpleado'],
        'tipoChecada': r['tipoChecada'],
        'metodoUsado': r['metodoUsado'],
        'latitud': r['latitud'],
        'longitud': r['longitud'],
        'hashRegistro': r['hashRegistro'],
        'empresa': r['empresa'],
      }).toList(),
    });

    final bytes = Uint8List.fromList(utf8.encode(jsonData));
    await FileSaver.instance.saveFile(
      name: 'ReporteSTPS_${DateTime.now().toIso8601String().substring(0, 10)}',
      bytes: bytes,
      fileExtension: 'json',
      mimeType: MimeType.json,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('JSON descargado'), backgroundColor: Colors.green));
    }
  }

  Future<void> _exportarPDF() async {
    if (_reporteActual == null) return;

    try {
      final registros = _reporteActual!['registros'] as List? ?? [];

      // Cargar logo (opcional)
      pw.MemoryImage? logoImage;
      try {
        final logo = await rootBundle.load('assets/logo.png');
        logoImage = pw.MemoryImage(logo.buffer.asUint8List());
      } catch (_) {}

      // Cargar fuentes
      final fontData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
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
                      pw.Text('Reporte STPS', style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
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
          build: (pw.Context context) {
            // 1. Agrupar los registros por Empresa y Sucursal
            final Map<String, Map<String, List<dynamic>>> agrupado = {};
            for (var r in registros) {
              final empresa = r['empresa'] ?? 'Sin Empresa';
              final sucursal = r['sucursal'] ?? 'Sin Sucursal';
              
              agrupado.putIfAbsent(empresa, () => {});
              agrupado[empresa]!.putIfAbsent(sucursal, () => []);
              agrupado[empresa]![sucursal]!.add(r);
            }

            // 2. Construir la lista de widgets para el PDF
            final List<pw.Widget> contenido = [];
            
            agrupado.forEach((empresa, sucursales) {
              contenido.add(
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(vertical: 10),
                  child: pw.Text('EMPRESA: $empresa', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.teal)),
                )
              );

              sucursales.forEach((sucursal, listaRegistros) {
                contenido.add(
                  pw.Container(
                    padding: const pw.EdgeInsets.only(left: 15, top: 5, bottom: 5),
                    child: pw.Text('Sucursal: $sucursal', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
                  )
                );

                contenido.add(
                  pw.TableHelper.fromTextArray(
                    headers: ['Fecha', 'Empleado', 'Número', 'Tipo', 'Método'],
                    data: listaRegistros.map((r) => [
                      r['timestampServidor'] != null 
                          ? () {
                              final dt = DateTime.parse(r['timestampServidor'].toString()).toLocal();
                              return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                            }()
                          : '-',
                      r['empleado'] ?? '-',
                      r['numeroEmpleado'] ?? '-',
                      r['tipoChecada'] ?? '-',
                      r['metodoUsado'] ?? '-',
                    ]).toList(),
                    cellAlignment: pw.Alignment.centerLeft,
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 9),
                    headerDecoration: const pw.BoxDecoration(color: PdfColors.teal),
                    oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
                    cellStyle: const pw.TextStyle(fontSize: 8),
                    border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                  )
                );
                contenido.add(pw.SizedBox(height: 15)); // Espacio entre sucursales
              });
            });

            return [
              pw.Text('Reporte de Jornada (STPS)', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 10),
              pw.Text('Total de registros: ${registros.length}', style: pw.TextStyle(fontSize: 12)),
              pw.SizedBox(height: 20),
              ...contenido, // Agregar todo el contenido agrupado
            ];
          },
        ),
      );

      final bytes = await pdf.save();
      await FileSaver.instance.saveFile(
        name: 'ReporteSTPS_${DateTime.now().toIso8601String().substring(0, 10)}',
        bytes: Uint8List.fromList(bytes),
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PDF descargado'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al generar PDF: $e'), backgroundColor: Colors.red));
      }
    }
  }

  String _formatearFechaSimple(DateTime d) {
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  Future<void> _editarChecada(Map<String, dynamic> registro) async {
    final tipoController = TextEditingController(
      text: registro['tipoChecada'] ?? 'Entrada',
    );
    final motivoController = TextEditingController();

    // Parsear el timestamp actual
    DateTime? timestampSeleccionado;
    final timestampStr = registro['timestampServidor'] as String?;
    if (timestampStr != null) {
      try {
        timestampSeleccionado = DateTime.parse(timestampStr).toLocal();
      } catch (_) {
        timestampSeleccionado = DateTime.now();
      }
    }

    bool guardando = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Editar Checada'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Empleado: ${registro['empleado']} (${registro['numeroEmpleado']})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text('Empresa: ${registro['empresa'] ?? 'N/A'}'),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),

                // Tipo de checada
                DropdownButtonFormField<String>(
                  value: tipoController.text,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de checada',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Entrada', child: Text('Entrada')),
                    DropdownMenuItem(value: 'Salida', child: Text('Salida')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => tipoController.text = value);
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Fecha y hora del registro
                InkWell(
                  onTap: () async {
                    final fecha = await showDatePicker(
                      context: context,
                      initialDate: timestampSeleccionado ?? DateTime.now(),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (fecha == null) return;

                    if (!context.mounted) return;
                    final hora = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(
                        timestampSeleccionado ?? DateTime.now(),
                      ),
                    );
                    if (hora == null) return;

                    setDialogState(() {
                      timestampSeleccionado = DateTime(
                        fecha.year,
                        fecha.month,
                        fecha.day,
                        hora.hour,
                        hora.minute,
                      );
                    });
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Fecha y hora del registro',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      timestampSeleccionado != null
                          ? '${timestampSeleccionado!.day.toString().padLeft(2, '0')}/${timestampSeleccionado!.month.toString().padLeft(2, '0')}/${timestampSeleccionado!.year} ${timestampSeleccionado!.hour.toString().padLeft(2, '0')}:${timestampSeleccionado!.minute.toString().padLeft(2, '0')}'
                          : 'Sin fecha',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Motivo
                TextField(
                  controller: motivoController,
                  decoration: const InputDecoration(
                    labelText: 'Motivo de la corrección',
                    hintText: 'Ej. El empleado marcó entrada por error',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Nota: La corrección quedará registrada en la bitácora de auditoría.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: guardando ? null : () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: guardando
                  ? null
                  : () async {
                      setDialogState(() => guardando = true);
                      try {
                        // Convertir el timestamp a UTC (ISO 8601)
                        final timestampUtc = timestampSeleccionado
                            ?.toUtc()
                            .toIso8601String();

                        await ApiService.editarChecada(
                          registroId: registro['registroId'],
                          tipoChecada: tipoController.text,
                          timestampServidor: timestampUtc,
                          motivoCorreccion: motivoController.text.trim().isEmpty
                              ? null
                              : motivoController.text.trim(),
                        );
                        if (context.mounted) Navigator.pop(context);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Checada editada correctamente'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          _generarReporte();
                        }
                      } catch (e) {
                        setDialogState(() => guardando = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
              ),
              child: guardando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _eliminarChecada(Map<String, dynamic> registro) async {
    final motivoController = TextEditingController();

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Checada'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Estás seguro de eliminar esta checada?',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Empleado: ${registro['empleado']} (${registro['numeroEmpleado']})',
            ),
            Text('Tipo: ${registro['tipoChecada']}'),
            Text('Método: ${registro['metodoUsado']}'),
            const SizedBox(height: 16),
            TextField(
              controller: motivoController,
              decoration: const InputDecoration(
                labelText: 'Motivo de la eliminación',
                hintText: 'Ej. Checada duplicada por error',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            const Text(
              'Nota: La eliminación quedará registrada en la bitácora de auditorí­a.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    try {
      await ApiService.eliminarChecada(
        registroId: registro['registroId'],
        motivo: motivoController.text.trim().isEmpty
            ? null
            : motivoController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Checada eliminada correctamente'),
            backgroundColor: Colors.green,
          ),
        );
        _generarReporte();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _nuevaChecada() async {
    // Cargar lista de empleados (para el dropdown)
    List<dynamic> empleados = [];
    try {
      empleados = await ApiService.listarEmpleados();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error cargando empleados: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    if (empleados.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No hay empleados registrados. Crea uno primero.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    String? empleadoSeleccionado = empleados[0]['empleadoId'] as String?;
    String tipoChecada = 'Entrada';
    DateTime timestampSeleccionado = DateTime.now();
    final motivoController = TextEditingController();
    bool guardando = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nueva Checada Manual'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Crea una checada manualmente. Quedará registrada en la auditoría.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.black54,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 16),

                // Empleado
                DropdownButtonFormField<String>(
                  value: empleadoSeleccionado,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Empleado',
                    border: OutlineInputBorder(),
                  ),
                  items: empleados
                      .map(
                        (e) => DropdownMenuItem<String>(
                          value: e['empleadoId'] as String,
                          child: Text(
                            '${e['nombreCompleto']} (${e['numeroEmpleado']})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setDialogState(() => empleadoSeleccionado = value),
                ),
                const SizedBox(height: 16),

                // Tipo
                DropdownButtonFormField<String>(
                  value: tipoChecada,
                  decoration: const InputDecoration(
                    labelText: 'Tipo de checada',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Entrada', child: Text('Entrada')),
                    DropdownMenuItem(value: 'Salida', child: Text('Salida')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => tipoChecada = value);
                    }
                  },
                ),
                const SizedBox(height: 16),

                // Fecha y hora
                InkWell(
                  onTap: () async {
                    final fecha = await showDatePicker(
                      context: context,
                      initialDate: timestampSeleccionado,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (fecha == null) return;

                    if (!context.mounted) return;
                    final hora = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(
                        timestampSeleccionado,
                      ),
                    );
                    if (hora == null) return;

                    setDialogState(() {
                      timestampSeleccionado = DateTime(
                        fecha.year,
                        fecha.month,
                        fecha.day,
                        hora.hour,
                        hora.minute,
                      );
                    });
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Fecha y hora',
                      border: OutlineInputBorder(),
                      suffixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      '${timestampSeleccionado.day.toString().padLeft(2, '0')}/${timestampSeleccionado.month.toString().padLeft(2, '0')}/${timestampSeleccionado.year} ${timestampSeleccionado.hour.toString().padLeft(2, '0')}:${timestampSeleccionado.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Motivo
                TextField(
                  controller: motivoController,
                  decoration: const InputDecoration(
                    labelText: 'Motivo de la creación',
                    hintText: 'Ej. El empleado olvidó checar',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: guardando ? null : () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: guardando
                  ? null
                  : () async {
                      if (empleadoSeleccionado == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Selecciona un empleado'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      setDialogState(() => guardando = true);
                      try {
                        await ApiService.crearChecadaManual(
                          empleadoId: empleadoSeleccionado!,
                          tipoChecada: tipoChecada,
                          timestampServidor: timestampSeleccionado
                              .toUtc()
                              .toIso8601String(),
                          metodoUsado: 'Manual',
                          motivoCreacion: motivoController.text.trim().isEmpty
                              ? null
                              : motivoController.text.trim(),
                        );
                        if (context.mounted) Navigator.pop(context);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Checada creada correctamente'),
                              backgroundColor: Colors.green,
                            ),
                          );
                          _generarReporte();
                        }
                      } catch (e) {
                        setDialogState(() => guardando = false);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
              ),
              child: guardando
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text('Crear Checada'),
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarModalCambiarPassword() {
    final actualCtrl = TextEditingController();
    final nuevaCtrl = TextEditingController();
    final confirmarCtrl = TextEditingController();
    bool cargando = false;
    bool verActual = false;
    bool verNueva = false;
    bool verConfirmar = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Cambiar Contraseña'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: actualCtrl,
                obscureText: !verActual,
                decoration: InputDecoration(
                  labelText: 'Contraseña Actual',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(verActual ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setDialogState(() => verActual = !verActual),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nuevaCtrl,
                obscureText: !verNueva,
                decoration: InputDecoration(
                  labelText: 'Nueva Contraseña',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(verNueva ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setDialogState(() => verNueva = !verNueva),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: confirmarCtrl,
                obscureText: !verConfirmar,
                decoration: InputDecoration(
                  labelText: 'Confirmar Nueva Contraseña',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: Icon(verConfirmar ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setDialogState(() => verConfirmar = !verConfirmar),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: cargando
                  ? null
                  : () async {
                      if (actualCtrl.text.isEmpty || nuevaCtrl.text.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Llena todos los campos')));
                        return;
                      }
                      if (nuevaCtrl.text != confirmarCtrl.text) {
                        ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Las contraseñas nuevas no coinciden')));
                        return;
                      }
                      setDialogState(() => cargando = true);
                      try {
                        await ApiService.cambiarPassword(
                          passwordActual: actualCtrl.text,
                          passwordNueva: nuevaCtrl.text,
                        );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Contraseña actualizada correctamente'), backgroundColor: Colors.green),
                          );
                        }
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() => cargando = false);
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text('$e'), backgroundColor: Colors.red),
                          );
                        }
                      }
                    },
              child: cargando
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
