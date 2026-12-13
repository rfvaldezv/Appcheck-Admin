import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/api_service.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 👇 RESTAURAR SESIÓN AUTOMÁTICAMENTE 👇
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');
  final rol = prefs.getString('usuario_rol');
  final nombre = prefs.getString('usuario_nombre');
  final cuentaId = prefs.getString('cuenta_id');
  final empresa = prefs.getString('empresa');
  final sucursal = prefs.getString('sucursal');
  final sucursalId = prefs.getString('sucursal_id');

  if (token != null && token.isNotEmpty) {
    ApiService.setToken(token);
  }

  runApp(AppCheckAdminApp(
    token: token,
    usuario: token != null ? {
      'nombre': nombre ?? 'Usuario',
      'rol': rol ?? 'Invitado',
      'cuentaId': cuentaId ?? '',
      'empresa': empresa ?? 'AppCheck',
      'sucursal': sucursal ?? 'Todas',
      'sucursalId': sucursalId ?? '',
    } : null,
  ));
}

class AppCheckAdminApp extends StatelessWidget {
  final String? token;
  final Map<String, dynamic>? usuario;

  const AppCheckAdminApp({super.key, this.token, this.usuario});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AppCheck Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFF0F766E),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'MX'),
        Locale('es'),
        Locale('en'),
      ],
      locale: const Locale('es', 'MX'),
      home: token != null && usuario != null
          ? DashboardScreen(usuario: usuario!) // Si hay token, ir directo al Dashboard
          : const LoginScreen(), // Si no, al Login
    );
  }
}
