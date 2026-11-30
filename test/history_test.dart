import 'package:flutter_test/flutter_test.dart';
import 'package:trakto_route_flutter/features/client/data/client_models.dart';
import 'package:trakto_route_flutter/features/client/presentation/screens/shipments_screen.dart';
import 'package:trakto_route_flutter/features/client/presentation/screens/incident_history_screen.dart';

ShipmentItem trip(String id, String status, String origin) => ShipmentItem(
  tripId: id, originAddress: origin, originLatitude: -12.0, originLongitude: -77.0,
  destinationAddress: 'Lima', destinationLatitude: -12.1, destinationLongitude: -77.1,
  status: status, scheduledAt: '2026-11-30T10:00:00Z',
);
ShipmentIncident incident(String tripId) => ShipmentIncident(
  incidentId: 'inc-$tripId', tripId: tripId, type: 'DELAY', status: 'RESOLVED',
  title: 'Prueba', description: 'Dato sintético', reportedAt: '2026-11-30T10:00:00Z',
);
void main() {
  final trips = [trip('a', 'COMPLETED', 'Callao'), trip('b', 'IN_PROGRESS', 'Callao'), trip('c', 'COMPLETED', 'Ica')];
  test('historial contiene solo finalizados y conserva filtro de texto', () {
    expect(filterShipments(trips, completedOnly: true).map((t) => t.tripId), ['a', 'c']);
    expect(filterShipments(trips, completedOnly: true, query: 'callao').map((t) => t.tripId), ['a']);
    expect(filterShipments(trips, completedOnly: true, query: 'sin coincidencia'), isEmpty);
  });
  test('historial de incidencias excluye activos y viajes no incluidos', () {
    final result = completedTripIncidents(trips, [incident('a'), incident('b'), incident('foreign'), incident('')]);
    expect(result.map((i) => i.tripId), ['a']);
    expect(completedTripIncidents([], [incident('a')]), isEmpty);
  });
  test('contrato de incidencia conserva tripId', () {
    expect(ShipmentIncident.fromJson({'tripId': 'a'}).tripId, 'a');
  });
}
