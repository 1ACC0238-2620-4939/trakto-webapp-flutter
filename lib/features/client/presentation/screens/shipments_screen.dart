import 'package:flutter/material.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/empty_panel.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/panel.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/secondary_text.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/trakto_page.dart';
import 'package:trakto_route_flutter/features/client/data/client_api_service.dart';
import 'package:trakto_route_flutter/features/client/data/client_models.dart';

class ShipmentsScreen extends StatefulWidget {
  const ShipmentsScreen({
    super.key,
    required this.api,
    required this.onOpenShipment,
    required this.onUnauthorized,
  });

  final ClientApiService api;
  final ValueChanged<ShipmentItem> onOpenShipment;
  final VoidCallback onUnauthorized;

  @override
  State<ShipmentsScreen> createState() => _ShipmentsScreenState();
}

class _ShipmentsScreenState extends State<ShipmentsScreen> {
  static const _statuses = <(String?, String)>[
    (null, 'Todos'),
    ('IN_PROGRESS', 'En curso'),
    ('SCHEDULED', 'Programados'),
    ('COMPLETED', 'Completados'),
    ('CANCELLED', 'Cancelados'),
  ];

  final _searchController = TextEditingController();
  List<ShipmentItem> _shipments = const [];
  String? _statusFilter;
  String _searchQuery = '';
  bool _loading = false;
  bool _fromCache = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final cached = await widget.api.loadCachedShipments();
    if (mounted && cached.isNotEmpty) {
      setState(() {
        _shipments = cached;
        _fromCache = true;
      });
    }
    await _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.api.fetchShipments();
      if (!mounted) return;
      setState(() {
        _shipments = list;
        _fromCache = false;
      });
    } on ClientApiException catch (e) {
      if (e.statusCode == 401) {
        widget.onUnauthorized();
        return;
      }
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<ShipmentItem> get _filtered => filterShipments(
        _shipments,
        statusFilter: _statusFilter,
        query: _searchQuery,
      );

  @override
  Widget build(BuildContext context) {
    final orgName = widget.api.session?.organizationName ?? 'Tu empresa';
    final visible = _filtered;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: TraktoPage(
        'Mis envíos',
        'Despachos autorizados para $orgName (acceso restringido por organización).',
        children: [
          OutlinedButton.icon(
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh),
            label: Text(_loading ? 'Actualizando...' : 'Actualizar envíos'),
          ),
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: const InputDecoration(
              labelText: 'Buscar por origen o destino',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _statuses.map((entry) {
                final selected = _statusFilter == entry.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.$2),
                    selected: selected,
                    onSelected: (_) => setState(() => _statusFilter = entry.$1),
                  ),
                );
              }).toList(),
            ),
          ),
          if (_fromCache)
            const SecondaryText(
              'Mostrando copia local almacenada. Conéctate para refrescar el estado en vivo.',
            ),
          if (_error != null)
            Panel(
              'Aviso de conexión',
              children: [
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ),
          if (visible.isEmpty && !_loading)
            EmptyPanel(
              _shipments.isEmpty
                  ? 'Sin envíos autorizados'
                  : 'Sin envíos con este filtro',
              _shipments.isEmpty
                  ? 'Cuando el transportista asigne un despacho a $orgName, aparecerá aquí.'
                  : 'Prueba otro estado o limpia el texto de búsqueda.',
            )
          else
            ...visible.map(
              (item) => _ShipmentCard(
                item: item,
                onTap: () => widget.onOpenShipment(item),
              ),
            ),
        ],
      ),
    );
  }
}

List<ShipmentItem> filterShipments(
  List<ShipmentItem> items, {
  String? statusFilter,
  String query = '',
}) {
  final q = query.trim().toLowerCase();
  return items.where((item) {
    final matchesStatus = statusFilter == null || item.status == statusFilter;
    final matchesQuery = q.isEmpty ||
        item.originAddress.toLowerCase().contains(q) ||
        item.destinationAddress.toLowerCase().contains(q);
    return matchesStatus && matchesQuery;
  }).toList();
}

String shipmentStatusLabel(String status) {
  switch (status) {
    case 'IN_PROGRESS':
      return 'En curso · Activo';
    case 'SCHEDULED':
      return 'Programado';
    case 'COMPLETED':
      return 'Completado';
    case 'CANCELLED':
      return 'Cancelado';
    default:
      return status;
  }
}

class _ShipmentCard extends StatelessWidget {
  const _ShipmentCard({required this.item, required this.onTap});

  final ShipmentItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = item.progressPercentage ??
        (item.status == 'COMPLETED'
            ? 100
            : item.status == 'IN_PROGRESS'
                ? 50
                : 0);
    return Panel(
      item.originAddress,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Chip(label: Text(shipmentStatusLabel(item.status))),
            Text(
              '$pct%',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ],
        ),
        LinearProgressIndicator(value: pct.clamp(0, 100) / 100.0),
        Text(
          '→ ${item.destinationAddress}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        if (item.distanceKm != null)
          SecondaryText(
            '${item.distanceKm!.toStringAsFixed(1)} km · ${item.durationMinutes ?? 0} min estimados',
          ),
        Align(
          alignment: Alignment.centerRight,
          child: OutlinedButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.map_outlined),
            label: const Text('Ver mapa y detalle'),
          ),
        ),
      ],
    );
  }
}
