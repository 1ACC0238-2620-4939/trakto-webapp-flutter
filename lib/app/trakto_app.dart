import 'package:flutter/material.dart';
import 'package:trakto_route_flutter/core/theme/trakto_theme.dart';
import 'package:trakto_route_flutter/features/client/data/client_api_service.dart';
import 'package:trakto_route_flutter/features/client/data/client_models.dart';
import 'package:trakto_route_flutter/features/client/presentation/screens/client_auth_screen.dart';
import 'package:trakto_route_flutter/features/client/presentation/screens/client_profile_screen.dart';
import 'package:trakto_route_flutter/features/client/presentation/screens/shipment_detail_screen.dart';
import 'package:trakto_route_flutter/features/client/presentation/screens/shipments_screen.dart';

class TraktoApp extends StatefulWidget {
  const TraktoApp({super.key, this.apiService});

  final ClientApiService? apiService;

  @override
  State<TraktoApp> createState() => _TraktoAppState();
}

class _TraktoAppState extends State<TraktoApp> {
  late final ClientApiService _api;
  bool _ready = false;
  ClientSession? _session;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _api = widget.apiService ?? ClientApiService();
    _init();
  }

  Future<void> _init() async {
    await _api.initialize();
    if (!mounted) return;
    setState(() {
      _session = _api.session;
      _ready = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Trakto Client',
      theme: traktoTheme(Brightness.light),
      darkTheme: traktoTheme(Brightness.dark),
      home: !_ready
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _session == null
              ? ClientAuthScreen(
                  api: _api,
                  onAuthenticated: (s) => setState(() {
                    _session = s;
                    _tabIndex = 0;
                  }),
                )
              : _ClientHomeShell(
                  api: _api,
                  tabIndex: _tabIndex,
                  onSelectTab: (i) => setState(() => _tabIndex = i),
                  onSignedOut: () => setState(() => _session = null),
                ),
    );
  }
}

class _ClientHomeShell extends StatelessWidget {
  const _ClientHomeShell({
    required this.api,
    required this.tabIndex,
    required this.onSelectTab,
    required this.onSignedOut,
  });

  final ClientApiService api;
  final int tabIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onSignedOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trakto Client'),
        actions: [
          TextButton(
            onPressed: () async {
              await api.signOut();
              onSignedOut();
            },
            child: const Text('Salir'),
          ),
        ],
      ),
      body: tabIndex == 0
          ? ShipmentsScreen(
              api: api,
              onUnauthorized: onSignedOut,
              onOpenShipment: (shipment) {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        ShipmentDetailScreen(api: api, shipment: shipment),
                  ),
                );
              },
            )
          : ClientProfileScreen(
              api: api,
              onSignedOut: onSignedOut,
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabIndex,
        onDestinationSelected: onSelectTab,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.local_shipping_outlined),
            selectedIcon: Icon(Icons.local_shipping),
            label: 'Envíos',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
