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
      throw const ApiException(
        502,
        'La respuesta de cláusula ISO no es válida',
      );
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
      throw const ApiException(
        502,
        'La respuesta de sugerencias ISO no es válida',
      );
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
    this.response,
    this.notes,
    this.processId,
    this.processName,
    this.department,
    this.source = 'MANUAL',
  });

  final String id;
  final String prompt;
  final String status;
  final DateTime createdAt;
  final IsoClause? selectedClause;
  final IsoClause? suggestedClause;
  final double? matchScore;
  final String? response;
  final String? notes;
  final String? processId;
  final String? processName;
  final String? department;
  final String source;

  factory AuditItem.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['prompt'] is! String ||
        value['status'] is! String ||
        value['createdAt'] is! String ||
        (value['matchScore'] != null && value['matchScore'] is! num) ||
        (value['response'] != null && value['response'] is! String) ||
        (value['notes'] != null && value['notes'] is! String) ||
        (value['department'] != null && value['department'] is! String) ||
        (value['source'] != null && value['source'] is! String) ||
        (value['process'] != null &&
            (value['process'] is! Map<String, dynamic> ||
                (value['process'] as Map<String, dynamic>)['id'] is! String ||
                (value['process'] as Map<String, dynamic>)['name']
                    is! String))) {
      throw const ApiException(
        502,
        'La respuesta del punto de auditoría no es válida',
      );
    }

    final createdAt = DateTime.tryParse(value['createdAt'] as String);
    if (createdAt == null) {
      throw const ApiException(
        502,
        'La respuesta del punto de auditoría no es válida',
      );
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
      response: value['response'] as String?,
      notes: value['notes'] as String?,
      processId: (value['process'] as Map<String, dynamic>?)?['id'] as String?,
      processName:
          (value['process'] as Map<String, dynamic>?)?['name'] as String?,
      department: value['department'] as String?,
      source: value['source'] as String? ?? 'MANUAL',
    );
  }
}

class AuditFinding {
  const AuditFinding({
    required this.id,
    required this.number,
    required this.type,
    required this.title,
    required this.description,
    required this.evidence,
    this.itemId,
    this.requirement,
    this.actionPlan,
  });

  final String id;
  final int number;
  final String type;
  final String title;
  final String description;
  final String evidence;
  final String? itemId;
  final String? requirement;
  final String? actionPlan;

  String get reference => '$type-${number.toString().padLeft(2, '0')}';

  factory AuditFinding.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['number'] is! int ||
        value['type'] is! String ||
        value['title'] is! String ||
        value['description'] is! String ||
        value['evidence'] is! String ||
        (value['itemId'] != null && value['itemId'] is! String) ||
        (value['requirement'] != null && value['requirement'] is! String) ||
        (value['actionPlan'] != null && value['actionPlan'] is! String)) {
      throw const ApiException(502, 'La respuesta del hallazgo no es válida');
    }
    return AuditFinding(
      id: value['id'] as String,
      number: value['number'] as int,
      type: value['type'] as String,
      title: value['title'] as String,
      description: value['description'] as String,
      evidence: value['evidence'] as String,
      itemId: value['itemId'] as String?,
      requirement: value['requirement'] as String?,
      actionPlan: value['actionPlan'] as String?,
    );
  }
}

class AuditQuestionTemplate {
  const AuditQuestionTemplate({
    required this.id,
    required this.prompt,
    required this.processId,
    required this.processCode,
    required this.processName,
    this.department,
    this.clauseId,
    this.clauseCode,
    this.clauseTitle,
  });

  final String id;
  final String prompt;
  final String processId;
  final String processCode;
  final String processName;
  final String? department;
  final String? clauseId;
  final String? clauseCode;
  final String? clauseTitle;

  factory AuditQuestionTemplate.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['prompt'] is! String ||
        value['process'] is! Map<String, dynamic> ||
        (value['clause'] != null && value['clause'] is! Map<String, dynamic>)) {
      throw const ApiException(
        502,
        'La respuesta de preguntas preparadas no es válida',
      );
    }
    final process = value['process'] as Map<String, dynamic>;
    final clause = value['clause'] as Map<String, dynamic>?;
    if (process['id'] is! String ||
        process['code'] is! String ||
        process['name'] is! String ||
        (process['department'] != null && process['department'] is! String) ||
        (clause != null &&
            (clause['id'] is! String ||
                clause['code'] is! String ||
                clause['title'] is! String))) {
      throw const ApiException(
        502,
        'La respuesta de preguntas preparadas no es válida',
      );
    }
    return AuditQuestionTemplate(
      id: value['id'] as String,
      prompt: value['prompt'] as String,
      processId: process['id'] as String,
      processCode: process['code'] as String,
      processName: process['name'] as String,
      department: process['department'] as String?,
      clauseId: clause?['id'] as String?,
      clauseCode: clause?['code'] as String?,
      clauseTitle: clause?['title'] as String?,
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
    this.companyAddress,
    required this.standardId,
    required this.standardCode,
    required this.standardName,
    required this.standardVersion,
    required this.itemCount,
    this.findingCount = 0,
    this.scheduledAt,
    this.items = const [],
    this.findings = const [],
    this.processes = const [],
    this.auditorCompanyName,
    this.auditorCompanyId,
  });

  final String id;
  final String name;
  final String status;
  final String companyId;
  final String companyName;
  final String? companyAddress;
  final String standardId;
  final String standardCode;
  final String standardName;
  final String standardVersion;
  final int itemCount;
  final DateTime? scheduledAt;
  final List<AuditItem> items;
  final List<AuditFinding> findings;
  final int findingCount;
  final List<AuditProcessRecord> processes;
  final String? auditorCompanyName;
  final String? auditorCompanyId;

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
        (company['address'] != null && company['address'] is! String) ||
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
    final findingsValue = value['findings'];
    final processesValue = value['processes'];
    if ((count != null &&
            (count is! Map<String, dynamic> || count['items'] is! int)) ||
        (itemsValue != null && itemsValue is! List) ||
        (findingsValue != null && findingsValue is! List) ||
        (processesValue != null && processesValue is! List) ||
        (value['auditorCompanyName'] != null &&
            value['auditorCompanyName'] is! String) ||
        (value['auditorCompany'] != null &&
            (value['auditorCompany'] is! Map<String, dynamic> ||
                (value['auditorCompany'] as Map<String, dynamic>)['id']
                    is! String ||
                (value['auditorCompany'] as Map<String, dynamic>)['name']
                    is! String))) {
      throw const ApiException(502, 'La respuesta de auditoría no es válida');
    }

    return AuditRecord(
      id: value['id'] as String,
      name: value['name'] as String,
      status: value['status'] as String,
      companyId: company['id'] as String,
      companyName: company['name'] as String,
      companyAddress: company['address'] as String?,
      standardId: standard['id'] as String,
      standardCode: standard['code'] as String,
      standardName: standard['name'] as String,
      standardVersion: standard['version'] as String,
      itemCount: count is Map<String, dynamic>
          ? count['items'] as int
          : (itemsValue as List?)?.length ?? 0,
      scheduledAt: scheduledAt,
      items:
          (itemsValue as List?)
              ?.map(AuditItem.fromJson)
              .toList(growable: false) ??
          const [],
      findings:
          (findingsValue as List?)
              ?.map(AuditFinding.fromJson)
              .toList(growable: false) ??
          const [],
      findingCount: count is Map<String, dynamic> && count['findings'] is int
          ? count['findings']
          : findingsValue is List
          ? findingsValue.length
          : 0,
      processes:
          (processesValue as List?)
              ?.map(AuditProcessRecord.fromJson)
              .toList(growable: false) ??
          const [],
      auditorCompanyName: value['auditorCompanyName'] as String?,
      auditorCompanyId:
          (value['auditorCompany'] as Map<String, dynamic>?)?['id'] as String?,
    );
  }
}

class AuditProcessRecord {
  const AuditProcessRecord({
    required this.id,
    required this.code,
    required this.name,
    this.department,
  });

  final String id;
  final String code;
  final String name;
  final String? department;

  factory AuditProcessRecord.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['process'] is! Map<String, dynamic>) {
      throw const ApiException(
        502,
        'La respuesta de procesos de auditoría no es válida',
      );
    }
    final process = value['process'] as Map<String, dynamic>;
    if (process['id'] is! String ||
        process['code'] is! String ||
        process['name'] is! String ||
        (process['department'] != null && process['department'] is! String)) {
      throw const ApiException(
        502,
        'La respuesta de procesos de auditoría no es válida',
      );
    }
    return AuditProcessRecord(
      id: process['id'] as String,
      code: process['code'] as String,
      name: process['name'] as String,
      department: process['department'] as String?,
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

  Future<AuditRecord> addProcess(String auditId, String processId) async {
    final response = await _authService.apiClient.request(
      'POST',
      'audits/$auditId/processes',
      body: {'processId': processId},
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

  Future<List<ClauseSuggestion>> suggestions(
    String auditId,
    String itemId,
  ) async {
    final response = await _authService.apiClient.request(
      'GET',
      'audits/$auditId/items/$itemId/suggestions',
      headers: _authService.sessionHeaders,
    );
    final suggestions = response['suggestions'];
    if (suggestions is! List) {
      throw const ApiException(
        502,
        'La respuesta de sugerencias ISO no es válida',
      );
    }
    return suggestions.map(ClauseSuggestion.fromJson).toList(growable: false);
  }

  Future<AuditItem> createItem(
    String auditId,
    String prompt, {
    String? processId,
    String? department,
    String? response,
    String? notes,
  }) async {
    final result = await _authService.apiClient.request(
      'POST',
      'audits/$auditId/items',
      body: {
        'prompt': prompt,
        'processId': processId,
        'department': department,
        'response': response,
        'notes': notes,
      },
      headers: _authService.sessionHeaders,
    );
    return AuditItem.fromJson(result['item']);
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

  Future<AuditFinding> createFinding(
    String auditId,
    Map<String, Object?> data,
  ) async {
    final response = await _authService.apiClient.request(
      'POST',
      'audits/$auditId/findings',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return AuditFinding.fromJson(response['finding']);
  }

  Future<AuditFinding> updateFinding(
    String auditId,
    String findingId,
    Map<String, Object?> data,
  ) async {
    final response = await _authService.apiClient.request(
      'PATCH',
      'audits/$auditId/findings/$findingId',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return AuditFinding.fromJson(response['finding']);
  }

  Future<void> deleteFinding(String auditId, String findingId) async {
    await _authService.apiClient.request(
      'DELETE',
      'audits/$auditId/findings/$findingId',
      headers: _authService.sessionHeaders,
    );
  }

  Future<List<AuditQuestionTemplate>> listQuestionTemplates({
    required String companyId,
    required String standardId,
  }) async {
    final response = await _authService.apiClient.request(
      'GET',
      'audits/question-templates?companyId=$companyId&standardId=$standardId',
      headers: _authService.sessionHeaders,
    );
    final templates = response['templates'];
    if (templates is! List) {
      throw const ApiException(
        502,
        'La respuesta de preguntas preparadas no es válida',
      );
    }
    return templates
        .map(AuditQuestionTemplate.fromJson)
        .toList(growable: false);
  }

  Future<AuditQuestionTemplate> createQuestionTemplate(
    Map<String, Object?> data,
  ) async {
    final response = await _authService.apiClient.request(
      'POST',
      'audits/question-templates',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return AuditQuestionTemplate.fromJson(response['template']);
  }

  Future<AuditQuestionTemplate> updateQuestionTemplate(
    String id,
    Map<String, Object?> data,
  ) async {
    final response = await _authService.apiClient.request(
      'PATCH',
      'audits/question-templates/$id',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return AuditQuestionTemplate.fromJson(response['template']);
  }

  Future<void> deleteQuestionTemplate(String id) async {
    await _authService.apiClient.request(
      'DELETE',
      'audits/question-templates/$id',
      headers: _authService.sessionHeaders,
    );
  }
}
