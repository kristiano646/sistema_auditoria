import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/core/services/api_client.dart';
import 'package:flutter_application_1/core/services/audit_service.dart';
import 'package:flutter_application_1/core/services/auth_service.dart';
import 'package:flutter_application_1/core/services/company_service.dart';
import 'package:flutter_application_1/core/services/standards_service.dart';
import 'package:flutter_application_1/features/audits/audits_page.dart';

void main() {
  for (final size in [
    const Size(1280, 800),
    const Size(1366, 665),
    const Size(390, 844),
    const Size(320, 720),
  ]) {
    testWidgets('audit details render at ${size.width}px wide', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService(ApiClient());
      addTearDown(authService.dispose);
      final audit = AuditRecord(
        id: 'audit-id',
        name: 'Auditoría de prueba',
        status: 'IN_PROGRESS',
        companyId: 'company-id',
        companyName: 'Empresa de prueba',
        standardId: 'standard-id',
        standardCode: 'ISO 9001',
        standardName: 'Gestión de calidad',
        standardVersion: '2015',
        itemCount: 1,
        items: [
          AuditItem(
            id: 'item-id',
            prompt: 'Verificar el control de documentos y registros',
            status: 'PENDING',
            createdAt: DateTime.utc(2026),
            selectedClause: IsoClause(
              id: 'clause-id',
              code: '7.5',
              title: 'Información documentada',
              page: 20,
              content: List.filled(
                200,
                'La información documentada debe estar controlada.',
              ).join(' '),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AuditsPage(
              auditService: _FakeAuditService(authService, audit),
              companyService: CompanyService(authService),
              standardsService: StandardsService(authService),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final auditTile = find.byType(ListTile);
      await tester.ensureVisible(auditTile);
      await tester.tap(auditTile);
      await tester.pumpAndSettle();

      expect(find.text('Puntos de verificación'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Ver cláusula ISO'));
      await tester.pumpAndSettle();
      expect(find.text('Cerrar'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cambiar cláusula'));
      await tester.pumpAndSettle();
      expect(find.text('Cláusulas sugeridas'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Agregar punto'));
      await tester.pumpAndSettle();
      expect(find.text('Agregar punto de verificación'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Editar nombre'));
      await tester.pumpAndSettle();
      expect(find.text('Editar auditoría'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Archivar auditoría'));
      await tester.pumpAndSettle();
      expect(find.text('Archivar auditoría'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

class _FakeAuditService extends AuditService {
  _FakeAuditService(super.authService, this.audit);

  final AuditRecord audit;

  @override
  Future<List<AuditRecord>> list() async => [audit];

  @override
  Future<AuditRecord> get(String id) async => audit;

  @override
  Future<List<ClauseSuggestion>> suggestions(
    String auditId,
    String itemId,
  ) async => [
    ClauseSuggestion(clause: audit.items.single.selectedClause!, score: 0.9),
  ];
}
