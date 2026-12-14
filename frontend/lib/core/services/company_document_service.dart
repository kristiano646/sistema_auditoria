import 'api_client.dart';
import 'auth_service.dart';
import 'selected_pdf_file.dart';

class CompanyDocument {
  const CompanyDocument({
    required this.id,
    required this.title,
    required this.category,
    required this.fileName,
    required this.contentType,
    required this.fileSize,
    required this.sortOrder,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String category;
  final String fileName;
  final String contentType;
  final int fileSize;
  final int sortOrder;
  final DateTime createdAt;

  factory CompanyDocument.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['title'] is! String ||
        value['category'] is! String ||
        value['fileName'] is! String ||
        value['contentType'] is! String ||
        value['fileSize'] is! int ||
        value['sortOrder'] is! int ||
        value['createdAt'] is! String) {
      throw const ApiException(502, 'La respuesta de documentos no es válida');
    }

    final createdAt = DateTime.tryParse(value['createdAt'] as String);
    if (createdAt == null) {
      throw const ApiException(502, 'La respuesta de documentos no es válida');
    }

    return CompanyDocument(
      id: value['id'] as String,
      title: value['title'] as String,
      category: value['category'] as String,
      fileName: value['fileName'] as String,
      contentType: value['contentType'] as String,
      fileSize: value['fileSize'] as int,
      sortOrder: value['sortOrder'] as int,
      createdAt: createdAt,
    );
  }
}

class CompanyDocumentFile {
  const CompanyDocumentFile({
    required this.name,
    required this.contentType,
    required this.bytes,
  });

  final String name;
  final String contentType;
  final List<int> bytes;
}

class CompanyDocumentService {
  const CompanyDocumentService(this._authService);

  final AuthService _authService;

  Future<List<CompanyDocument>> list(String companyId) async {
    final response = await _authService.apiClient.request(
      'GET',
      'companies/$companyId/documents',
      headers: _authService.sessionHeaders,
    );
    final documents = response['documents'];
    if (documents is! List) {
      throw const ApiException(502, 'La respuesta de documentos no es válida');
    }
    return documents.map(CompanyDocument.fromJson).toList(growable: false);
  }

  Future<CompanyDocument> upload({
    required String companyId,
    required String title,
    required String category,
    required SelectedFile file,
  }) async {
    final response = await _authService.apiClient.uploadBytes(
      'companies/$companyId/documents',
      fieldName: 'file',
      fileName: file.name,
      bytes: file.bytes,
      fields: {'title': title, 'category': category},
      headers: _authService.sessionHeaders,
    );
    return CompanyDocument.fromJson(response['document']);
  }

  Future<CompanyDocument> update({
    required String companyId,
    required String documentId,
    required Map<String, Object?> data,
  }) async {
    final response = await _authService.apiClient.request(
      'PATCH',
      'companies/$companyId/documents/$documentId',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return CompanyDocument.fromJson(response['document']);
  }

  Future<void> reorder(String companyId, List<String> documentIds) async {
    await _authService.apiClient.request(
      'PUT',
      'companies/$companyId/documents/order',
      body: {'documentIds': documentIds},
      headers: _authService.sessionHeaders,
    );
  }

  Future<CompanyDocumentFile> download({
    required String companyId,
    required CompanyDocument document,
  }) async {
    final response = await _authService.apiClient.download(
      'companies/$companyId/documents/${document.id}/file',
      headers: _authService.sessionHeaders,
    );
    return CompanyDocumentFile(
      name: document.fileName,
      contentType: response.headers['content-type'] ?? document.contentType,
      bytes: response.bodyBytes,
    );
  }

  Future<void> delete(String companyId, String documentId) async {
    await _authService.apiClient.request(
      'DELETE',
      'companies/$companyId/documents/$documentId',
      headers: _authService.sessionHeaders,
    );
  }
}

String formatCompanyDocumentSize(int bytes) {
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).ceil()} KB';
  }
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

