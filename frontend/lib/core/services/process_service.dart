import 'api_client.dart';
import 'auth_service.dart';

class ProcessRecord {
  const ProcessRecord({
    required this.id,
    required this.companyId,
    required this.code,
    required this.name,
    required this.classification,
    this.department,
    required this.status,
    required this.sortOrder,
    required this.createdAt,
    this.objective,
    this.responsible,
    this.scope,
    this.inputs,
    this.outputs,
    this.activities,
    this.suppliers,
    this.customers,
    this.resources,
    this.indicators,
    this.risks,
    this.controls,
    this.observations,
  });

  final String id;
  final String companyId;
  final String code;
  final String name;
  final String classification;
  final String? department;
  final String status;
  final int sortOrder;
  final DateTime createdAt;
  final String? objective;
  final String? responsible;
  final String? scope;
  final String? inputs;
  final String? outputs;
  final String? activities;
  final String? suppliers;
  final String? customers;
  final String? resources;
  final String? indicators;
  final String? risks;
  final String? controls;
  final String? observations;

  factory ProcessRecord.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['companyId'] is! String ||
        value['code'] is! String ||
        value['name'] is! String ||
        value['classification'] is! String ||
        value['status'] is! String ||
        value['sortOrder'] is! int ||
        value['createdAt'] is! String) {
      throw const ApiException(502, 'La respuesta de procesos no es válida');
    }

    String? optionalText(String key) {
      final item = value[key];
      if (item == null || item is String) {
        return item as String?;
      }
      throw const ApiException(502, 'La respuesta de procesos no es válida');
    }

    final createdAt = DateTime.tryParse(value['createdAt'] as String);
    if (createdAt == null) {
      throw const ApiException(502, 'La respuesta de procesos no es válida');
    }

    return ProcessRecord(
      id: value['id'] as String,
      companyId: value['companyId'] as String,
      code: value['code'] as String,
      name: value['name'] as String,
      classification: value['classification'] as String,
      department: optionalText('department'),
      status: value['status'] as String,
      sortOrder: value['sortOrder'] as int,
      createdAt: createdAt,
      objective: optionalText('objective'),
      responsible: optionalText('responsible'),
      scope: optionalText('scope'),
      inputs: optionalText('inputs'),
      outputs: optionalText('outputs'),
      activities: optionalText('activities'),
      suppliers: optionalText('suppliers'),
      customers: optionalText('customers'),
      resources: optionalText('resources'),
      indicators: optionalText('indicators'),
      risks: optionalText('risks'),
      controls: optionalText('controls'),
      observations: optionalText('observations'),
    );
  }
}

class ProcessService {
  const ProcessService(this._authService);

  final AuthService _authService;

  Future<List<ProcessRecord>> list(String companyId, {String? search}) async {
    final query = search?.trim();
    final path = query == null || query.isEmpty
        ? 'companies/$companyId/processes'
        : 'companies/$companyId/processes?search=${Uri.encodeQueryComponent(query)}';
    final response = await _authService.apiClient.request(
      'GET',
      path,
      headers: _authService.sessionHeaders,
    );
    final processes = response['processes'];
    if (processes is! List) {
      throw const ApiException(502, 'La respuesta de procesos no es válida');
    }
    return processes.map(ProcessRecord.fromJson).toList(growable: false);
  }

  Future<ProcessRecord> create(
    String companyId,
    Map<String, Object?> data,
  ) async {
    final response = await _authService.apiClient.request(
      'POST',
      'companies/$companyId/processes',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return ProcessRecord.fromJson(response['process']);
  }

  Future<ProcessRecord> update(
    String companyId,
    String processId,
    Map<String, Object?> data,
  ) async {
    final response = await _authService.apiClient.request(
      'PATCH',
      'companies/$companyId/processes/$processId',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return ProcessRecord.fromJson(response['process']);
  }

  Future<void> archive(String companyId, String processId) async {
    await _authService.apiClient.request(
      'DELETE',
      'companies/$companyId/processes/$processId',
      headers: _authService.sessionHeaders,
    );
  }
}
