import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trakto_route_flutter/features/client/data/client_api_service.dart';
import 'client_cache_test.dart' show FakeSessionStorage;

void main() {
  test('consulta y aceptación explícita de términos: 204, historial y duplicado 409', () async {
    SharedPreferences.setMockInitialValues({});
    var accepted = false;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/sign-in')) {
        return http.Response(jsonEncode({'userId':'a','organizationId':'org','role':'CLIENT','token':'test-token'}), 200);
      }
      expect(request.headers['Authorization'], 'Bearer test-token');
      if (request.url.path.endsWith('/history')) {
        return http.Response(jsonEncode({'currentVersion':'fixture-v1','requiresAcceptance':!accepted,'acceptances':accepted ? [{'version':'fixture-v1'}] : []}), 200);
      }
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/iam/terms/accepted');
      expect(jsonDecode(request.body), {'acceptTerms':true,'version':'fixture-v1','language':'es_419'});
      if (accepted) return http.Response('', 409);
      accepted = true;
      return http.Response('', 204);
    });
    final api = ClientApiService(httpClient:client, sessionStorage:FakeSessionStorage());
    await api.initialize();
    await api.signIn('a@example.test','test');
    expect((await api.fetchTermsHistory())['requiresAcceptance'], isTrue);
    await api.acceptCurrentTerms(version:'fixture-v1',language:'es_419');
    expect((await api.fetchTermsHistory())['requiresAcceptance'], isFalse);
    await expectLater(api.acceptCurrentTerms(version:'fixture-v1',language:'es_419'), throwsA(isA<ClientApiException>().having((e)=>e.statusCode,'statusCode',409)));
  });
}
