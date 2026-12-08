import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/core/services/api_client.dart';
import 'package:flutter_application_1/core/services/auth_service.dart';
import 'package:flutter_application_1/core/services/standards_service.dart';
import 'package:flutter_application_1/features/standards/standards_page.dart';

void main() {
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
  int _nextId = 0;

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
