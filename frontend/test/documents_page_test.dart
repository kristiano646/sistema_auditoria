import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/core/services/api_client.dart';
import 'package:flutter_application_1/core/services/auth_service.dart';
import 'package:flutter_application_1/core/services/company_document_service.dart';
import 'package:flutter_application_1/core/services/company_service.dart';
import 'package:flutter_application_1/features/documents/documents_page.dart';

void main() {
  for (final size in [
    const Size(1280, 800),
    const Size(390, 844),
    const Size(320, 720),
  ]) {
    testWidgets('documents fit a ${size.width}px screen', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final authService = AuthService(ApiClient());
      addTearDown(authService.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DocumentsPage(
              companyService: _FakeCompanyService(authService),
              documentService: _FakeCompanyDocumentService(authService),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Manual de calidad'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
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

class _FakeCompanyDocumentService extends CompanyDocumentService {
  _FakeCompanyDocumentService(super.authService);

  @override
  Future<List<CompanyDocument>> list(String companyId) async => [
    CompanyDocument(
      id: 'document-id',
      title: 'Manual de calidad',
      category: 'Políticas',
      fileName: 'manual.pdf',
      contentType: 'application/pdf',
      fileSize: 1024,
      sortOrder: 0,
      createdAt: DateTime.utc(2026),
    ),
  ];
}
