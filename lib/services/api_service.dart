import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'https://api.appcheck.com.mx',
  );

  static String? _token;

  static void setToken(String token) => _token = token;

  static Map<String, String> _headers({bool withAuth = false}) {
    final headers = {'Content-Type': 'application/json'};
    if (withAuth && _token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  // =====================================================
  // AUTH
  // =====================================================
  static Future<Map<String, dynamic>> login({required String email, required String password}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: _headers(),
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      _token = data['token'];
      
      // 👇 GUARDAR CONTEXTO EN SHAREDPREFERENCES 👇
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', _token!);
      
      final usuario = data['usuario'] as Map<String, dynamic>?;
      if (usuario != null) {
        await prefs.setString('usuario_nombre', usuario['nombre'] ?? '');
        await prefs.setString('usuario_email', usuario['email'] ?? '');
        await prefs.setString('usuario_rol', usuario['rol'] ?? '');
        await prefs.setString('cuenta_id', usuario['cuentaId'] ?? '');
        await prefs.setString('empresa', usuario['empresa'] ?? 'AppCheck');
        await prefs.setString('sucursal', usuario['sucursal'] ?? 'Todas');
        await prefs.setString('sucursal_id', usuario['sucursalId'] ?? '');
      }
      // 👆 FIN DE GUARDADO 👆

      return data;
    }
    throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al iniciar sesión');
  }

  // 👇 NUEVO: Recuperar contexto guardado 👇
  static Future<Map<String, String>> obtenerContexto() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'nombre': prefs.getString('usuario_nombre') ?? 'Usuario',
      'email': prefs.getString('usuario_email') ?? '', // 👈 Asegurar que se guarde el email
      'rol': prefs.getString('usuario_rol') ?? 'Invitado',
      'cuentaId': prefs.getString('cuenta_id') ?? '',
      'empresa': prefs.getString('empresa') ?? 'AppCheck',
      'sucursal': prefs.getString('sucursal') ?? 'Todas',
      'sucursalId': prefs.getString('sucursal_id') ?? '',
    };
  }

  // 👇 NUEVO: Cerrar sesión (limpiar prefs) 👇
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _token = null;
  }

  // =====================================================
  // KIOSKOS
  // =====================================================
  static Future<List<dynamic>> listarKioskos() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/kiosko'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      // Backend devuelve {value: [...], Count: N}
      if (data is Map && data['value'] is List) return data['value'];
      // O devuelve un array directo
      if (data is List) return data;
      return [];
    }
    throw Exception('Error al listar kioskos');
  }

  // =====================================================
  // EMPLEADOS
  // =====================================================
  static Future<List<dynamic>> listarEmpleados() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/employee'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      // Backend devuelve un array directo
      if (data is List) return data;
      // O devuelve {value: [...], Count: N}
      if (data is Map && data['value'] is List) return data['value'];
      return [];
    }
    throw Exception('Error al listar empleados');
  }

  static Future<Map<String, dynamic>> generarCodigoKiosko({required String nombre, required String tipo}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/kiosko/generar-codigo'),
      headers: _headers(withAuth: true),
      body: jsonEncode({'nombre': nombre, 'tipo': tipo}),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al generar código');
  }

  static Future<Map<String, dynamic>> altaDirectaKiosko({
    required String nombre,
    required String tipo,
    required String deviceId,
    String? sucursalId, // 👈 NUEVO
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/kiosko/alta-directa'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'nombre': nombre,
        'tipo': tipo,
        'deviceId': deviceId,
        if (sucursalId != null) 'sucursalId': sucursalId, // 👈 NUEVO
      }),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al dar de alta kiosko');
  }

  static Future<void> editarKiosko({
    required String id,
    required String nombre,
    required String tipo,
    String? sucursalId, // 👈 NUEVO
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/kiosko/$id'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'nombre': nombre,
        'tipo': tipo,
        if (sucursalId != null) 'sucursalId': sucursalId, // 👈 NUEVO
      }),
    );
    if (response.statusCode != 200) throw Exception('Error al editar kiosko');
  }

  static Future<void> revocarKiosko(String id) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/kiosko/revocar/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al revocar kiosko');
  }

  static Future<void> eliminarKiosko(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/kiosko/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar kiosko');
  }

  static Future<Map<String, dynamic>> regenerarCodigoKiosko(String id) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/kiosko/$id/regenerar-codigo'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al regenerar código');
  }

  static Future<Map<String, dynamic>> limpiarInactivos() async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/kiosko/limpiar-inactivos'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al limpiar inactivos');
  }

  static Future<Map<String, dynamic>> altaEmpleado({
    required String numeroEmpleado,
    required String nombreCompleto,
    required String pinRespaldo,
    required String metodoLectura,
    String? sucursalId,
    String? turnoId,
    String? areaId,
    String? puestoId,
    String? sexoId,
    String? curp,
    List<String> fotosBase64 = const [],
   }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/employee'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'numeroEmpleado': numeroEmpleado,
        'nombreCompleto': nombreCompleto,
        'pinRespaldo': pinRespaldo,
        'metodoLecturaPreferido': metodoLectura,
        if (fotosBase64 != null && fotosBase64.isNotEmpty) 'fotosBase64': fotosBase64, // 👈 Lista
        if (sucursalId != null) 'sucursalId': sucursalId,
        if (turnoId != null) 'turnoId': turnoId,
        'areaId': areaId,
        'puestoId': puestoId,
        'sexoId': sexoId,
      }),
    );
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception('Error al dar de alta: ${response.body}');
  }

  static Future<Map<String, dynamic>> editarEmpleado({
    required String id,
    required String numeroEmpleado,
    required String nombreCompleto,
    required String pinRespaldo,
    required String metodoLectura,
    required String estado,
    List<String>? fotosBase64,  // 👈 CAMBIO: Lista de fotos
    String? sucursalId,
    String? turnoId,
    String? areaId,
    String? puestoId,
    String? sexoId,
    String? curp,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/employee/$id'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'numeroEmpleado': numeroEmpleado,
        'nombreCompleto': nombreCompleto,
        'pinRespaldo': pinRespaldo,
        'metodoLecturaPreferido': metodoLectura,
        'estado': estado,
        if (fotosBase64 != null && fotosBase64.isNotEmpty) 'fotosBase64': fotosBase64, // 👈 Lista
        if (sucursalId != null) 'sucursalId': sucursalId,
        if (turnoId != null) 'turnoId': turnoId,
        'areaId': areaId,
        'puestoId': puestoId,
        'sexoId': sexoId,
	'curp': curp,
      }),
    );
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception('Error al editar: ${response.body}');
  }

  static Future<void> eliminarEmpresa(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/empresa/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) {
      throw Exception('Error al eliminar empresa: ${response.body}');
    }
  }

  static Future<void> eliminarEmpleado(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/employee/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar empleado');
  }

  // =====================================================
  // REPORTES (con filtros)
  // =====================================================
  static Future<Map<String, dynamic>> obtenerReporteJornada({
    required DateTime fechaInicio,
    required DateTime fechaFin,
    String? cuentaId,
    String? vendedorId,
    String? metodoUsado,
    String? empleadoId,
  }) async {
    final queryParams = {
      'fechaInicio': fechaInicio.toIso8601String(),
      'fechaFin': fechaFin.toIso8601String(),
      if (cuentaId != null) 'cuentaId': cuentaId,
      if (vendedorId != null) 'vendedorId': vendedorId,
      if (metodoUsado != null) 'metodoUsado': metodoUsado,
      if (empleadoId != null) 'empleadoId': empleadoId,
    };
    final uri = Uri.parse('$baseUrl/api/checada/reporte').replace(queryParameters: queryParams);
    final response = await http.get(uri, headers: _headers(withAuth: true));
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return (data is Map<String, dynamic>) ? data : {'registros': [], 'totalRegistros': 0};
    }
    throw Exception('Error al obtener reporte');
  }

  // =====================================================
  // FILTROS (empresas y vendedores)
  // =====================================================
  static Future<List<dynamic>> listarEmpresas() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/empresas'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return (data is List) ? data : [];
    }
    return [];
  }

  static Future<List<dynamic>> listarVendedores() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/admin/vendedores'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return (data is List) ? data : [];
    }
    return [];
  }

  // =====================================================
  // FACTURACIÓN
  // =====================================================
  static Future<List<dynamic>> listarPlanes() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/facturacion/planes'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return (data is List) ? data : [];
    }
    throw Exception('Error al listar planes');
  }

  static Future<Map<String, dynamic>> miSuscripcion() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/facturacion/mi-suscripcion'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return (data is Map<String, dynamic>) ? data : {};
    }
    throw Exception('Error al obtener suscripción');
  }

  static Future<Map<String, dynamic>> asignarPlan({required String cuentaId, required String planId}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/facturacion/asignar-plan'),
      headers: _headers(withAuth: true),
      body: jsonEncode({'cuentaId': cuentaId, 'planId': planId}),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al asignar plan');
  }

  static Future<List<dynamic>> listarFacturas() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/facturacion/facturas'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return (data is List) ? data : [];
    }
    throw Exception('Error al listar facturas');
  }

  static Future<Map<String, dynamic>> generarFactura() async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/facturacion/facturas/generar'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al generar factura');
  }

  static Future<void> marcarFacturaPagada(String facturaId) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/facturacion/facturas/$facturaId/pagar'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al marcar factura como pagada');
  }

  static Future<Map<String, dynamic>> editarChecada({
    required String registroId,
    required String tipoChecada,
    String? timestampServidor,
    String? motivoCorreccion,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/checada/$registroId'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'tipoChecada': tipoChecada,
        if (timestampServidor != null) 'timestampServidor': timestampServidor,
        'motivoCorreccion': motivoCorreccion,
      }),
    );
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception(jsonDecode(response.body)['mensaje'] ?? 'Error al editar checada');
  }

  // =====================================================
  // DASHBOARD (KPIs + gráficos)
  // =====================================================
  static Future<Map<String, dynamic>> obtenerDashboard({
    DateTime? fechaInicio,
    DateTime? fechaFin,
  }) async {
    final queryParams = {
      if (fechaInicio != null) 'fechaInicio': fechaInicio.toIso8601String(),
      if (fechaFin != null) 'fechaFin': fechaFin.toIso8601String(),
    };
    final uri = Uri.parse('$baseUrl/api/analytics/dashboard').replace(queryParameters: queryParams);
    final response = await http.get(uri, headers: _headers(withAuth: true));
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception('Error al obtener dashboard');
  }

  // =====================================================
  // ELIMINAR CHECADA (solo RH)
  // =====================================================
  static Future<Map<String, dynamic>> eliminarChecada({
    required String registroId,
    String? motivo,
  }) async {
    final queryParams = {
      if (motivo != null) 'motivo': motivo,
    };
    final uri = Uri.parse('$baseUrl/api/checada/$registroId').replace(queryParameters: queryParams);
    final response = await http.delete(uri, headers: _headers(withAuth: true));
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception(jsonDecode(response.body)['mensaje'] ?? 'Error al eliminar checada');
  }

  // =====================================================
  // CREAR CHECADA MANUAL (solo RH)
  // =====================================================
  static Future<Map<String, dynamic>> crearChecadaManual({
    required String empleadoId,
    required String tipoChecada,
    required String timestampServidor,
    String? metodoUsado,
    String? motivoCreacion,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/checada/manual'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'empleadoId': empleadoId,
        'tipoChecada': tipoChecada,
        'timestampServidor': timestampServidor,
        if (metodoUsado != null) 'metodoUsado': metodoUsado,
        if (motivoCreacion != null) 'motivoCreacion': motivoCreacion,
      }),
    );
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception(jsonDecode(response.body)['mensaje'] ?? 'Error al crear checada');
  }

  // =====================================================
  // SUCURSALES
  // =====================================================
  static Future<List<dynamic>> listarSucursales({String? cuentaId}) async {
    final uri = Uri.parse('$baseUrl/api/Sucursal').replace(
      queryParameters: cuentaId != null ? {'cuentaId': cuentaId} : null,
    );
    final response = await http.get(uri, headers: _headers(withAuth: true));
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is List) return data;
      if (data is Map) return [data];
      return [];
    }
    throw Exception('Error al cargar sucursales');
  }

  // =====================================================
  // TURNOS
  // =====================================================
  static Future<List<dynamic>> listarTurnos() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/Turno'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data is List) return data;
      if (data is Map) return [data];
      return [];
    }
    throw Exception('Error al cargar turnos');
  }

  static Future<void> crearTurno({
    required String nombre,
    required String colorHex,
    required int numeroChecadas, // 👈 NUEVO
    required List<Map<String, dynamic>> detalles,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/Turno'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'nombre': nombre,
        'colorHex': colorHex,
        'numeroChecadas': numeroChecadas, // 👈 NUEVO
        'detalles': detalles,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Error al crear turno: ${response.body}');
    }
  }

  static Future<void> asignarTurno({
    required String empleadoId,
    required String turnoId,
    required String fechaInicio,
    String? fechaFin,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/Turno/asignar'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'empleadoId': empleadoId,
        'turnoId': turnoId,
        'fechaInicio': fechaInicio,
        'fechaFin': fechaFin,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception('Error al asignar turno: ${response.body}');
    }
  }

  static Future<void> eliminarSucursal(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/Sucursal/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al eliminar sucursal');
    }
  }

  // =====================================================
  // EDITAR Y ELIMINAR TURNOS
  // =====================================================
  static Future<void> editarTurno({
    required String id,
    required String nombre,
    required String colorHex,
    required int numeroChecadas, // 👈 NUEVO
    required List<Map<String, dynamic>> detalles,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/Turno/$id'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'nombre': nombre,
        'colorHex': colorHex,
        'numeroChecadas': numeroChecadas, // 👈 NUEVO
        'detalles': detalles,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al editar turno');
    }
  }

  static Future<void> eliminarTurno(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/Turno/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al eliminar turno');
    }
  }

  // =====================================================
  // ASISTENCIA DIARIA
  // =====================================================
  static Future<Map<String, dynamic>> obtenerAsistenciaPorPeriodo({
    DateTime? fechaInicio,
    DateTime? fechaFin,
    String? cuentaId,
    String? sucursalId,
    String? empleadoId,
  }) async {
    final queryParams = {
      if (fechaInicio != null) 'fechaInicio': fechaInicio.toIso8601String().split('T')[0],
      if (fechaFin != null) 'fechaFin': fechaFin.toIso8601String().split('T')[0],
      if (cuentaId != null) 'cuentaId': cuentaId,
      if (sucursalId != null) 'sucursalId': sucursalId,
      if (empleadoId != null) 'empleadoId': empleadoId,
    };
    final uri = Uri.parse('$baseUrl/api/analytics/asistencia').replace(queryParameters: queryParams);
    final response = await http.get(uri, headers: _headers(withAuth: true));
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception('Error al obtener asistencia');
  }

  static Future<Map<String, dynamic>> obtenerReporteHorasExtra({
    DateTime? fechaInicio,
    DateTime? fechaFin,
    String? cuentaId,
    String? sucursalId,
    String? empleadoId,
  }) async {
    final queryParams = {
      if (fechaInicio != null) 'fechaInicio': fechaInicio.toIso8601String().split('T')[0],
      if (fechaFin != null) 'fechaFin': fechaFin.toIso8601String().split('T')[0],
      if (cuentaId != null) 'cuentaId': cuentaId,
      if (sucursalId != null) 'sucursalId': sucursalId,
      if (empleadoId != null) 'empleadoId': empleadoId,
    };
    final uri = Uri.parse('$baseUrl/api/analytics/horas-extra').replace(queryParameters: queryParams);
    final response = await http.get(uri, headers: _headers(withAuth: true));
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw Exception('Error al obtener reporte de horas extra');
  }

  

  static Future<Map<String, dynamic>> obtenerReporteRetardos({
    DateTime? fechaInicio, DateTime? fechaFin, String? cuentaId, String? sucursalId, String? empleadoId,
  }) async {
    final queryParams = {
      if (fechaInicio != null) 'fechaInicio': fechaInicio.toIso8601String().split('T')[0],
      if (fechaFin != null) 'fechaFin': fechaFin.toIso8601String().split('T')[0],
      if (cuentaId != null) 'cuentaId': cuentaId,
      if (sucursalId != null) 'sucursalId': sucursalId,
      if (empleadoId != null) 'empleadoId': empleadoId,
    };
    final uri = Uri.parse('$baseUrl/api/analytics/retardos').replace(queryParameters: queryParams);
    final response = await http.get(uri, headers: _headers(withAuth: true));
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al obtener reporte de retardos');
  }

  static Future<Map<String, dynamic>> obtenerReporteAusencias({
    DateTime? fechaInicio, DateTime? fechaFin, String? cuentaId, String? sucursalId, String? empleadoId,
  }) async {
    final queryParams = {
      if (fechaInicio != null) 'fechaInicio': fechaInicio.toIso8601String().split('T')[0],
      if (fechaFin != null) 'fechaFin': fechaFin.toIso8601String().split('T')[0],
      if (cuentaId != null) 'cuentaId': cuentaId,
      if (sucursalId != null) 'sucursalId': sucursalId,
      if (empleadoId != null) 'empleadoId': empleadoId,
    };
    final uri = Uri.parse('$baseUrl/api/analytics/ausencias').replace(queryParameters: queryParams);
    final response = await http.get(uri, headers: _headers(withAuth: true));
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al obtener reporte de ausencias');
  }

  // =====================================================
  // EMPRESAS
  // =====================================================
  static Future<List<dynamic>> listarEmpresasAdmin() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/empresa'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return (data is List) ? data : [];
    }
    throw Exception('Error al listar empresas');
  }

  // =====================================================
  // DÍAS FERIADOS
  // =====================================================
  static Future<List<dynamic>> listarDiasFeriados() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/diaferiado'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return (data is List) ? data : [];
    }
    throw Exception('Error al listar días feriados');
  }

  static Future<void> crearDiaFeriado({
    required DateTime fecha,
    required String descripcion,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/diaferiado'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'fecha': fecha.toIso8601String(),
        'descripcion': descripcion,
      }),
    );
    if (response.statusCode != 200) throw Exception('Error al crear día feriado');
  }

  static Future<void> eliminarDiaFeriado(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/diaferiado/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar día feriado');
  }

  // =====================================================
  // CATÁLOGOS: ÁREAS
  // =====================================================
  static Future<List<dynamic>> listarAreas() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/area'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al listar áreas');
  }

  static Future<void> crearArea(String nombre) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/area'),
      headers: _headers(withAuth: true),
      body: jsonEncode({'nombre': nombre}),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al crear área');
    }
  }

  static Future<void> editarArea(String id, String nombre) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/area/$id'),
      headers: _headers(withAuth: true),
      body: jsonEncode({'nombre': nombre}),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al editar área');
    }
  }

  static Future<void> eliminarArea(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/area/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar área');
  }

  // =====================================================
  // CATÁLOGOS: PUESTOS
  // =====================================================
  static Future<List<dynamic>> listarPuestos() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/puesto'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al listar puestos');
  }

  static Future<void> crearPuesto(String nombre) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/puesto'),
      headers: _headers(withAuth: true),
      body: jsonEncode({'nombre': nombre}),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al crear puesto');
    }
  }

  static Future<void> editarPuesto(String id, String nombre) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/puesto/$id'),
      headers: _headers(withAuth: true),
      body: jsonEncode({'nombre': nombre}),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al editar puesto');
    }
  }

  static Future<void> eliminarPuesto(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/puesto/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar puesto');
  }

  // =====================================================
  // CATÁLOGOS: SEXOS (solo lectura)
  // =====================================================
  static Future<List<dynamic>> listarSexos() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/sexo'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al listar sexos');
  }

  // =====================================================
  // CATÁLOGOS: FALTAS JUSTIFICADAS
  // =====================================================
  static Future<List<dynamic>> listarFaltasJustificadas() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/faltajustificada'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al listar faltas justificadas');
  }

  static Future<void> crearFaltaJustificada(String nombre) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/faltajustificada'),
      headers: _headers(withAuth: true),
      body: jsonEncode({'nombre': nombre}),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al crear falta');
    }
  }

  static Future<void> eliminarFaltaJustificada(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/faltajustificada/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar falta');
  }

  // =====================================================
  // VACACIONES
  // =====================================================
  static Future<List<dynamic>> listarVacaciones(String empleadoId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/vacacion/empleado/$empleadoId'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al listar vacaciones');
  }

  static Future<void> crearVacacion({
    required String empleadoId,
    required DateTime fechaInicio,
    required DateTime fechaFin,
    String? estatus,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/vacacion'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'empleadoId': empleadoId,
        'fechaInicio': fechaInicio.toUtc().toIso8601String(),
        'fechaFin': fechaFin.toUtc().toIso8601String(),
        'estatus': estatus ?? 'Aprobado',
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al crear vacación');
    }
  }

  static Future<void> eliminarVacacion(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/vacacion/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar vacación');
  }

  // =====================================================
  // INCIDENCIAS
  // =====================================================
  static Future<List<dynamic>> listarIncidencias(String empleadoId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/incidencia/empleado/$empleadoId'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al listar incidencias');
  }

  static Future<void> crearIncidencia({
    required String empleadoId,
    required DateTime fecha,
    String? faltaJustificadaId,
    String? comentarios,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/incidencia'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'empleadoId': empleadoId,
        'fecha': fecha.toUtc().toIso8601String(),
        'faltaJustificadaId': faltaJustificadaId,
        'comentarios': comentarios,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al crear incidencia');
    }
  }

  static Future<void> eliminarIncidencia(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/incidencia/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar incidencia');
  }

  // =====================================================
  // GENERADOR DE CHECADAS (SIMULACIÓN)
  // =====================================================
  static Future<Map<String, dynamic>> generarChecadas({
    required DateTime fechaInicio,
    required DateTime fechaFin,
    String? cuentaId,
    String? sucursalId,
    List<String>? empleadoIds,
    bool generarRetardos = false,
    bool generarFaltas = false,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/generador/generar-checadas'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'fechaInicio': fechaInicio.toIso8601String(),
        'fechaFin': fechaFin.toIso8601String(),
        if (cuentaId != null) 'cuentaId': cuentaId,
        if (sucursalId != null) 'sucursalId': sucursalId,
        if (empleadoIds != null && empleadoIds.isNotEmpty) 'empleadoIds': empleadoIds,
        'generarRetardos': generarRetardos,
        'generarFaltas': generarFaltas,
      }),
    );
    if (response.statusCode == 200) {
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    final error = jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception(error['mensaje'] ?? 'Error al generar checadas');
  }

  // =====================================================
  // USUARIOS
  // =====================================================
  static Future<List<dynamic>> listarUsuarios() async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/usuario'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al listar usuarios');
  }

  static Future<void> crearUsuario({
    required String nombre,
    required String email,
    required String password,
    required String rol,
    String? sucursalId,
    String? cuentaId, // 👈 NUEVO
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/usuario'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'nombre': nombre,
        'email': email,
        'password': password,
        'rol': rol,
        if (sucursalId != null) 'sucursalId': sucursalId,
        if (cuentaId != null) 'cuentaId': cuentaId, // 👈 NUEVO
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al crear usuario');
    }
  }

  static Future<void> cambiarEstadoUsuario(String id) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/usuario/$id/estado'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al cambiar estado');
  }

  // =====================================================
  // SUCURSALES (ACTUALIZADO CON DATOS FISCALES)
  // =====================================================
  static Future<void> crearSucursal({
    required String nombre,
    String? direccion,
    double? latitud,
    double? longitud,
    int? radioMetros,
    String? cuentaId,
    bool usaDatosFiscalesDeEmpresa = true,
    String? rfc,
    String? razonSocial,
    String? regimenFiscal,
    String? codigoPostalFiscal,
    String? direccionFiscal,
    String? correoFacturacion,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/sucursal'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'nombre': nombre,
        'direccion': direccion,
        'latitud': latitud,
        'longitud': longitud,
        'radioMetros': radioMetros ?? 100,
        'cuentaId': cuentaId,
        'usaDatosFiscalesDeEmpresa': usaDatosFiscalesDeEmpresa,
        'rfc': rfc,
        'razonSocial': razonSocial,
        'regimenFiscal': regimenFiscal,
        'codigoPostalFiscal': codigoPostalFiscal,
        'direccionFiscal': direccionFiscal,
        'correoFacturacion': correoFacturacion,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al crear sucursal');
    }
  }

  static Future<void> editarSucursal({
    required String id,
    required String nombre,
    String? direccion,
    double? latitud,
    double? longitud,
    int? radioMetros,
    String? cuentaId,
    bool usaDatosFiscalesDeEmpresa = true,
    String? rfc,
    String? razonSocial,
    String? regimenFiscal,
    String? codigoPostalFiscal,
    String? direccionFiscal,
    String? correoFacturacion,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/sucursal/$id'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'nombre': nombre,
        'direccion': direccion,
        'latitud': latitud,
        'longitud': longitud,
        'radioMetros': radioMetros ?? 100,
        'cuentaId': cuentaId,
        'usaDatosFiscalesDeEmpresa': usaDatosFiscalesDeEmpresa,
        'rfc': rfc,
        'razonSocial': razonSocial,
        'regimenFiscal': regimenFiscal,
        'codigoPostalFiscal': codigoPostalFiscal,
        'direccionFiscal': direccionFiscal,
        'correoFacturacion': correoFacturacion,
      }),
    );
    if (response.statusCode != 200) {
      throw Exception(jsonDecode(utf8.decode(response.bodyBytes))['mensaje'] ?? 'Error al editar sucursal');
    }
  }

  // =====================================================
  // FINANZAS Y CONCEPTOS
  // =====================================================
  static Future<List<dynamic>> listarConceptos() async {
    final response = await http.get(Uri.parse('$baseUrl/api/concepto'), headers: _headers(withAuth: true));
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al listar conceptos');
  }

  static Future<void> crearConcepto({required String nombre, String? descripcion, required double precio, bool esRecurrente = true}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/concepto'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'nombre': nombre,
        'descripcion': descripcion,
        'precioUnitario': precio,
        'esRecurrente': esRecurrente,
        // No enviamos cuentaId para que el backend lo asigne (global o de la empresa según el rol)
      }),
    );
    if (response.statusCode != 200) {
      // 👇 Esto nos mostrará el error exacto del backend en el SnackBar
      final error = jsonDecode(utf8.decode(response.bodyBytes));
      throw Exception(error['mensaje'] ?? 'Error al crear concepto');
    }
  }

  static Future<Map<String, dynamic>> obtenerSuscripcion(String cuentaId, {String? sucursalId}) async {
    final uri = Uri.parse('$baseUrl/api/finanzas/suscripcion/$cuentaId')
        .replace(queryParameters: sucursalId != null ? {'sucursalId': sucursalId} : null);
    final response = await http.get(uri, headers: _headers(withAuth: true));
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('No se encontró suscripción activa');
  }

  static Future<List<dynamic>> listarPagos(String cuentaId) async {
    final response = await http.get(Uri.parse('$baseUrl/api/finanzas/pagos/$cuentaId'), headers: _headers(withAuth: true));
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al listar pagos');
  }

  static Future<void> registrarPago({
    required String cuentaId,
    String? sucursalId,
    required double monto,
    required String metodo,
    String? referencia,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/finanzas/pago'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'cuentaId': cuentaId,
        if (sucursalId != null) 'sucursalId': sucursalId,
        'monto': monto,
        'metodoPago': metodo,
        'referencia': referencia,
      }),
    );
    if (response.statusCode != 200) throw Exception('Error al registrar pago');
  }

  static Future<Map<String, dynamic>> obtenerFeatures(String cuentaId) async {
    final response = await http.get(Uri.parse('$baseUrl/api/finanzas/features/$cuentaId'), headers: _headers(withAuth: true));
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al obtener features');
  }

  // =====================================================
  // EMPRESAS (CON DATOS FISCALES)
  // =====================================================
  static Future<void> crearEmpresa({
    required String nombreComercial,
    String? rfc,
    required String tipoCuenta,
    String? vendedorId,
    String? razonSocial,
    String? regimenFiscal,
    String? codigoPostalFiscal,
    String? direccionFiscal,
    String? correoFacturacion,
    bool facturacionPorSucursal = false,
    String? registroPatronal,
    String? logotipoBase64,
    double? credencialAltoCm,
    double? credencialAnchoCm,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/empresa'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'nombreComercial': nombreComercial,
        'rfc': rfc,
        'tipoCuenta': tipoCuenta,
        'vendedorId': vendedorId,
        'razonSocial': razonSocial,
        'regimenFiscal': regimenFiscal,
        'codigoPostalFiscal': codigoPostalFiscal,
        'direccionFiscal': direccionFiscal,
        'correoFacturacion': correoFacturacion,
        'facturacionPorSucursal': facturacionPorSucursal,
        'registroPatronal': registroPatronal,
        'logotipoBase64': logotipoBase64,
        'credencialAltoCm': credencialAltoCm,
        'credencialAnchoCm': credencialAnchoCm,
      }),
    );
    if (response.statusCode != 200) throw Exception('Error al crear empresa');
  }

  static Future<void> editarEmpresa({
    required String id,
    required String nombreComercial,
    String? rfc,
    required String tipoCuenta,
    String? vendedorId,
    String? razonSocial,
    String? regimenFiscal,
    String? codigoPostalFiscal,
    String? direccionFiscal,
    String? correoFacturacion,
    bool facturacionPorSucursal = false,
    String? registroPatronal,
    String? logotipoBase64,
    double? credencialAltoCm,
    double? credencialAnchoCm,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/empresa/$id'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'nombreComercial': nombreComercial,
        'rfc': rfc,
        'tipoCuenta': tipoCuenta,
        'vendedorId': vendedorId,
        'razonSocial': razonSocial,
        'regimenFiscal': regimenFiscal,
        'codigoPostalFiscal': codigoPostalFiscal,
        'direccionFiscal': direccionFiscal,
        'correoFacturacion': correoFacturacion,
        'facturacionPorSucursal': facturacionPorSucursal,
        'registroPatronal': registroPatronal,
        'logotipoBase64': logotipoBase64,
        'credencialAltoCm': credencialAltoCm,
        'credencialAnchoCm': credencialAnchoCm,
      }),
    );
    if (response.statusCode != 200) throw Exception('Error al editar empresa');
  }

  // =====================================================
  // CORTE Y FACTURACIÓN
  // =====================================================
  static Future<Map<String, dynamic>> generarCorte(String periodo) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/facturacion/corte'),
      headers: _headers(withAuth: true),
      body: jsonEncode({'periodo': periodo}),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al generar corte');
  }

  static Future<List<dynamic>> listarCargos({String? periodo}) async {
    final uri = Uri.parse('$baseUrl/api/facturacion/cargos${periodo != null ? '?periodo=$periodo' : ''}');
    final response = await http.get(uri, headers: _headers(withAuth: true));
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al listar cargos');
  }

  // =====================================================
  // USUARIOS (EDITAR Y ELIMINAR)
  // =====================================================
  static Future<void> editarUsuario({
    required String id,
    required String nombre,
    required String email,
    String? password,
    required String rol,
    String? sucursalId,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/usuario/$id'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'nombre': nombre,
        'email': email,
        if (password != null && password.isNotEmpty) 'password': password,
        'rol': rol,
        if (sucursalId != null) 'sucursalId': sucursalId,
      }),
    );
    if (response.statusCode != 200) throw Exception('Error al editar usuario');
  }

  static Future<void> eliminarUsuario(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/usuario/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar usuario');
  }

  // =====================================================
  // CONCEPTOS (EDITAR Y ELIMINAR)
  // =====================================================
  static Future<void> editarConcepto({required String id, required String nombre, String? descripcion, required double precio, bool esRecurrente = true}) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/concepto/$id'),
      headers: _headers(withAuth: true),
      body: jsonEncode({'nombre': nombre, 'descripcion': descripcion, 'precioUnitario': precio, 'esRecurrente': esRecurrente}),
    );
    if (response.statusCode != 200) throw Exception('Error al editar concepto');
  }

  static Future<void> eliminarConcepto(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/concepto/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar concepto');
  }

  // =====================================================
  // PAGOS (EDITAR Y ELIMINAR)
  // =====================================================
  static Future<void> editarPago({required String id, required double monto, required String metodo, String? referencia}) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/finanzas/pago/$id'),
      headers: _headers(withAuth: true),
      body: jsonEncode({'monto': monto, 'metodoPago': metodo, 'referencia': referencia}),
    );
    if (response.statusCode != 200) throw Exception('Error al editar pago');
  }

  static Future<void> eliminarPago(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/finanzas/pago/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar pago');
  }

  // =====================================================
  // SUSCRIPCIONES (ARMAR)
  // =====================================================
  static Future<void> crearSuscripcion({
    required String cuentaId,
    required String sucursalId,
    required String planId,
    required int limiteEmpleados,
    required bool tieneSimulador,
    required List<Map<String, dynamic>> detalles,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/finanzas/suscripcion'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'cuentaId': cuentaId,
        'sucursalId': sucursalId,
        'planId': planId,
        'limiteEmpleados': limiteEmpleados,
        'tieneSimulador': tieneSimulador,
        'detalles': detalles,
      }),
    );
    if (response.statusCode != 200) throw Exception('Error al crear suscripción');
  }

  static Future<void> cambiarPassword({
    required String passwordActual,
    required String passwordNueva,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/usuario/cambiar-password'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'passwordActual': passwordActual,
        'passwordNueva': passwordNueva,
      }),
    );
    if (response.statusCode != 200) {
      final error = jsonDecode(utf8.decode(response.bodyBytes));
      throw Exception(error['mensaje'] ?? 'Error al cambiar contraseña');
    }
  }

  // =====================================================
  // SUSCRIPCIONES (EDITAR Y ELIMINAR)
  // =====================================================
  static Future<void> editarSuscripcion({
    required String id,
    required String cuentaId,
    required String sucursalId,
    required String planId,
    required int limiteEmpleados,
    required bool tieneSimulador,
    required List<Map<String, dynamic>> detalles,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/api/finanzas/suscripcion/$id'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'cuentaId': cuentaId,
        'sucursalId': sucursalId,
        'planId': planId,
        'limiteEmpleados': limiteEmpleados,
        'tieneSimulador': tieneSimulador,
        'detalles': detalles,
      }),
    );
    if (response.statusCode != 200) {
      final error = jsonDecode(utf8.decode(response.bodyBytes));
      throw Exception(error['mensaje'] ?? 'Error al editar suscripción');
    }
  }

  static Future<void> eliminarSuscripcion(String id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/api/finanzas/suscripcion/$id'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode != 200) throw Exception('Error al eliminar suscripción');
  }

  static Future<Map<String, dynamic>> obtenerDatosCredencial(String empleadoId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/api/credencial/$empleadoId'),
      headers: _headers(withAuth: true),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception('Error al obtener datos de credencial');
  }

  // =====================================================
  // IMPORTAR CHECADAS (ZTECO)
  // =====================================================
  static Future<Map<String, dynamic>> importarChecadas({
    required String archivoBase64,
    required String nombreArchivo,
    required String columnaNumeroEmpleado,
    required String columnaTimestamp,
    String? columnaTipoChecada,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/importacion/checadas'),
      headers: _headers(withAuth: true),
      body: jsonEncode({
        'archivoBase64': archivoBase64,
        'nombreArchivo': nombreArchivo,
        'columnaNumeroEmpleado': columnaNumeroEmpleado,
        'columnaTimestamp': columnaTimestamp,
        'columnaTipoChecada': columnaTipoChecada,
      }),
    );
    if (response.statusCode == 200) return jsonDecode(utf8.decode(response.bodyBytes));
    final error = jsonDecode(utf8.decode(response.bodyBytes));
    throw Exception(error['mensaje'] ?? 'Error al importar checadas');
  }

  static Future<List<dynamic>> obtenerColumnasExcel(String archivoBase64) async {
    final uri = Uri.parse('$baseUrl/api/importacion/columnas').replace(
      queryParameters: {'archivoBase64': archivoBase64},
    );
    final response = await http.get(uri, headers: _headers(withAuth: true));
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return data['columnas'] ?? [];
    }
    throw Exception('Error al obtener columnas del Excel');
  }
}
