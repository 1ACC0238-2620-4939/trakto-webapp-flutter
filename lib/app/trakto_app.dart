import 'package:flutter/material.dart' hide Text;
import 'package:trakto_route_flutter/core/i18n/ui_language.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
    final preferences = await SharedPreferences.getInstance();
    UiLanguage.language = preferences.getString(UiLanguage.preferenceKey) == 'es_419' ? 'es_419' : 'en_US';
    await _api.initialize();
    if (!mounted) return;
    setState(() {
      _session = _api.session;
      _ready = true;
    });
  }

  Future<void> _toggleLanguage() async {
    final next = UiLanguage.english ? 'es_419' : 'en_US';
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(UiLanguage.preferenceKey, next);
    if (mounted) setState(() => UiLanguage.language = next);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      key: ValueKey(UiLanguage.language),
      debugShowCheckedModeBanner: false,
      title: 'Trakto Client',
      theme: traktoTheme(Brightness.light),
      darkTheme: traktoTheme(Brightness.dark),
      home: !_ready
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _session == null
              ? ClientAuthScreen(
                  api: _api,
                  onLanguageChange: _toggleLanguage,
                  onAuthenticated: (s) => setState(() {
                    _session = s;
                    _tabIndex = 0;
                  }),
                )
              : _ClientHomeShell(
                  api: _api,
                  onLanguageChange: _toggleLanguage,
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
    required this.onLanguageChange,
    required this.tabIndex,
    required this.onSelectTab,
    required this.onSignedOut,
  });

  final ClientApiService api;
  final VoidCallback onLanguageChange;
  final int tabIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onSignedOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Trakto Client'),
        actions: [
          TextButton(onPressed: onLanguageChange, child: Text(UiLanguage.english ? "Español" : "English")),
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
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.local_shipping_outlined),
            selectedIcon: Icon(Icons.local_shipping),
            label: ui('Envíos'),
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: ui('Perfil'),
          ),
        ],
      ),
    );
  }
}
