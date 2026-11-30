import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:trakto_route_flutter/core/i18n/ui_language.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/panel.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/secondary_text.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/trakto_page.dart';
import 'package:trakto_route_flutter/core/utils/polyline_decoder.dart';
import 'package:trakto_route_flutter/features/client/data/client_api_service.dart';
import 'package:trakto_route_flutter/features/client/data/client_models.dart';
import 'package:trakto_route_flutter/features/client/presentation/screens/shipments_screen.dart';

String displayEventTime(BuildContext context, String raw) {
  return UiLanguage.date(raw);
}

class ShipmentDetailScreen extends StatefulWidget {
  const ShipmentDetailScreen({
    super.key,
    required this.api,
    required this.shipment,
  });

  final ClientApiService api;
  final ShipmentItem shipment;

  @override
  State<ShipmentDetailScreen> createState() => _ShipmentDetailScreenState();
}

class _ShipmentDetailScreenState extends State<ShipmentDetailScreen> {
  ShipmentProgress? _progress;
  List<ShipmentEvent> _events = const [];
  List<ShipmentIncident> _incidents = const [];
  bool _loading = false;
  bool _autoRefresh = false;
  String? _error;
  Timer? _timer;
  final MapController _mapController = MapController();
  final GlobalKey _mapKey = GlobalKey();
  bool _mapReady = false;
  bool _needsFit = true;

  void _fitRoute() {
    if (!_mapReady || !mounted) return;
    final box = _mapKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    final height = MediaQuery.sizeOf(context).height;
    if (top < 0 || top + box.size.height > height) return;
    final p = _progress;
    final points = <LatLng>[
      LatLng(p?.originLatitude ?? widget.shipment.originLatitude,
          p?.originLongitude ?? widget.shipment.originLongitude),
      LatLng(p?.destinationLatitude ?? widget.shipment.destinationLatitude,
          p?.destinationLongitude ?? widget.shipment.destinationLongitude),
      ...PolylineDecoder.decode(p?.routeReference),
    ];
    _mapController.fitCamera(CameraFit.bounds(
      bounds: LatLngBounds.fromPoints(points),
      padding: const EdgeInsets.all(36),
      maxZoom: 14,
    ));
    _needsFit = false;
  }

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _toggleAutoRefresh(bool enabled) {
    _timer?.cancel();
    setState(() => _autoRefresh = enabled);
    if (enabled) {
      _timer = Timer.periodic(const Duration(seconds: 15), (_) => _loadAll());
    }
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.api.fetchProgress(widget.shipment.tripId),
        widget.api.fetchEvents(widget.shipment.tripId),
        widget.api.fetchIncidents(widget.shipment.tripId),
      ]);
      if (!mounted) return;
      setState(() {
        _progress = results[0] as ShipmentProgress;
        _events = results[1] as List<ShipmentEvent>;
        _incidents = results[2] as List<ShipmentIncident>;
      });
      _needsFit = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitRoute());
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _progress;
    final origin = LatLng(
      p?.originLatitude ?? widget.shipment.originLatitude,
      p?.originLongitude ?? widget.shipment.originLongitude,
    );
    final destination = LatLng(
      p?.destinationLatitude ?? widget.shipment.destinationLatitude,
      p?.destinationLongitude ?? widget.shipment.destinationLongitude,
    );
    final lastGps = (p?.lastLatitude != null && p?.lastLongitude != null)
        ? LatLng(p!.lastLatitude!, p.lastLongitude!)
        : null;

    final decoded = PolylineDecoder.decode(p?.routeReference);
    final polylinePoints = decoded.length >= 2 ? decoded : <LatLng>[];
    final center = lastGps ??
        LatLng(
          (origin.latitude + destination.latitude) / 2,
          (origin.longitude + destination.longitude) / 2,
        );
    final status = p?.status ?? widget.shipment.status;
    final pct = p?.progressPercentage ?? widget.shipment.progressPercentage ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle del envío')),
      body: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (_needsFit && notification is ScrollEndNotification) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _fitRoute());
          }
          return false;
        },
        child: TraktoPage(
        widget.shipment.originAddress,
        'Destino: ${widget.shipment.destinationAddress}',
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _loading ? null : _loadAll,
                  icon: const Icon(Icons.refresh),
                  label: Text(_loading ? 'Consultando...' : 'Refrescar ahora'),
                ),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: const Text('Auto 15s'),
                selected: _autoRefresh,
                onSelected: _toggleAutoRefresh,
              ),
            ],
          ),
          if (_error != null)
            Panel(
              'Error de consulta',
              children: [
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ),
          Panel(
            'Estado y progreso',
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Chip(label: Text(shipmentStatusLabel(status))),
                  Text(
                    'Avance $pct%',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
              LinearProgressIndicator(value: pct.clamp(0, 100) / 100.0),
              if (p?.distanceKm != null)
                SecondaryText(
                  'Distancia planificada: ${p!.distanceKm!.toStringAsFixed(1)} km · Duración estimada: ${p.durationMinutes ?? 0} min',
                ),
              if (lastGps != null)
                Text(
                  'Última posición GPS: ${lastGps.latitude.toStringAsFixed(5)}, ${lastGps.longitude.toStringAsFixed(5)} (${displayEventTime(context, p?.lastReportedAt ?? "")})',
                )
              else
                const SecondaryText(
                  'Aún sin posición GPS reportada para este envío.',
                ),
            ],
          ),
          Panel(
            'Mapa de ruta (OpenStreetMap)',
            children: [
              SizedBox(
                key: _mapKey,
                height: 240,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      onMapReady: () {
                        _mapReady = true;
                        WidgetsBinding.instance.addPostFrameCallback((_) => _fitRoute());
                      },
                      initialCenter: center,
                      initialZoom: 7.5,
                      initialCameraFit: CameraFit.bounds(
                        bounds: LatLngBounds.fromPoints([origin, destination]),
                        padding: const EdgeInsets.all(36),
                        maxZoom: 14,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'pe.trako.traktoroute.client',
                      ),
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: polylinePoints,
                            strokeWidth: 4.5,
                            color: const Color(0xFF0073CE),
                          ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: origin,
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.trip_origin,
                              semanticLabel: ui('Origen'),
                              color: Color(0xFF15803D),
                              size: 28,
                            ),
                          ),
                          Marker(
                            point: destination,
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.flag,
                              semanticLabel: ui('Destino'),
                              color: Color(0xFFB91C1C),
                              size: 28,
                            ),
                          ),
                          if (lastGps != null)
                            Marker(
                              point: lastGps,
                              width: 40,
                              height: 40,
                              child: Icon(
                                Icons.local_shipping,
                                semanticLabel: UiLanguage.english ? 'Last GPS position' : 'Última posición GPS',
                                color: Color(0xFFD97706),
                                size: 30,
                              ),
                            ),
                        ],
                      ),
                      const RichAttributionWidget(
                        attributions: [
                          TextSourceAttribution('© OpenStreetMap contributors'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SecondaryText(
                'Verde: origen · Rojo: destino · Ámbar: última ubicación GPS real.',
              ),
              if (polylinePoints.isEmpty)
                const SecondaryText('Ruta vial no disponible para este envío.'),
            ],
          ),
          Panel(
            'Incidencias reportadas (${_incidents.length})',
            children: [
              if (_incidents.isEmpty)
                const SecondaryText(
                  'No existen incidencias registradas para este envío.',
                )
              else
                ..._incidents.map(
                  (inc) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.warning_amber_rounded),
                    title: Text('${inc.title} (${ui(inc.type)} · ${ui(inc.status)})'),
                    subtitle: Text('${inc.description}\n${displayEventTime(context, inc.reportedAt)}'),
                  ),
                ),
            ],
          ),
          Panel(
            'Eventos relevantes (${_events.length})',
            children: [
              if (_events.isEmpty)
                const SecondaryText(
                  'Aún no se registran eventos en la cronología.',
                )
              else
                ..._events.map(
                  (evt) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.timeline),
                    title: Text(evt.title),
                    subtitle: Text('${evt.detail}\n${displayEventTime(context, evt.occurredAt)}'),
                  ),
                ),
            ],
          ),
        ],
      )),
    );
  }
}
