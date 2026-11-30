import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as raw show Text;
import 'package:trakto_route_flutter/core/i18n/ui_language.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/panel.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/primary_button.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/secondary_text.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/trakto_page.dart';
import 'package:trakto_route_flutter/features/client/data/client_api_service.dart';

class ClientProfileScreen extends StatefulWidget {
  const ClientProfileScreen({
    super.key,
    required this.api,
    required this.onSignedOut,
  });

  final ClientApiService api;
  final VoidCallback onSignedOut;

  @override
  State<ClientProfileScreen> createState() => _ClientProfileScreenState();
}

class _ClientProfileScreenState extends State<ClientProfileScreen> {
  final _givenController = TextEditingController();
  final _paternalController = TextEditingController();
  final _maternalController = TextEditingController();
  late final TextEditingController _urlController;

  bool _loading = false;
  bool _termsBusy = false;
  String? _feedback;
  String? _error;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.api.baseUrl);
    _loadProfile();
  }

  @override
  void dispose() {
    _givenController.dispose();
    _paternalController.dispose();
    _maternalController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final profile = await widget.api.fetchMyProfile();
      if (!mounted) return;
      _givenController.text = profile.givenNames;
      _paternalController.text = profile.paternalSurname;
      _maternalController.text = profile.maternalSurname;
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    setState(() {
      _loading = true;
      _feedback = null;
      _error = null;
    });
    try {
      await widget.api.updateMyProfile(
        givenNames: _givenController.text,
        paternalSurname: _paternalController.text,
        maternalSurname: _maternalController.text,
      );
      if (!mounted) return;
      setState(() => _feedback = 'Perfil actualizado correctamente.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showTermsHistory() async {
    final owner = widget.api.session;
    final server = widget.api.baseUrl;
    bool valid() => mounted && owner != null && identical(owner, widget.api.session) && server == widget.api.baseUrl;
    if (!valid() || _termsBusy) return;
    setState(() { _termsBusy = true; _error = null; });
    try {
      Map<String, dynamic> history;
      try {
        history = await widget.api.fetchTermsHistory();
      } on ClientApiException catch (e) {
        if (e.statusCode != 404) rethrow;
        final legacy = await widget.api.fetchAcceptedTerms();
        if (!valid()) return;
        await _termsDialog('Términos aceptados', legacy == null
          ? 'No existe una aceptación registrada. Historial por versión no disponible en este servidor.'
          : 'Versión ${legacy['version']} · ${UiLanguage.date(legacy['acceptedAt']?.toString() ?? '')}\n\n${legacy['text'] ?? 'Texto no disponible'}');
        return;
      }
      if (!valid()) return;
      if (history['requiresAcceptance'] == true) {
        final current = await widget.api.fetchCurrentTerms(language: UiLanguage.language);
        if (!valid()) return;
        final version = current['version'];
        final language = current['language'];
        final text = current['text'];
        if (version is! String || version != history['currentVersion'] || language != UiLanguage.language || text is! String || text.trim().isEmpty) {
          throw ClientApiException('Los términos cambiaron. Actualiza la consulta antes de aceptar.');
        }
        var checked = false;
        final accept = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Aceptar términos vigentes'),
            content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('Versión $version · $language'), raw.Text(text),
              CheckboxListTile(value: checked, onChanged: (value) => setDialogState(() => checked = value == true),
                title: const Text('He leído y acepto esta versión.')),
            ])),
            actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Ahora no')),
              TextButton(onPressed: checked ? () => Navigator.pop(dialogContext, true) : null, child: const Text('Aceptar'))],
          ),
        ));
        if (!valid()) return;
        if (accept == true) {
          try {
            await widget.api.acceptCurrentTerms(version: version, language: language as String);
          } on ClientApiException catch (e) {
            if (e.statusCode != 409) rethrow;
          }
          if (!valid()) return;
          history = await widget.api.fetchTermsHistory();
          if (!valid()) return;
        }
      }
      final entries = (history['acceptances'] as List).map((a) =>
        '${ui('Versión ' + a['version'].toString())} · ${a['language']}\n${UiLanguage.english ? 'Accepted' : 'Aceptada'}: ${UiLanguage.date(a['acceptedAt']?.toString() ?? '')}\n\n${a['text'] ?? 'Texto no disponible'}').join('\n\n────────\n\n');
      await _termsDialog('Historial de términos', '${UiLanguage.english ? 'Current version' : 'Versión vigente'}: ${history['currentVersion']}\n${ui(history['requiresAcceptance'] == true ? 'Aceptación pendiente' : 'Versión vigente aceptada')}\n\n${entries.isEmpty ? ui('No existen aceptaciones registradas.') : entries}');
    } catch (_) {
      if (valid()) setState(() => _error = 'No se pudo consultar o confirmar la aceptación. Actualiza el historial.');
    } finally {
      if (mounted) setState(() => _termsBusy = false);
    }
  }

  Future<void> _termsDialog(String title, String text) => showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
    title: Text(title), content: SingleChildScrollView(child: raw.Text(text)),
    actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cerrar'))],
  ));

  @override
  Widget build(BuildContext context) {
    final session = widget.api.session;
    return TraktoPage(
      'Mi perfil',
      'Datos del cliente corporativo y configuración de sesión.',
      children: [
        Panel(
          session?.organizationName ?? 'Cliente',
          children: [
            SecondaryText('${session?.email ?? ""} · Rol ${session?.role ?? "CLIENT"}'),
            TextButton(
              onPressed: _termsBusy ? null : _showTermsHistory,
              child: Text(_termsBusy ? 'Consultando...' : 'Consultar términos e historial'),
            ),
            TextField(
              controller: _givenController,
              enabled: !_loading,
              decoration: InputDecoration(labelText: ui('Nombres')),
            ),
            TextField(
              controller: _paternalController,
              enabled: !_loading,
              decoration: InputDecoration(labelText: ui('Apellido paterno')),
            ),
            TextField(
              controller: _maternalController,
              enabled: !_loading,
              decoration: InputDecoration(labelText: ui('Apellido materno')),
            ),
            if (_feedback != null)
              Text(
                _feedback!,
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            PrimaryButton(
              _loading ? 'Guardando...' : 'Guardar cambios',
              onPressed: _loading ? null : _saveProfile,
            ),
            OutlinedButton.icon(
              onPressed: () async {
                await widget.api.signOut();
                widget.onSignedOut();
              },
              icon: const Icon(Icons.logout),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
        Panel(
          'Servidor backend',
          children: [
            TextField(
              controller: _urlController,
              decoration: InputDecoration(labelText: ui('URL del backend')),
            ),
            OutlinedButton(
              onPressed: () async {
                final previousUrl = widget.api.baseUrl;
                await widget.api.updateBaseUrl(_urlController.text);
                if (!mounted) return;
                if (previousUrl != widget.api.baseUrl) {
                  widget.onSignedOut();
                  return;
                }
                setState(() => _feedback = 'URL guardada: ${widget.api.baseUrl}');
              },
              child: const Text('Actualizar servidor'),
            ),
          ],
        ),
      ],
    );
  }
}
