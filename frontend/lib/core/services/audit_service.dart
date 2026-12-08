import 'api_client.dart';
import 'auth_service.dart';

class IsoClause {
  const IsoClause({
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

  factory IsoClause.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['code'] is! String ||
        value['title'] is! String ||
        value['page'] is! int ||
        value['content'] is! String) {
      throw const ApiException(502, 'La respuesta de cláusula ISO no es válida');
    }

    return IsoClause(
      id: value['id'] as String,
      code: value['code'] as String,
      title: value['title'] as String,
      page: value['page'] as int,
      content: value['content'] as String,
    );
  }
}

class ClauseSuggestion {
  const ClauseSuggestion({required this.clause, required this.score});

  final IsoClause clause;
  final double score;

  factory ClauseSuggestion.fromJson(Object? value) {
    if (value is! Map<String, dynamic> || value['score'] is! num) {
      throw const ApiException(502, 'La respuesta de sugerencias ISO no es válida');
    }

    return ClauseSuggestion(
      clause: IsoClause.fromJson(value['clause']),
      score: (value['score'] as num).toDouble(),
    );
  }
}

class AuditItem {
  const AuditItem({
    required this.id,
    required this.prompt,
    required this.status,
    required this.createdAt,
    this.selectedClause,
    this.suggestedClause,
    this.matchScore,
    this.notes,
  });

  final String id;
  final String prompt;
  final String status;
  final DateTime createdAt;
  final IsoClause? selectedClause;
  final IsoClause? suggestedClause;
  final double? matchScore;
  final String? notes;

  factory AuditItem.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['prompt'] is! String ||
        value['status'] is! String ||
        value['createdAt'] is! String ||
        (value['matchScore'] != null && value['matchScore'] is! num) ||
        (value['notes'] != null && value['notes'] is! String)) {
      throw const ApiException(
        502,
        'La respuesta del punto de auditoría no es válida',
      );
    }

    final createdAt = DateTime.tryParse(value['createdAt'] as String);
    if (createdAt == null) {
      throw const ApiException(502, 'La respuesta del punto de auditoría no es válida');
    }

    return AuditItem(
      id: value['id'] as String,
      prompt: value['prompt'] as String,
      status: value['status'] as String,
      createdAt: createdAt,
      selectedClause: value['selectedClause'] == null
          ? null
          : IsoClause.fromJson(value['selectedClause']),
      suggestedClause: value['suggestedClause'] == null
          ? null
          : IsoClause.fromJson(value['suggestedClause']),
      matchScore: (value['matchScore'] as num?)?.toDouble(),
      notes: value['notes'] as String?,
    );
  }
}

class AuditRecord {
  const AuditRecord({
    required this.id,
    required this.name,
    required this.status,
    required this.companyId,
    required this.companyName,
    required this.standardId,
    required this.standardCode,
    required this.standardName,
    required this.standardVersion,
    required this.itemCount,
    this.scheduledAt,
    this.items = const [],
  });

  final String id;
  final String name;
  final String status;
  final String companyId;
  final String companyName;
  final String standardId;
  final String standardCode;
  final String standardName;
  final String standardVersion;
  final int itemCount;
  final DateTime? scheduledAt;
  final List<AuditItem> items;

  factory AuditRecord.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['name'] is! String ||
        value['status'] is! String ||
        value['company'] is! Map<String, dynamic> ||
        value['standard'] is! Map<String, dynamic>) {
      throw const ApiException(502, 'La respuesta de auditoría no es válida');
    }

    final company = value['company'] as Map<String, dynamic>;
    final standard = value['standard'] as Map<String, dynamic>;
    if (company['id'] is! String ||
        company['name'] is! String ||
        standard['id'] is! String ||
        standard['code'] is! String ||
        standard['name'] is! String ||
        standard['version'] is! String) {
      throw const ApiException(502, 'La respuesta de auditoría no es válida');
    }

    final scheduledAtValue = value['scheduledAt'];
    final scheduledAt = scheduledAtValue is String
        ? DateTime.tryParse(scheduledAtValue)
        : null;
    if (scheduledAtValue != null && scheduledAt == null) {
      throw const ApiException(502, 'La respuesta de auditoría no es válida');
    }
    final count = value['_count'];
    final itemsValue = value['items'];
    if ((count != null &&
            (count is! Map<String, dynamic> || count['items'] is! int)) ||
        (itemsValue != null && itemsValue is! List)) {
      throw const ApiException(502, 'La respuesta de auditoría no es válida');
    }

    return AuditRecord(
      id: value['id'] as String,
      name: value['name'] as String,
      status: value['status'] as String,
      companyId: company['id'] as String,
      companyName: company['name'] as String,
      standardId: standard['id'] as String,
      standardCode: standard['code'] as String,
      standardName: standard['name'] as String,
      standardVersion: standard['version'] as String,
      itemCount: count is Map<String, dynamic>
          ? count['items'] as int
          : (itemsValue as List?)?.length ?? 0,
      scheduledAt: scheduledAt,
      items: (itemsValue as List?)
              ?.map(AuditItem.fromJson)
              .toList(growable: false) ??
          const [],
    );
  }
}

class AuditService {
  const AuditService(this._authService);

  final AuthService _authService;

  Future<List<AuditRecord>> list() async {
    final response = await _authService.apiClient.request(
      'GET',
      'audits',
      headers: _authService.sessionHeaders,
    );
    final audits = response['audits'];
    if (audits is! List) {
      throw const ApiException(502, 'La respuesta de auditorías no es válida');
    }
    return audits.map(AuditRecord.fromJson).toList(growable: false);
  }

  Future<AuditRecord> get(String id) async {
    final response = await _authService.apiClient.request(
      'GET',
      'audits/$id',
      headers: _authService.sessionHeaders,
    );
    return AuditRecord.fromJson(response['audit']);
  }

  Future<AuditRecord> create(Map<String, Object?> data) async {
    final response = await _authService.apiClient.request(
      'POST',
      'audits',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return AuditRecord.fromJson(response['audit']);
  }

  Future<AuditRecord> update(String id, Map<String, Object?> data) async {
    final response = await _authService.apiClient.request(
      'PATCH',
      'audits/$id',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return AuditRecord.fromJson(response['audit']);
  }

  Future<void> archive(String id) async {
    await _authService.apiClient.request(
      'DELETE',
      'audits/$id',
      headers: _authService.sessionHeaders,
    );
  }

  Future<List<ClauseSuggestion>> suggestions(String auditId, String itemId) async {
    final response = await _authService.apiClient.request(
      'GET',
      'audits/$auditId/items/$itemId/suggestions',
      headers: _authService.sessionHeaders,
    );
    final suggestions = response['suggestions'];
    if (suggestions is! List) {
      throw const ApiException(502, 'La respuesta de sugerencias ISO no es válida');
    }
    return suggestions
        .map(ClauseSuggestion.fromJson)
        .toList(growable: false);
  }

  Future<AuditItem> createItem(String auditId, String prompt) async {
    final response = await _authService.apiClient.request(
      'POST',
      'audits/$auditId/items',
      body: {'prompt': prompt},
      headers: _authService.sessionHeaders,
    );
    return AuditItem.fromJson(response['item']);
  }

  Future<AuditItem> updateItem(
    String auditId,
    String itemId,
    Map<String, Object?> data,
  ) async {
    final response = await _authService.apiClient.request(
      'PATCH',
      'audits/$auditId/items/$itemId',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return AuditItem.fromJson(response['item']);
  }

  Future<void> deleteItem(String auditId, String itemId) async {
    await _authService.apiClient.request(
      'DELETE',
      'audits/$auditId/items/$itemId',
      headers: _authService.sessionHeaders,
    );
  }
}
