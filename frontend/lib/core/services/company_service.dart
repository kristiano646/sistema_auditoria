import 'api_client.dart';
import 'auth_service.dart';

class Company {
  const Company({
    required this.id,
    required this.name,
    required this.isActive,
    required this.createdAt,
    this.companyType = 'AUDITEE',
    this.primaryColor,
    this.accentColor,
    this.taxId,
    this.industry,
    this.contactName,
    this.contactEmail,
    this.contactPhone,
    this.address,
  });

  final String id;
  final String name;
  final bool isActive;
  final DateTime createdAt;
  final String companyType;
  final String? primaryColor;
  final String? accentColor;
  final String? taxId;
  final String? industry;
  final String? contactName;
  final String? contactEmail;
  final String? contactPhone;
  final String? address;

  factory Company.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['name'] is! String ||
        value['isActive'] is! bool ||
        value['createdAt'] is! String ||
        (value['companyType'] != null && value['companyType'] is! String)) {
      throw const ApiException(502, 'La respuesta de empresas no es valida');
    }

    String? optionalString(String key) {
      final item = value[key];
      if (item == null || item is String) {
        return item as String?;
      }
      throw const ApiException(502, 'La respuesta de empresas no es valida');
    }

    final createdAt = DateTime.tryParse(value['createdAt'] as String);
    if (createdAt == null) {
      throw const ApiException(502, 'La respuesta de empresas no es valida');
    }

    return Company(
      id: value['id'] as String,
      name: value['name'] as String,
      isActive: value['isActive'] as bool,
      createdAt: createdAt,
      taxId: optionalString('taxId'),
      industry: optionalString('industry'),
      contactName: optionalString('contactName'),
      contactEmail: optionalString('contactEmail'),
      contactPhone: optionalString('contactPhone'),
      address: optionalString('address'),
      companyType: value['companyType'] as String? ?? 'AUDITEE',
      primaryColor: optionalString('primaryColor'),
      accentColor: optionalString('accentColor'),
    );
  }
}

class CompanyService {
  const CompanyService(this._authService);

  final AuthService _authService;

  Future<List<Company>> list() async {
    final response = await _authService.apiClient.request(
      'GET',
      'companies',
      headers: _authService.sessionHeaders,
    );
    final companies = response['companies'];
    if (companies is! List) {
      throw const ApiException(502, 'La respuesta de empresas no es valida');
    }

    return companies.map(Company.fromJson).toList(growable: false);
  }

  Future<Company> create(Map<String, Object?> data) async {
    final response = await _authService.apiClient.request(
      'POST',
      'companies',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return Company.fromJson(response['company']);
  }

  Future<Company> update(String id, Map<String, Object?> data) async {
    final response = await _authService.apiClient.request(
      'PATCH',
      'companies/$id',
      body: data,
      headers: _authService.sessionHeaders,
    );
    return Company.fromJson(response['company']);
  }

  Future<void> archive(String id) async {
    await _authService.apiClient.request(
      'DELETE',
      'companies/$id',
      headers: _authService.sessionHeaders,
    );
  }
}
