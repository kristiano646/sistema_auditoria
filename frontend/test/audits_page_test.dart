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
            processId: 'process-id',
            processName: 'Gestión de calidad',
            department: 'Calidad',
            response: 'El procedimiento está aprobado y vigente.',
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
        findings: const [
          AuditFinding(
            id: 'finding-id',
            number: 1,
            type: 'NC',
            title: 'Control documental incompleto',
            description: 'No se encontró el registro requerido.',
            requirement: 'ISO 9001, cláusula 7.5',
            evidence: 'Se revisaron los registros del periodo.',
            itemId: 'item-id',
          ),
        ],
        processes: const [
          AuditProcessRecord(
            id: 'process-id',
            code: 'CAL-01',
            name: 'Gestión de calidad',
            department: 'Calidad',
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

      expect(find.widgetWithText(Tab, 'Todas'), findsOneWidget);
      final processTab = find.widgetWithText(
        Tab,
        'CAL-01 · Gestión de calidad',
      );
      expect(processTab, findsOneWidget);
      final resultsTab = find.widgetWithText(Tab, 'Resultados');
      expect(resultsTab, findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(processTab);
      await tester.tap(processTab);
      await tester.pumpAndSettle();
      expect(
        find.text('Verificar el control de documentos y registros'),
        findsOneWidget,
      );
      await tester.ensureVisible(resultsTab);
      await tester.tap(resultsTab);
      await tester.pumpAndSettle();
      expect(
        DefaultTabController.of(tester.element(find.byType(TabBar))).index,
        2,
      );
      expect(
        find.text('El análisis final aún no está habilitado'),
        findsOneWidget,
      );
      expect(find.text('Agregar hallazgo'), findsNothing);
      expect(find.text('NC-01 · Control documental incompleto'), findsNothing);
      final allQuestionsTab = find.widgetWithText(Tab, 'Todas');
      await tester.ensureVisible(allQuestionsTab);
      await tester.tap(allQuestionsTab);
      await tester.pumpAndSettle();
      if (size.width < 360) {
        await tester.drag(find.byType(TabBar), const Offset(-240, 0));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Ver cláusula ISO'));
      await tester.pumpAndSettle();
      expect(find.text('Cerrar'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView).last, const Offset(0, -320));
      await tester.pumpAndSettle();
      final changeClauseButton = find.text('Cambiar cláusula');
      await tester.ensureVisible(changeClauseButton);
      await tester.tap(changeClauseButton);
      await tester.pumpAndSettle();
      expect(find.text('Cláusulas sugeridas'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      final addQuestionButton = find.widgetWithText(
        FilledButton,
        'Pregunta ad hoc',
      );
      await tester.ensureVisible(addQuestionButton);
      await tester.tap(addQuestionButton);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Agregar pregunta'),
        ),
        findsOneWidget,
      );
      expect(find.text('Respuesta del auditor'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byTooltip('Avanzar etapa de auditoría'));
      await tester.tap(find.byTooltip('Avanzar etapa de auditoría'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Iniciar análisis final'));
      await tester.pumpAndSettle();
      expect(find.text('Análisis final'), findsOneWidget);
      if (size.width < 360) {
        await tester.drag(find.byType(TabBar), const Offset(-240, 0));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(resultsTab);
      await tester.tap(resultsTab);
      await tester.pumpAndSettle();
      expect(
        DefaultTabController.of(tester.element(find.byType(TabBar))).index,
        2,
      );
      if (size.width < 360) {
        await tester.drag(
          find.byKey(const ValueKey('audit-results-list')),
          const Offset(0, -500),
        );
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(
        find.text('NC-01 · Control documental incompleto'),
      );
      expect(
        find.text('NC-01 · Control documental incompleto'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Evidencia: Se revisaron los registros'),
        findsOneWidget,
      );
      if (size.width < 360) {
        await tester.drag(
          find.byKey(const ValueKey('audit-results-list')),
          const Offset(0, 500),
        );
        await tester.pumpAndSettle();
      }
      final addFindingButton = find.widgetWithText(
        FilledButton,
        'Agregar hallazgo',
      );
      await tester.ensureVisible(addFindingButton);
      await tester.tap(addFindingButton);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Agregar hallazgo'),
        ),
        findsOneWidget,
      );
      expect(find.text('NC'), findsOneWidget);
      final classificationDropdown = find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(DropdownButtonFormField<String>),
          )
          .first;
      await tester.tap(classificationDropdown);
      await tester.pumpAndSettle();
      expect(find.text('OBS · Observación'), findsOneWidget);
      await tester.tap(find.text('OBS · Observación'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(allQuestionsTab);
      await tester.tap(allQuestionsTab);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Respuesta del auditor: El procedimiento está aprobado y vigente.',
        ),
        findsOneWidget,
      );
      final itemStatusDropdown = find.byType(DropdownButton<String>).first;
      await tester.ensureVisible(itemStatusDropdown);
      await tester.pumpAndSettle();
      await tester.tap(itemStatusDropdown);
      await tester.pumpAndSettle();
      expect(find.text('Observación'), findsOneWidget);
      expect(find.text('Oportunidad de mejora'), findsOneWidget);
      await tester.tap(find.text('Observación'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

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

  testWidgets('draft audits can replace a prepared clause', (tester) async {
    final authService = AuthService(ApiClient());
    addTearDown(authService.dispose);
    final item = AuditItem(
      id: 'item-id',
      prompt: 'Revisar el control operacional',
      status: 'PENDING',
      createdAt: DateTime.utc(2026),
      selectedClause: const IsoClause(
        id: 'old-clause-id',
        code: '5.1.1',
        title: 'Generalidades',
        page: 10,
        content: 'Contenido anterior.',
      ),
    );
    final audit = AuditRecord(
      id: 'audit-id',
      name: 'Auditoría en borrador',
      status: 'DRAFT',
      companyId: 'company-id',
      companyName: 'Empresa de prueba',
      standardId: 'standard-id',
      standardCode: 'ISO 9001',
      standardName: 'Gestión de calidad',
      standardVersion: '2015',
      itemCount: 1,
      items: [item],
    );
    final auditService = _FakeAuditService(authService, audit);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AuditsPage(
            auditService: auditService,
            companyService: CompanyService(authService),
            standardsService: _FakeStandardsService(authService),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auditoría en borrador'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('change-clause-item-id')));
    await tester.pumpAndSettle();

    expect(find.text('Seleccionar cláusula'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('draft-clause-new-clause-id')));
    await tester.pumpAndSettle();

    expect(auditService.lastItemUpdate?['selectedClauseId'], 'new-clause-id');
    expect(tester.takeException(), isNull);
  });
}

class _FakeAuditService extends AuditService {
  _FakeAuditService(super.authService, this.audit);

  AuditRecord audit;
  Map<String, Object?>? lastItemUpdate;

  @override
  Future<List<AuditRecord>> list() async => [audit];

  @override
  Future<AuditRecord> get(String id) async => audit;

  @override
  Future<AuditRecord> update(String id, Map<String, Object?> data) async {
    audit = AuditRecord(
      id: audit.id,
      name: data['name'] as String? ?? audit.name,
      status: data['status'] as String? ?? audit.status,
      companyId: audit.companyId,
      companyName: audit.companyName,
      standardId: audit.standardId,
      standardCode: audit.standardCode,
      standardName: audit.standardName,
      standardVersion: audit.standardVersion,
      itemCount: audit.itemCount,
      findingCount: audit.findingCount,
      scheduledAt: audit.scheduledAt,
      items: audit.items,
      findings: audit.findings,
      processes: audit.processes,
      auditorCompanyName: audit.auditorCompanyName,
    );
    return audit;
  }

  @override
  Future<List<ClauseSuggestion>> suggestions(
    String auditId,
    String itemId,
  ) async => [
    ClauseSuggestion(clause: audit.items.single.selectedClause!, score: 0.9),
  ];

  @override
  Future<AuditItem> updateItem(
    String auditId,
    String itemId,
    Map<String, Object?> data,
  ) async {
    lastItemUpdate = data;
    return audit.items.single;
  }
}

class _FakeStandardsService extends StandardsService {
  _FakeStandardsService(super.authService);

  @override
  Future<List<IsoClauseSummary>> clauses(String standardId) async => const [
    IsoClauseSummary(
      id: 'new-clause-id',
      code: '4.4.2',
      title: 'Procesos del sistema de gestión',
      page: 12,
    ),
  ];
}
