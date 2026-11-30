import 'package:flutter/material.dart' hide Text;
import 'package:trakto_route_flutter/core/i18n/ui_language.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/panel.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/trakto_page.dart';
import 'package:trakto_route_flutter/features/client/data/client_api_service.dart';
import 'package:trakto_route_flutter/features/client/data/client_models.dart';

List<ShipmentIncident> completedTripIncidents(List<ShipmentItem> trips, List<ShipmentIncident> incidents) {
  final ids = trips.where((t) => t.status == 'COMPLETED').map((t) => t.tripId).where((id) => id.isNotEmpty).toSet();
  return incidents.where((i) => ids.contains(i.tripId)).toList();
}

class IncidentHistoryScreen extends StatefulWidget {
  const IncidentHistoryScreen({super.key, required this.api, required this.onOpenShipment});
  final ClientApiService api;
  final ValueChanged<ShipmentItem> onOpenShipment;
  @override
  State<IncidentHistoryScreen> createState() => _IncidentHistoryScreenState();
}

class _IncidentHistoryScreenState extends State<IncidentHistoryScreen> {
  List<ShipmentItem> _trips = const [];
  List<ShipmentIncident> _incidents = const [];
  ClientSession? _loadedSession;
  String? _loadedBase;
  bool _busy = false;
  String? _error;
  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    if (_busy) return;
    final session = widget.api.session;
    final base = widget.api.baseUrl;
    setState(() { _busy = true; _error = null; _trips = []; _incidents = []; _loadedSession = null; _loadedBase = null; });
    try {
      if (session == null) throw ClientApiException('Se requiere iniciar sesión.');
      final trips = await widget.api.fetchShipments();
      if (!identical(session, widget.api.session) || base != widget.api.baseUrl) throw ClientApiException('La sesión cambió.');
      final incidents = await widget.api.fetchIncidentHistory();
      if (!identical(session, widget.api.session) || base != widget.api.baseUrl) throw ClientApiException('La sesión cambió.');
      if (!mounted) return;
      setState(() { _trips = trips; _incidents = completedTripIncidents(trips, incidents); _loadedSession = session; _loadedBase = base; });
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudo consultar el historial autorizado. Vuelve a iniciar sesión si es necesario.');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final sameSession = _loadedSession != null && identical(_loadedSession, widget.api.session) && _loadedBase == widget.api.baseUrl;
    final visible = sameSession ? _incidents : <ShipmentIncident>[];
    final byId = {for (final trip in _trips) trip.tripId: trip};
    return Scaffold(
      appBar: AppBar(title: const Text('Historial de incidencias')),
      body: TraktoPage('Incidencias anteriores', 'Incidencias de tus viajes finalizados.', children: [
        OutlinedButton.icon(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh), label: const Text('Actualizar historial')),
        if (_busy) const LinearProgressIndicator(),
        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (!_busy && _error == null && sameSession && visible.isEmpty) const Text('No existen incidencias históricas registradas.'),
        if (!_busy && _error == null && !sameSession) const Text('Actualiza el historial para verificar la sesión.'),
        for (final incident in visible) Panel(incident.title, children: [
          Text(incident.description),
          Text('${ui(incident.type)} · ${ui(incident.status)}'),
          if (DateTime.tryParse(incident.reportedAt) case final DateTime at)
            Text(UiLanguage.date(at.toIso8601String())),
          if (byId[incident.tripId] case final ShipmentItem trip) ...[
            Text('${trip.originAddress} → ${trip.destinationAddress}'),
            OutlinedButton(onPressed: () => widget.onOpenShipment(trip), child: const Text('Ver detalle del envío')),
          ],
        ]),
      ]),
    );
  }
}
