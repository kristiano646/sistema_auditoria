import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_destinations.dart';
import '../../core/services/auth_service.dart';
import '../app_shell.dart';

abstract final class AppRoutes {
  static Route<void> onGenerateRoute(
    RouteSettings settings,
    AuthService authService,
  ) {
    final destination = AppDestinations.fromRoute(settings.name);
    if (destination == null) {
      return MaterialPageRoute<void>(
        builder: (_) => const _UnknownRoutePage(),
        settings: settings,
      );
    }

    return MaterialPageRoute<void>(
      builder: (_) => AppShell(
        initialDestination: destination,
        authService: authService,
      ),
      settings: settings,
    );
  }
}

class _UnknownRoutePage extends StatelessWidget {
  const _UnknownRoutePage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('No se encontró la pantalla solicitada.')),
    );
  }
}
