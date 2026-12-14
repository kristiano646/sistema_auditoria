import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/app/auditoria_app.dart';
import 'package:flutter_application_1/app/app_shell.dart';
import 'package:flutter_application_1/app/theme/app_theme.dart';
import 'package:flutter_application_1/core/constants/app_destinations.dart';
import 'package:flutter_application_1/core/services/api_client.dart';
import 'package:flutter_application_1/core/services/auth_service.dart';
import 'package:flutter_application_1/core/widgets/brand_header.dart';

void main() {
  testWidgets('el login conserva el logo y cabe en una pantalla móvil', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AuditoriaApp());
    await tester.pumpAndSettle();

    final logo = find.byWidgetPredicate(
      (widget) =>
          widget is Image && widget.semanticLabel == 'KrisSoft Auditorías',
    );
    expect(logo, findsOneWidget);
    expect(tester.getSize(logo).width, greaterThan(90));
    expect(tester.getCenter(logo).dx, 160);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('el login de escritorio cabe sin desplazamiento vertical', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 510);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AuditoriaApp());
    await tester.pumpAndSettle();

    final pageScrollable = find
        .descendant(
          of: find.byKey(const ValueKey('login-page-scroll-view')),
          matching: find.byType(Scrollable),
        )
        .first;
    expect(
      tester.state<ScrollableState>(pageScrollable).position.maxScrollExtent,
      0,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('la tarjeta de acceso queda centrada en escritorio ancho', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const AuditoriaApp());
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('login-layout-card'));
    expect(tester.getCenter(card).dx, 715);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la barra lateral de escritorio renderiza sin errores', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authService = AuthService(ApiClient());
    addTearDown(authService.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: AppShell(
          initialDestination: AppDestinations.dashboard,
          authService: authService,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final sidebar = tester.widget<Container>(
      find.byKey(const ValueKey('side-navigation')),
    );
    expect(
      sidebar.decoration,
      isA<BoxDecoration>().having(
        (decoration) => decoration.gradient?.colors,
        'gradient colors',
        [BrandColors.dark, BrandColors.mid],
      ),
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image && widget.semanticLabel == 'KrisSoft Auditorías',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    expect(find.text('ESPACIO DE TRABAJO'), findsOneWidget);
  });
}
