import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trakto_route_flutter/app/trakto_app.dart';
import 'package:trakto_route_flutter/core/utils/polyline_decoder.dart';
import 'package:trakto_route_flutter/features/client/data/client_models.dart';
import 'package:trakto_route_flutter/features/client/presentation/screens/shipments_screen.dart';

void main() {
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
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const TraktoApp());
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
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const TraktoApp());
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
    await tester.tap(find.text('Registrar cuenta cliente'));
    await tester.pump();
    expect(find.textContaining('confirma una contraseña'), findsOneWidget);
  });
}
