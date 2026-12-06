markdown

\# AppCheck — Admin Web



Panel de administración de \*\*AppCheck\*\*, sistema de control de asistencia (reloj checador) que usa el celular como kiosko de lectura. Resuelve la obligación del Artículo 132, fracción XXXIV de la LFT (vigente a partir del 1 de enero de 2027).



\## Stack



\- \*\*Flutter Web\*\* (Dart)

\- \*\*API:\*\* `https://api.appcheck.com.mx` (.NET 10 + SQL Server)

\- \*\*Producción:\*\* `https://admin.appcheck.com.mx`

\- \*\*State management:\*\* `setState` (nativo, sin Riverpod/Bloc por ahora)

\- \*\*HTTP:\*\* `package:http`

\- \*\*Gráficos:\*\* `fl\_chart`

\- \*\*PDF:\*\* `pdf` + `printing`



\## Estructura

lib/

├── main.dart # Entry point

├── screens/

│ ├── dashboard\_screen.dart # Dashboard + navegación

│ ├── catalogo\_sucursales\_screen.dart # CRUD Sucursales

│ ├── catalogo\_turnos\_screen.dart # CRUD Turnos

│ ├── sucursales\_turnos\_screen.dart # Asignación de turnos

│ ├── empresas\_screen.dart # CRUD Empresas (nuevo)

│ └── dias\_feriados\_screen.dart # CRUD Días Feriados (nuevo)

├── services/

│ └── api\_service.dart # Cliente HTTP centralizado

├── widgets/

│ ├── empleado\_modal.dart

│ ├── kiosko\_modal.dart

│ ├── reportes\_ui.dart

│ ├── empleados\_ui.dart

│ └── reportes\_filtros.dart

└── theme/ # Colores corporativos



text



\## Cómo correr localmente



1\. \*\*Instala Flutter\*\* (SDK 3.x+).

2\. \*\*Dependencias:\*\*

&#x20;  ```powershell

&#x20;  flutter pub get

Corre apuntando a la API de producción:



powershell

flutter run -d chrome --dart-define=API\_URL=https://api.appcheck.com.mx

O a una API local:



powershell

flutter run -d chrome --dart-define=API\_URL=http://localhost:5123

Build de producción

powershell

flutter build web --release --dart-define=API\_URL=https://api.appcheck.com.mx


El output queda en build/web/. Se sube al VPS en C:\inetpub\wwwroot\appcheck_admin\.

Credenciales de prueba
URL: https://admin.appcheck.com.mx

Email: admin@appcheck.com.mx

Password: Admin123!

Rol: SuperAdmin (ve todas las empresas)

Funcionalidades
Módulo	Estado
Login + JWT	✅
Dashboard con KPIs y gráficos	✅
CRUD Kioskos	✅
CRUD Empleados (con foto facial)	✅
CRUD Empresas	✅
CRUD Sucursales	✅
CRUD Turnos	✅
CRUD Días Feriados	🟡 (base, en progreso)
Reportes (Asistencia, Horas Extra, Retardos, Ausencias)	✅
Exportación PDF + Excel	✅
Responsive (sidebar PC / drawer móvil)	✅
Roles
Rol	Qué ve
SuperAdmin	Todo (todas las empresas, sucursales, kioskos, empleados)
Vendedor	Sus empresas asignadas
TenantAdmin	Solo su empresa
SucursalAdmin	Solo su sucursal
Convenciones
Commits: Conventional Commits en español con scope. Ej: feat(empresas): pantalla CRUD.

Rutas API: siempre vía ApiService en lib/services/api_service.dart.

Colores: paleta corporativa en lib/theme/.

Idioma UI: español (MX).

Repositorios
API: https://github.com/rfvaldezv/Appcheck-API

Admin: https://github.com/rfvaldezv/Appcheck-Admin

Kiosko: https://github.com/rfvaldezv/Appcheck-Kiosko


