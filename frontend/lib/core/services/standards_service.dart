import 'api_client.dart';
import 'auth_service.dart';

class IsoStandard {
  const IsoStandard({
    required this.id,
    required this.code,
    required this.name,
    required this.version,
    required this.isActive,
    required this.createdAt,
    this.description,
    this.pdfFileName,
    this.pdfUploadedAt,
    this.clauseCount = 0,
  });

  final String id;
  final String code;
  final String name;
  final String version;
  final bool isActive;
  final DateTime createdAt;
  final int clauseCount;
  final String? description;
  final String? pdfFileName;
  final DateTime? pdfUploadedAt;

  factory IsoStandard.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['code'] is! String ||
        value['name'] is! String ||
        value['version'] is! String ||
        value['isActive'] is! bool ||
        value['createdAt'] is! String) {
      throw const ApiException(502, 'La respuesta de normas ISO no es válida');
    }

    final description = value['description'];
    final pdfFileName = value['pdfFileName'];
    final pdfUploadedAt = value['pdfUploadedAt'];
    final counts = value['_count'];
    if ((description != null && description is! String) ||
        (pdfFileName != null && pdfFileName is! String) ||
        (pdfUploadedAt != null && pdfUploadedAt is! String) ||
        (counts != null &&
            (counts is! Map<String, dynamic> || counts['clauses'] is! int))) {
      throw const ApiException(502, 'La respuesta de normas ISO no es válida');
    }
    final createdAt = DateTime.tryParse(value['createdAt'] as String);
    final parsedPdfUploadedAt = pdfUploadedAt is String
        ? DateTime.tryParse(pdfUploadedAt)
        : null;
    if (createdAt == null ||
        (pdfUploadedAt is String && parsedPdfUploadedAt == null)) {
      throw const ApiException(502, 'La respuesta de normas ISO no es válida');
    }

    return IsoStandard(
      id: value['id'] as String,
      code: value['code'] as String,
      name: value['name'] as String,
      version: value['version'] as String,
      isActive: value['isActive'] as bool,
      createdAt: createdAt,
      clauseCount: counts is Map<String, dynamic>
          ? counts['clauses'] as int
          : 0,
      description: description as String?,
      pdfFileName: pdfFileName as String?,
      pdfUploadedAt: parsedPdfUploadedAt,
    );
  }
}

class StandardsService {
  const StandardsService(this._authService);

  final AuthService _authService;

  Future<List<IsoStandard>> list({String? search}) async {
    final query = search?.trim();
    final path = query == null || query.isEmpty
        ? 'standards'
        : 'standards?search=${Uri.encodeQueryComponent(query)}';
    final response = await _authService.apiClient.request(
      'GET',
      path,
      headers: _authService.sessionHeaders,
    );
    final standards = response['standards'];
    if (standards is! List) {
      throw const ApiException(502, 'La respuesta de normas ISO no es válida');
    }

    return standards.map(IsoStandard.fromJson).toList(growable: false);
  }

  Future<IsoStandard> create(Map<String, Object?> data) async {
    final response = await _authService.apiClient.request(
      'POST',
      'standards',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return IsoStandard.fromJson(response['standard']);
  }

  Future<IsoStandard> update(String id, Map<String, Object?> data) async {
    final response = await _authService.apiClient.request(
      'PATCH',
      'standards/$id',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return IsoStandard.fromJson(response['standard']);
  }

  Future<UploadedIsoStandardPdf> uploadPdf(
    String id, {
    required String fileName,
    required List<int> bytes,
  }) async {
    final response = await _authService.apiClient.uploadBytes(
      'standards/$id/pdf',
      fieldName: 'pdf',
      fileName: fileName,
      bytes: bytes,
      headers: _authService.sessionHeaders,
    );
    final document = response['document'];
    if (document is! Map<String, dynamic> ||
        document['fileName'] is! String ||
        document['clauseCount'] is! int ||
        document['uploadedAt'] is! String) {
      throw const ApiException(
        502,
        'La respuesta de carga del PDF no es válida',
      );
    }

    final uploadedAt = DateTime.tryParse(document['uploadedAt'] as String);
    if (uploadedAt == null) {
      throw const ApiException(
        502,
        'La respuesta de carga del PDF no es válida',
      );
    }
    return UploadedIsoStandardPdf(
      fileName: document['fileName'] as String,
      clauseCount: document['clauseCount'] as int,
      uploadedAt: uploadedAt,
    );
  }

  Future<void> archive(String id) async {
    await _authService.apiClient.request(
      'DELETE',
      'standards/$id',
      headers: _authService.sessionHeaders,
    );
  }

  Future<List<IsoClauseSummary>> clauses(String standardId) async {
    final response = await _authService.apiClient.request(
      'GET',
      'standards/$standardId/clauses',
      headers: _authService.sessionHeaders,
    );
    final clauses = response['clauses'];
    if (clauses is! List) {
      throw const ApiException(
        502,
        'La respuesta de cláusulas ISO no es válida',
      );
    }
    return clauses.map(IsoClauseSummary.fromJson).toList(growable: false);
  }

  Future<IsoClauseDetail> getClause(String standardId, String clauseId) async {
    final response = await _authService.apiClient.request(
      'GET',
      'standards/$standardId/clauses/$clauseId',
      headers: _authService.sessionHeaders,
    );
    return IsoClauseDetail.fromJson(response['clause']);
  }

  Future<List<int>> pdfBytes(String standardId) async {
    final response = await _authService.apiClient.download(
      'standards/$standardId/pdf',
      headers: _authService.sessionHeaders,
    );
    return response.bodyBytes;
  }

  Future<List<IsoClauseReviewEntry>> reviewClauses(String standardId) async {
    final response = await _authService.apiClient.request(
      'GET',
      'standards/$standardId/clauses/review',
      headers: _authService.sessionHeaders,
    );
    final clauses = response['clauses'];
    if (clauses is! List) {
      throw const ApiException(
        502,
        'La respuesta de cláusulas ISO no es válida',
      );
    }
    return clauses.map(IsoClauseReviewEntry.fromJson).toList(growable: true);
  }

  Future<void> saveClauseSelection(
    String standardId,
    List<String> includedClauseIds,
  ) async {
    await _authService.apiClient.request(
      'PUT',
      'standards/$standardId/clauses/selection',
      body: {'includedClauseIds': includedClauseIds},
      headers: _authService.sessionHeaders,
    );
  }

  Future<IsoClauseReviewEntry> createManualClause(
    String standardId,
    Map<String, Object?> data,
  ) async {
    final response = await _authService.apiClient.request(
      'POST',
      'standards/$standardId/clauses',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return IsoClauseReviewEntry.fromJson(response['clause']);
  }
}

class UploadedIsoStandardPdf {
  const UploadedIsoStandardPdf({
    required this.fileName,
    required this.clauseCount,
    required this.uploadedAt,
  });

  final String fileName;
  final int clauseCount;
  final DateTime uploadedAt;
}

class IsoClauseSummary {
  const IsoClauseSummary({
    required this.id,
    required this.code,
    required this.title,
    required this.page,
  });

  final String id;
  final String code;
  final String title;
  final int page;

  factory IsoClauseSummary.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['code'] is! String ||
        value['title'] is! String ||
        value['page'] is! int) {
      throw const ApiException(
        502,
        'La respuesta de cláusulas ISO no es válida',
      );
    }
    return IsoClauseSummary(
      id: value['id'] as String,
      code: value['code'] as String,
      title: value['title'] as String,
      page: value['page'] as int,
    );
  }
}

class IsoClauseDetail {
  const IsoClauseDetail({
    required this.id,
    required this.code,
    required this.title,
    required this.page,
    required this.content,
  });

  final String id;
  final String code;
  final String title;
  final int page;
  final String content;

  factory IsoClauseDetail.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['code'] is! String ||
        value['title'] is! String ||
        value['page'] is! int ||
        value['content'] is! String) {
      throw const ApiException(
        502,
        'La respuesta de cláusula ISO no es válida',
      );
    }

    return IsoClauseDetail(
      id: value['id'] as String,
      code: value['code'] as String,
      title: value['title'] as String,
      page: value['page'] as int,
      content: value['content'] as String,
    );
  }
}

class IsoClauseReviewEntry {
  const IsoClauseReviewEntry({
    required this.id,
    required this.code,
    required this.title,
    required this.page,
    required this.content,
    required this.isIncluded,
  });

  final String id;
  final String code;
  final String title;
  final int page;
  final String content;
  final bool isIncluded;

  IsoClauseReviewEntry copyWithIncluded(bool value) {
    return IsoClauseReviewEntry(
      id: id,
      code: code,
      title: title,
      page: page,
      content: content,
      isIncluded: value,
    );
  }

  factory IsoClauseReviewEntry.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['code'] is! String ||
        value['title'] is! String ||
        value['page'] is! int ||
        value['content'] is! String ||
        value['isIncluded'] is! bool) {
      throw const ApiException(
        502,
        'La respuesta de cláusulas ISO no es válida',
      );
    }
    return IsoClauseReviewEntry(
      id: value['id'] as String,
      code: value['code'] as String,
      title: value['title'] as String,
      page: value['page'] as int,
      content: value['content'] as String,
      isIncluded: value['isIncluded'] as bool,
    );
  }
}
