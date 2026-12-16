import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  static const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const _localBaseUrl = 'http://localhost:3000/api/v1';
  static const _renderBaseUrl =
      'https://sistema-auditoria-i9bg.onrender.com/api/v1';

  static String get _baseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (kIsWeb) {
      final host = Uri.base.host;
      if (host.endsWith('.web.app') || host.endsWith('.firebaseapp.com')) {
        return _renderBaseUrl;
      }
    }
    return _localBaseUrl;
  }

  final http.Client _client;

  Uri _endpoint(String path) {
    final base = _baseUrl.endsWith('/') ? _baseUrl : '$_baseUrl/';
    return Uri.parse(base).resolve(path);
  }

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, String> headers = const {},
  }) async {
    final request = http.Request(method, _endpoint(path))
      ..headers.addAll({
        'Accept': 'application/json',
        if (body != null) 'Content-Type': 'application/json',
        ...headers,
      });

    if (body != null) {
      request.body = jsonEncode(body);
    }

    final response = await http.Response.fromStream(await _client.send(request));
    return _decodeResponse(response);
  }

  Future<Map<String, dynamic>> uploadBytes(
    String path, {
    required String fieldName,
    required String fileName,
    required List<int> bytes,
    Map<String, String> fields = const {},
    Map<String, String> headers = const {},
  }) async {
    final request = http.MultipartRequest('POST', _endpoint(path))
      ..headers.addAll({'Accept': 'application/json', ...headers})
      ..fields.addAll(fields)
      ..files.add(
        http.MultipartFile.fromBytes(fieldName, bytes, filename: fileName),
      );
    final response = await http.Response.fromStream(await _client.send(request));
    return _decodeResponse(response);
  }

  Future<http.Response> download(
    String path, {
    Map<String, String> headers = const {},
  }) async {
    final request = http.Request('GET', _endpoint(path))
      ..headers.addAll({'Accept': '*/*', ...headers});
    final response = await http.Response.fromStream(await _client.send(request));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      _decodeResponse(response);
    }
    return response;
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    if (response.bodyBytes.isEmpty) {
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(response.statusCode, 'No se pudo completar la solicitud');
      }
      return {};
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException(502, 'El servidor devolvio una respuesta no valida');
    }

    if (decoded is! Map<String, dynamic>) {
      throw ApiException(502, 'El servidor devolvio una respuesta no valida');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = decoded['error'];
      final message = error is Map<String, dynamic> && error['message'] is String
          ? error['message'] as String
          : 'No se pudo completar la solicitud';
      throw ApiException(response.statusCode, message);
    }

    return decoded;
  }

  void close() {
    _client.close();
  }
}
