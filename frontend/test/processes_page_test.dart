import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/core/services/api_client.dart';
import 'package:flutter_application_1/core/services/auth_service.dart';
import 'package:flutter_application_1/core/services/company_service.dart';
import 'package:flutter_application_1/core/services/process_service.dart';
import 'package:flutter_application_1/features/processes/processes_page.dart';

void main() {
  for (final size in [const Size(1280, 900), const Size(390, 844)]) {
    testWidgets('company processes support CRUD at ${size.width}px', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService(ApiClient());
      addTearDown(authService.dispose);
      final companyService = _FakeCompanyService(
        authService,
        Company(
          id: 'company-id',
          name: 'Empresa de prueba',
          isActive: true,
          createdAt: DateTime.utc(2026),
        ),
      );
      final processService = _FakeProcessService(authService);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProcessesPage(
              companyService: companyService,
              processService: processService,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Aún no hay procesos para esta empresa.'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Nuevo proceso'));
      await tester.tap(find.text('Nuevo proceso'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('process-code-field')),
        'ops-01',
      );
      await tester.enterText(
        find.byKey(const ValueKey('process-name-field')),
        'Gestión operativa',
      );
      await tester.enterText(
        find.byKey(const ValueKey('process-classification-field')),
        'Operativo o misional',
      );
      await tester.tap(find.text('Crear proceso'));
      await tester.pumpAndSettle();
      expect(find.text('OPS-01 · Gestión operativa'), findsOneWidget);

      await tester.tap(find.byTooltip('Editar proceso'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('process-name-field')),
        'Operaciones',
      );
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      expect(find.text('OPS-01 · Operaciones'), findsOneWidget);

      await tester.tap(find.byTooltip('Archivar proceso'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Archivar').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Aún no hay procesos para esta empresa.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}

class _FakeCompanyService extends CompanyService {
  _FakeCompanyService(super.authService, this.company);

  final Company company;

  @override
  Future<List<Company>> list() async => [company];
}

class _FakeProcessService extends ProcessService {
  _FakeProcessService(super.authService);

  final List<ProcessRecord> _processes = [];
  int _nextId = 0;

  @override
  Future<List<ProcessRecord>> list(String companyId, {String? search}) async {
    final query = search?.trim().toLowerCase();
    return _processes
        .where((process) => process.companyId == companyId)
        .where(
          (process) =>
              query == null ||
              query.isEmpty ||
              process.code.toLowerCase().contains(query) ||
              process.name.toLowerCase().contains(query),
        )
        .toList(growable: false);
  }

  @override
  Future<ProcessRecord> create(
    String companyId,
    Map<String, Object?> data,
  ) async {
    final process = _fromData(companyId, data, id: '${_nextId++}');
    _processes.add(process);
    return process;
  }

  @override
  Future<ProcessRecord> update(
    String companyId,
    String processId,
    Map<String, Object?> data,
  ) async {
    final index = _processes.indexWhere((process) => process.id == processId);
    final current = _processes[index];
    final merged = <String, Object?>{
      'code': current.code,
      'name': current.name,
      'classification': current.classification,
      'objective': current.objective,
      'responsible': current.responsible,
      'scope': current.scope,
      'inputs': current.inputs,
      'outputs': current.outputs,
      'activities': current.activities,
      'suppliers': current.suppliers,
      'customers': current.customers,
      'resources': current.resources,
      'indicators': current.indicators,
      'risks': current.risks,
      'controls': current.controls,
      'observations': current.observations,
      'sortOrder': current.sortOrder,
      'status': current.status,
      ...data,
    };
    final process = _fromData(companyId, merged, id: processId);
    _processes[index] = process;
    return process;
  }

  @override
  Future<void> archive(String companyId, String processId) async {
    _processes.removeWhere(
      (process) => process.companyId == companyId && process.id == processId,
    );
  }

  ProcessRecord _fromData(
    String companyId,
    Map<String, Object?> data, {
    required String id,
  }) {
    String? text(String key) => data[key] as String?;
    return ProcessRecord(
      id: id,
      companyId: companyId,
      code: (data['code']! as String).toUpperCase(),
      name: data['name']! as String,
      classification: data['classification']! as String,
      status: data['status']! as String,
      sortOrder: data['sortOrder']! as int,
      createdAt: DateTime.utc(2026),
      objective: text('objective'),
      responsible: text('responsible'),
      scope: text('scope'),
      inputs: text('inputs'),
      outputs: text('outputs'),
      activities: text('activities'),
      suppliers: text('suppliers'),
      customers: text('customers'),
      resources: text('resources'),
      indicators: text('indicators'),
      risks: text('risks'),
      controls: text('controls'),
      observations: text('observations'),
    );
  }
}
