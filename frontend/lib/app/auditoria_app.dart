import 'package:material_ui/material_ui.dart';

import '../core/services/api_client.dart';
import '../core/services/auth_service.dart';
import 'app_shell.dart';
import '../core/constants/app_destinations.dart';
import '../features/auth/login_page.dart';
import 'routes/app_routes.dart';
import 'theme/app_theme.dart';

class AuditoriaApp extends StatefulWidget {
  const AuditoriaApp({super.key});

  @override
  State<AuditoriaApp> createState() => _AuditoriaAppState();
}

class _AuditoriaAppState extends State<AuditoriaApp> {
  late final AuthService _authService = AuthService(ApiClient());

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KrisSoft Auditorías',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: AppShell(
        initialDestination: AppDestinations.dashboard,
        authService: _authService,
      ),
      builder: (context, child) => AnimatedBuilder(
        animation: _authService,
        builder: (context, _) {
          final session = _authService.session;
          if (session == null) {
            return Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (_) => LoginPage(authService: _authService),
                ),
              ],
            );
          }

          return KeyedSubtree(
            key: ValueKey(session.login.accessToken),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
      onGenerateRoute: (settings) =>
          AppRoutes.onGenerateRoute(settings, _authService),
    );
  }

  @override
  void dispose() {
    _authService.dispose();
    super.dispose();
  }
}
