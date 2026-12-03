import 'dart:developer' as developer;

import 'package:flutter/foundation.dart' show ChangeNotifier;

import 'api_client.dart';

class TenantMembership {
  const TenantMembership({
    required this.id,
    required this.name,
    required this.role,
  });

  final String id;
  final String name;
  final String role;

  factory TenantMembership.fromJson(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        value['name'] is! String ||
        value['role'] is! String) {
      throw const ApiException(502, 'La respuesta de acceso no es valida');
    }

    return TenantMembership(
      id: value['id'] as String,
      name: value['name'] as String,
      role: value['role'] as String,
    );
  }
}

class LoginResult {
  const LoginResult({
    required this.accessToken,
    required this.userName,
    required this.email,
    required this.tenants,
  });

  final String accessToken;
  final String userName;
  final String email;
  final List<TenantMembership> tenants;

  factory LoginResult.fromJson(Map<String, dynamic> value) {
    final user = value['user'];
    final tenants = value['tenants'];
    if (value['accessToken'] is! String ||
        user is! Map<String, dynamic> ||
        user['name'] is! String ||
        user['email'] is! String ||
        tenants is! List ||
        tenants.isEmpty) {
      throw const ApiException(502, 'La respuesta de acceso no es valida');
    }

    return LoginResult(
      accessToken: value['accessToken'] as String,
      userName: user['name'] as String,
      email: user['email'] as String,
      tenants: tenants.map(TenantMembership.fromJson).toList(growable: false),
    );
  }
}

class UserSession {
  const UserSession({
    required this.login,
    required this.tenant,
  });

  final LoginResult login;
  final TenantMembership tenant;
}

class AuthService extends ChangeNotifier {
  AuthService(this.apiClient);

  final ApiClient apiClient;
  UserSession? _session;

  UserSession? get session => _session;

  Future<LoginResult> signIn({
    required String email,
    required String password,
  }) async {
    final response = await apiClient.request(
      'POST',
      'auth/login',
      body: {'email': email.trim(), 'password': password},
    );
    return LoginResult.fromJson(response);
  }

  void selectTenant(LoginResult login, TenantMembership tenant) {
    if (!login.tenants.any((membership) => membership.id == tenant.id)) {
      throw ArgumentError.value(tenant.id, 'tenant', 'Tenant is not available');
    }

    _session = UserSession(login: login, tenant: tenant);
    notifyListeners();
  }

  Map<String, String> get sessionHeaders {
    final current = _session;
    if (current == null) {
      throw const ApiException(401, 'Inicia sesion para continuar');
    }

    return {
      'Authorization': 'Bearer ${current.login.accessToken}',
      'X-Tenant-Id': current.tenant.id,
    };
  }

  Future<void> signOut() async {
    final current = _session;
    try {
      if (current != null) {
        await apiClient.request(
          'POST',
          'auth/logout',
          headers: {
            'Authorization': 'Bearer ${current.login.accessToken}',
          },
        );
      }
    } catch (error, stackTrace) {
      developer.log(
        'No se pudo revocar la sesion en el servidor',
        name: 'KrisSoft.Auth',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _session = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    apiClient.close();
    super.dispose();
  }
}
