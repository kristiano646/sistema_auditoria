import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/core/services/api_client.dart';
import 'package:flutter_application_1/core/services/audit_service.dart';
import 'package:flutter_application_1/core/services/auth_service.dart';
import 'package:flutter_application_1/core/services/company_service.dart';
import 'package:flutter_application_1/core/services/process_service.dart';
import 'package:flutter_application_1/core/services/standards_service.dart';
import 'package:flutter_application_1/features/audits/pre_audit_page.dart';

void main() {
  testWidgets(
    'PreAuditoría prepara una pregunta vinculada al proceso y cláusula',
    (tester) async {
      final authService = AuthService(ApiClient());
      addTearDown(authService.dispose);
      final auditService = _FakeAuditService(authService);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PreAuditPage(
              auditService: auditService,
              companyService: _FakeCompanyService(authService),
              standardsService: _FakeStandardsService(authService),
              processService: _FakeProcessService(authService),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('PreAuditoría'), findsOneWidget);
      await tester.tap(find.text('Preparar pregunta'));
      await tester.pumpAndSettle();
      expect(find.text('Cláusula / ítem de la norma *'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextFormField),
        ),
        '¿Cómo se controlan las versiones de los documentos?',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Preparar'));
      await tester.pumpAndSettle();

      expect(
        find.text('¿Cómo se controlan las versiones de los documentos?'),
        findsOneWidget,
      );
      expect(
        find.textContaining('CAL-01 · Gestión de calidad'),
        findsOneWidget,
      );
      expect(
        find.textContaining('7.5 · Información documentada'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Editar pregunta'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Ver contenido de la cláusula'));
      await tester.pumpAndSettle();
      expect(
        find.text('Texto completo del apartado 7.5 para la auditoría.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}

class _FakeCompanyService extends CompanyService {
  _FakeCompanyService(super.authService);

  @override
  Future<List<Company>> list() async => [
    Company(
      id: 'company-id',
      name: 'Empresa de prueba',
      isActive: true,
      createdAt: DateTime.utc(2026),
    ),
  ];
}

class _FakeStandardsService extends StandardsService {
  _FakeStandardsService(super.authService);

  @override
  Future<List<IsoStandard>> list({String? search}) async => [
    IsoStandard(
      id: 'standard-id',
      code: 'ISO 9001',
      name: 'Gestión de calidad',
      version: '2015',
      isActive: true,
      createdAt: DateTime.utc(2026),
      pdfFileName: 'iso-9001.pdf',
    ),
  ];

  @override
  Future<List<IsoClauseSummary>> clauses(String standardId) async => const [
    IsoClauseSummary(
      id: 'clause-id',
      code: '7.5',
      title: 'Información documentada',
      page: 20,
    ),
  ];

  @override
  Future<IsoClauseDetail> getClause(String standardId, String clauseId) async =>
      const IsoClauseDetail(
        id: 'clause-id',
        code: '7.5',
        title: 'Información documentada',
        page: 20,
        content: 'Texto completo del apartado 7.5 para la auditoría.',
      );
}

class _FakeProcessService extends ProcessService {
  _FakeProcessService(super.authService);

  @override
  Future<List<ProcessRecord>> list(String companyId, {String? search}) async =>
      [
        ProcessRecord(
          id: 'process-id',
          companyId: 'company-id',
          code: 'CAL-01',
          name: 'Gestión de calidad',
          classification: 'Estratégico',
          status: 'ACTIVE',
          sortOrder: 1,
          createdAt: DateTime.utc(2026),
          department: 'Calidad',
        ),
      ];
}

class _FakeAuditService extends AuditService {
  _FakeAuditService(super.authService);

  final List<AuditQuestionTemplate> templates = [];

  @override
  Future<List<AuditQuestionTemplate>> listQuestionTemplates({
    required String companyId,
    required String standardId,
  }) async => List.unmodifiable(templates);

  @override
  Future<AuditQuestionTemplate> createQuestionTemplate(
    Map<String, Object?> data,
  ) async {
    final template = AuditQuestionTemplate(
      id: 'template-id',
      prompt: data['prompt']! as String,
      processId: data['processId']! as String,
      processCode: 'CAL-01',
      processName: 'Gestión de calidad',
      department: 'Calidad',
      clauseId: data['clauseId']! as String,
      clauseCode: '7.5',
      clauseTitle: 'Información documentada',
    );
    templates.add(template);
    return template;
  }
}
