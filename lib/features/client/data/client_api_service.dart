import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trakto_route_flutter/features/client/data/client_models.dart';

class ClientApiException implements Exception {
  ClientApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ClientApiService {
  ClientApiService({http.Client? httpClient})
      : _client = httpClient ?? http.Client();

  static const String defaultBackendUrl = String.fromEnvironment(
    'TRAKTO_BACKEND_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );

  static const _keySession = 'trakto_client_session_v1';
  static const _keyBaseUrl = 'trakto_client_backend_url_v1';
  static const _keyShipmentsCache = 'trakto_client_shipments_cache_v1';

  final http.Client _client;
  ClientSession? _session;
  String _baseUrl = defaultBackendUrl;

  ClientSession? get session => _session;
  String get baseUrl => _baseUrl;

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_keyBaseUrl);
    if (savedUrl != null && savedUrl.trim().isNotEmpty) {
      _baseUrl = _normalizeUrl(savedUrl);
    } else {
      _baseUrl = _normalizeUrl(defaultBackendUrl);
    }
    final rawSession = prefs.getString(_keySession);
    if (rawSession != null && rawSession.isNotEmpty) {
      try {
        _session = ClientSession.fromJson(
          jsonDecode(rawSession) as Map<String, dynamic>,
        );
      } catch (_) {
        _session = null;
      }
    }
  }

  Future<void> updateBaseUrl(String rawUrl) async {
    final normalized = _normalizeUrl(rawUrl);
    if (normalized != _baseUrl) await signOut();
    _baseUrl = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBaseUrl, normalized);
  }

  Future<ClientSession> signIn(String email, String password) async {
    final body = await _postJson(
      '/api/v1/iam/sign-in',
      {'email': email.trim(), 'password': password},
      authenticated: false,
    );
    return _acceptClientSession(body);
  }

  Future<ClientSession> signUp({
    required String email,
    required String password,
    required String fullName,
    required String organizationName,
    required String termsVersion,
    required String termsLanguage,
  }) async {
    final body = await _postJson(
      '/api/v1/iam/sign-up',
      {
        'email': email.trim(),
        'password': password,
        'fullName': fullName.trim(),
        'role': 'CLIENT',
        'organizationName': organizationName.trim(),
        'acceptTerms': true,
        'termsVersion': termsVersion,
        'termsLanguage': termsLanguage,
      },
      authenticated: false,
    );
    return _acceptClientSession(body);
  }

  Future<Map<String, dynamic>> fetchCurrentTerms() =>
      _getJsonObject('/api/v1/iam/terms/current?language=es_419');

  Future<Map<String, dynamic>?> fetchAcceptedTerms() async {
    final res = await _send(() => _client.get(
        Uri.parse('$_baseUrl/api/v1/iam/terms/accepted'), headers: _headers()));
    if (res.statusCode == 204) return null;
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<ClientSession> demoPin(String pin) async {
    final body = await _postJson(
      '/api/v1/iam/demo-pin',
      {'pin': pin.trim()},
      authenticated: false,
    );
    return _acceptClientSession(body);
  }

  Future<void> signOut() async {
    _session = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keySession);
    await prefs.remove(_keyShipmentsCache);
  }

  Future<List<ShipmentItem>> fetchShipments() async {
    final scope = _cacheScope();
    if (scope == null) throw ClientApiException('Se requiere una sesión de cliente.');
    final data = await _getJsonList('/api/v1/trips');
    final items = data
        .map((e) => ShipmentItem.fromJson(e as Map<String, dynamic>))
        .toList();
    final prefs = await SharedPreferences.getInstance();
    if (_cacheScope() == scope) {
      await prefs.setString(_keyShipmentsCache, jsonEncode({
        'scope': scope,
        'items': items.map((e) => e.toJson()).toList(),
      }));
    }
    return items;
  }

  Future<List<ShipmentItem>> loadCachedShipments() async {
    final scope = _cacheScope();
    if (scope == null) return const [];
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyShipmentsCache);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final cached = jsonDecode(raw);
      if (cached is! Map<String, dynamic> || cached['scope'] != scope || cached['items'] is! List) return const [];
      final list = cached['items'] as List<dynamic>;
      return list
          .map((e) => ShipmentItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<ShipmentProgress> fetchProgress(String tripId) async {
    final json = await _getJsonObject('/api/v1/trips/$tripId/progress');
    return ShipmentProgress.fromJson(json);
  }

  Future<List<ShipmentEvent>> fetchEvents(String tripId) async {
    final list = await _getJsonList('/api/v1/trips/$tripId/events');
    return list
        .map((e) => ShipmentEvent.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<ShipmentIncident>> fetchIncidents(String tripId) async {
    final list = await _getJsonList('/api/v1/incidents?tripId=$tripId');
    return list
        .map((e) => ShipmentIncident.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ClientProfile> fetchMyProfile() async {
    final json = await _getJsonObject('/api/v1/profiles/me');
    return ClientProfile.fromJson(json);
  }

  Future<ClientProfile> updateMyProfile({
    required String givenNames,
    required String paternalSurname,
    required String maternalSurname,
  }) async {
    final json = await _patchJson('/api/v1/profiles/me', {
      'givenNames': givenNames.trim(),
      'paternalSurname': paternalSurname.trim(),
      'maternalSurname': maternalSurname.trim(),
    });
    return ClientProfile.fromJson(json);
  }

  Future<ClientSession> _acceptClientSession(Map<String, dynamic> body) async {
    final parsed = ClientSession.fromJson(body);
    if (parsed.token.isEmpty) {
      throw ClientApiException('El servidor no devolvió un token válido.');
    }
    if (parsed.role != 'CLIENT') {
      throw ClientApiException(
        'Esta aplicación es exclusiva para clientes. Los transportistas deben usar la aplicación Android nativa.',
      );
    }
    final prefs = await SharedPreferences.getInstance();
    if (_session?.userId != parsed.userId || _session?.organizationId != parsed.organizationId) {
      await prefs.remove(_keyShipmentsCache);
    }
    _session = parsed;
    await prefs.setString(_keySession, jsonEncode(parsed.toJson()));
    return parsed;
  }

  String? _cacheScope() {
    final s = _session;
    if (s == null || s.userId.isEmpty || s.organizationId.isEmpty) return null;
    return jsonEncode([_baseUrl, s.userId, s.organizationId]);
  }

  Map<String, String> _headers({bool authenticated = true}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (authenticated && _session != null && _session!.token.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${_session!.token}';
    }
    return headers;
  }

  Future<Map<String, dynamic>> _getJsonObject(String path) async {
    final res = await _send(
      () => _client.get(Uri.parse('$_baseUrl$path'), headers: _headers()),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<List<dynamic>> _getJsonList(String path) async {
    final res = await _send(
      () => _client.get(Uri.parse('$_baseUrl$path'), headers: _headers()),
    );
    return jsonDecode(res.body) as List<dynamic>;
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> payload, {
    bool authenticated = true,
  }) async {
    final res = await _send(
      () => _client.post(
        Uri.parse('$_baseUrl$path'),
        headers: _headers(authenticated: authenticated),
        body: jsonEncode(payload),
      ),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _patchJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final res = await _send(
      () => _client.patch(
        Uri.parse('$_baseUrl$path'),
        headers: _headers(),
        body: jsonEncode(payload),
      ),
    );
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    try {
      final res = await call().timeout(const Duration(seconds: 15));
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return res;
      }
      String serverMsg = 'Error del servidor (HTTP ${res.statusCode}).';
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic> && decoded['message'] != null) {
          serverMsg = decoded['message'].toString();
        }
      } catch (_) {}
      if (res.statusCode == 401) {
        await signOut();
      }
      throw ClientApiException(serverMsg, statusCode: res.statusCode);
    } on ClientApiException {
      rethrow;
    } catch (_) {
      throw ClientApiException(
        'No se pudo conectar con el servidor ($_baseUrl). Verifica la red o la URL configurada.',
      );
    }
  }

  static String _normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return defaultBackendUrl;
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}
