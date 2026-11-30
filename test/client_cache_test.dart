import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trakto_route_flutter/features/client/data/client_api_service.dart';

void main() {
  test('caché aislada al cambiar de usuario y servidor', () async {
    SharedPreferences.setMockInitialValues({});
    var identity = 'a';
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/sign-in')) {
        return http.Response(jsonEncode({'userId': identity, 'organizationId': identity,
          'role': 'CLIENT', 'token': 'test-token', 'email': '$identity@example.test'}), 200);
      }
      return http.Response(jsonEncode([{'tripId': 'trip-$identity'}]), 200);
    });
    final api = ClientApiService(httpClient: client);
    await api.initialize();
    await api.signIn('a@example.test', 'local-test');
    await api.fetchShipments();
    expect((await api.loadCachedShipments()).single.tripId, 'trip-a');
    identity = 'b';
    await api.signIn('b@example.test', 'local-test');
    expect(await api.loadCachedShipments(), isEmpty);
    await api.fetchShipments();
    expect((await api.loadCachedShipments()).single.tripId, 'trip-b');
    await api.updateBaseUrl('http://127.0.0.1:12345');
    expect(api.session, isNull);
    expect(await api.loadCachedShipments(), isEmpty);
  });

  test('caché antigua sin ámbito no se expone', () async {
    SharedPreferences.setMockInitialValues({
      'trakto_client_session_v1': jsonEncode({'userId': 'b', 'organizationId': 'b', 'role': 'CLIENT', 'token': 'test-token'}),
      'trakto_client_shipments_cache_v1': jsonEncode([{'tripId': 'old'}]),
    });
    final api = ClientApiService();
    await api.initialize();
    expect(await api.loadCachedShipments(), isEmpty);
  });
}
