import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trakto_route_flutter/app/trakto_app.dart';
import 'package:trakto_route_flutter/core/utils/polyline_decoder.dart';
import 'package:trakto_route_flutter/features/client/data/client_models.dart';
import 'package:trakto_route_flutter/features/client/presentation/screens/shipments_screen.dart';
import 'package:trakto_route_flutter/features/client/presentation/screens/client_auth_screen.dart';
import 'package:trakto_route_flutter/features/client/data/client_api_service.dart';
import 'package:trakto_route_flutter/features/client/data/session_storage.dart';
import 'package:trakto_route_flutter/features/client/presentation/screens/shipment_detail_screen.dart';

// Widget tests run without an Android engine/Keystore. Never use this fake in production.
class _WidgetSessionStorage implements SessionStorage {
  String? _value;
  @override
  Future<String?> read() async => _value;
  @override
  Future<void> write(String value) async { _value = value; }
  @override
  Future<void> clear() async { _value = null; }
}

ClientApiService _widgetApi() => ClientApiService(
  sessionStorage: _WidgetSessionStorage(),
  httpClient: MockClient((request) async {
    throw StateError('Unexpected HTTP request in authentication widget test: ${request.method}');
  }),
);

void main() {
  testWidgets('Default language is English and Spanish selector works', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(TraktoApp(apiService: _widgetApi()));
    await tester.pumpAndSettle();
    expect(find.text('Shipment tracking'), findsOneWidget);
    await tester.tap(find.text('Español'));
    await tester.pumpAndSettle();
    expect(find.text('Seguimiento de envíos'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('trakto_ui_language_v1'), 'es_419');
  });

  testWidgets('Fechas de eventos no muestran formato ISO y conservan valores inválidos', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Column(children: [
      Text(displayEventTime(context, '2026-11-30T06:29:12Z')),
      Text(displayEventTime(context, 'fecha desconocida')),
    ]))));
    expect(find.textContaining('2026-11-30T'), findsNothing);
    expect(find.text('fecha desconocida'), findsOneWidget);
  });
  test('ShipmentProgress lee la geometría del contrato y el alias anterior', () {
    expect(ShipmentProgress.fromJson({'encodedPolyline': 'abc'}).routeReference, 'abc');
    expect(ShipmentProgress.fromJson({'routeReference': 'legacy'}).routeReference, 'legacy');
  });
  test('PolylineDecoder decodifica una polilínea válida', () {
    final points = PolylineDecoder.decode('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
    expect(points.length, 3);
    expect(points.first.latitude, closeTo(38.5, 0.01));
    expect(points.last.longitude, closeTo(-126.453, 0.01));
  });

  test('filterShipments filtra por estado y texto', () {
    const items = [
      ShipmentItem(
        tripId: '1',
        originAddress: 'Puerto del Callao, Lima',
        originLatitude: -12.05,
        originLongitude: -77.11,
        destinationAddress: 'Terminal Terrestre, Ica',
        destinationLatitude: -14.06,
        destinationLongitude: -75.72,
        status: 'IN_PROGRESS',
        scheduledAt: '2026-11-29T10:00:00Z',
      ),
      ShipmentItem(
        tripId: '2',
        originAddress: 'Santa Anita, Lima',
        originLatitude: -12.04,
        originLongitude: -76.97,
        destinationAddress: 'Parque Industrial, Trujillo',
        destinationLatitude: -8.11,
        destinationLongitude: -79.02,
        status: 'SCHEDULED',
        scheduledAt: '2026-11-30T10:00:00Z',
      ),
    ];

    expect(filterShipments(items, statusFilter: 'IN_PROGRESS').length, 1);
    expect(filterShipments(items, query: 'trujillo').first.tripId, '2');
  });

  testWidgets(
    'App cliente inicia en autenticación y no expone pantallas de transportista',
    (tester) async {
      SharedPreferences.setMockInitialValues({'trakto_ui_language_v1': 'es_419'});
      await tester.pumpWidget(TraktoApp(apiService: _widgetApi()));
      await tester.pumpAndSettle();

      expect(find.text('Seguimiento de envíos'), findsOneWidget);
      expect(find.text('Segmento Cliente · Flutter'), findsOneWidget);
      // Carrier management screens must NOT appear in client app
      expect(find.text('Conductores'), findsNothing);
      expect(find.text('Camiones'), findsNothing);
      expect(find.text('Nuevo viaje'), findsNothing);
    },
  );

  testWidgets('Registro rechaza contraseñas distintas antes de enviar', (tester) async {
    SharedPreferences.setMockInitialValues({'trakto_ui_language_v1': 'es_419'});
    await tester.pumpWidget(TraktoApp(apiService: _widgetApi()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('¿Nuevo cliente? Crear cuenta'));
    await tester.tap(find.text('¿Nuevo cliente? Crear cuenta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre completo'), 'Usuario de prueba');
    await tester.enterText(find.widgetWithText(TextField, 'Empresa cliente'), 'Empresa de prueba');
    await tester.enterText(find.widgetWithText(TextField, 'Correo corporativo'), 'prueba@example.org');
    await tester.enterText(find.widgetWithText(TextField, 'Contraseña'), 'clave12345');
    await tester.enterText(find.widgetWithText(TextField, 'Confirmar contraseña'), 'otra12345');
    await tester.ensureVisible(find.text('Registrar cuenta cliente'));
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Registrar cuenta cliente')).onPressed, isNull);
  });

  testWidgets('Registro exige aceptación y se deshabilita al desmarcar', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = ClientApiService(httpClient: MockClient((request) async => http.Response(
      '{"version":"v1","language":"es_419","text":"Términos de prueba"}', 200)));
    await tester.pumpWidget(MaterialApp(home: ClientAuthScreen(api: api, onAuthenticated: (_) {})));
    await tester.tap(find.text('¿Nuevo cliente? Crear cuenta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Nombre completo'), 'Usuario de prueba');
    await tester.enterText(find.widgetWithText(TextField, 'Empresa cliente'), 'Empresa de prueba');
    await tester.enterText(find.widgetWithText(TextField, 'Correo corporativo'), 'prueba@example.org');
    await tester.enterText(find.widgetWithText(TextField, 'Contraseña'), 'clave12345');
    await tester.enterText(find.widgetWithText(TextField, 'Confirmar contraseña'), 'clave12345');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Leer términos y condiciones'));
    await tester.tap(find.text('Leer términos y condiciones'));
    await tester.pumpAndSettle();
    expect(find.text('Términos de prueba'), findsOneWidget);
    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(FilledButton, 'Registrar cuenta cliente');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
  });
}
