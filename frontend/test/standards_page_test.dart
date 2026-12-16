import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/core/services/api_client.dart';
import 'package:flutter_application_1/core/services/auth_service.dart';
import 'package:flutter_application_1/core/services/standards_service.dart';
import 'package:flutter_application_1/features/standards/standards_page.dart';

void main() {
  testWidgets('ISO clauses can be reviewed and selected for audits', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authService = AuthService(ApiClient());
    addTearDown(authService.dispose);
    final standardsService = _FakeStandardsService(authService)
      ..seedReviewStandard();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: StandardsPage(standardsService: standardsService)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revisar numerales'));
    await tester.pumpAndSettle();

    final orderedCodes = tester
        .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
        .map((tile) => (tile.title! as Text).data!.split(' · ').first)
        .toList();
    expect(orderedCodes.take(4), ['1.0', '2.1', '3.1', '10.1']);
    expect(find.text('A.5.1 · Políticas de seguridad'), findsOneWidget);
    expect(find.text('18 · © ISO/IEC 2022'), findsOneWidget);

    await tester.tap(
      find.ancestor(
        of: find.text('18 · © ISO/IEC 2022'),
        matching: find.byType(CheckboxListTile),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar selección'));
    await tester.pumpAndSettle();

    expect(
      standardsService.savedClauseIds,
      containsAll(['clause-a51', 'clause-copyright']),
    );
  });

  testWidgets('ISO standards can be created, edited, and archived', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authService = AuthService(ApiClient());
    addTearDown(authService.dispose);
    final standardsService = _FakeStandardsService(authService);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: StandardsPage(standardsService: standardsService)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aún no hay normas ISO en este espacio'), findsOneWidget);

    await tester.tap(find.text('Nueva norma'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'iso 9001');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Gestión de calidad',
    );
    await tester.enterText(find.byType(TextFormField).at(2), '2015');
    await tester.tap(find.text('Crear norma'));
    await tester.pumpAndSettle();
    expect(find.text('ISO 9001'), findsOneWidget);

    await tester.tap(find.byTooltip('Editar norma'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Gestión de calidad actualizada',
    );
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(find.text('Gestión de calidad actualizada · 2015'), findsOneWidget);

    await tester.tap(find.byTooltip('Archivar norma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archivar').last);
    await tester.pumpAndSettle();
    expect(find.text('Aún no hay normas ISO en este espacio'), findsOneWidget);
  });
}

class _FakeStandardsService extends StandardsService {
  _FakeStandardsService(super.authService);

  final List<IsoStandard> _standards = [];
  List<IsoClauseReviewEntry> _reviewEntries = const [];
  List<String> savedClauseIds = const [];
  int _nextId = 0;

  void seedReviewStandard() {
    _standards.add(
      IsoStandard(
        id: 'standard-review',
        code: 'ISO/IEC 27001',
        name: 'Seguridad de la información',
        version: '2022',
        isActive: true,
        createdAt: DateTime.utc(2026),
        pdfFileName: 'iso27001.pdf',
        clauseCount: 2,
      ),
    );
    _reviewEntries = const [
      IsoClauseReviewEntry(
        id: 'clause-a51',
        code: 'A.5.1',
        title: 'Políticas de seguridad',
        page: 20,
        content: 'Contenido del numeral',
        isIncluded: true,
      ),
      IsoClauseReviewEntry(
        id: 'clause-copyright',
        code: '18',
        title: '© ISO/IEC 2022',
        page: 2,
        content: 'Todos los derechos reservados',
        isIncluded: false,
      ),
      IsoClauseReviewEntry(
        id: 'clause-10-1',
        code: '10.1',
        title: 'Numeral diez',
        page: 3,
        content: '',
        isIncluded: false,
      ),
      IsoClauseReviewEntry(
        id: 'clause-2-1',
        code: '2.1',
        title: 'Numeral dos',
        page: 4,
        content: '',
        isIncluded: false,
      ),
      IsoClauseReviewEntry(
        id: 'clause-1-0',
        code: '1.0',
        title: 'Numeral uno',
        page: 5,
        content: '',
        isIncluded: false,
      ),
      IsoClauseReviewEntry(
        id: 'clause-3-1',
        code: '3.1',
        title: 'Numeral tres',
        page: 6,
        content: '',
        isIncluded: false,
      ),
    ];
  }

  @override
  Future<List<IsoClauseReviewEntry>> reviewClauses(String standardId) async {
    return List.of(_reviewEntries);
  }

  @override
  Future<List<int>> pdfBytes(String standardId) async => const [];

  @override
  Future<void> saveClauseSelection(
    String standardId,
    List<String> includedClauseIds,
  ) async {
    savedClauseIds = includedClauseIds;
  }

  @override
  Future<List<IsoStandard>> list({String? search}) async {
    if (search == null || search.trim().isEmpty) {
      return List.unmodifiable(_standards);
    }

    final query = search.toLowerCase();
    return _standards
        .where(
          (standard) =>
              standard.code.toLowerCase().contains(query) ||
              standard.name.toLowerCase().contains(query) ||
              standard.version.toLowerCase().contains(query),
        )
        .toList(growable: false);
  }

  @override
  Future<IsoStandard> create(Map<String, Object?> data) async {
    final standard = _fromData(data, id: '${_nextId++}');
    _standards.add(standard);
    return standard;
  }

  @override
  Future<IsoStandard> update(String id, Map<String, Object?> data) async {
    final index = _standards.indexWhere((standard) => standard.id == id);
    final current = _standards[index];
    final standard = IsoStandard(
      id: current.id,
      code: data['code'] as String? ?? current.code,
      name: data['name'] as String? ?? current.name,
      version: data['version'] as String? ?? current.version,
      isActive: data['isActive'] as bool? ?? current.isActive,
      createdAt: current.createdAt,
      description: data.containsKey('description')
          ? data['description'] as String?
          : current.description,
    );
    _standards[index] = standard;
    return standard;
  }

  @override
  Future<void> archive(String id) async {
    _standards.removeWhere((standard) => standard.id == id);
  }

  IsoStandard _fromData(Map<String, Object?> data, {required String id}) {
    return IsoStandard(
      id: id,
      code: (data['code']! as String).toUpperCase(),
      name: data['name']! as String,
      version: data['version']! as String,
      isActive: data['isActive']! as bool,
      createdAt: DateTime.utc(2026),
      description: data['description'] as String?,
    );
  }
}
