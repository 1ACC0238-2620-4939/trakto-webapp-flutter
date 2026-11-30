import 'package:flutter/material.dart';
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
              onPressed: () async {
                try {
                  final terms = await widget.api.fetchAcceptedTerms();
                  if (!context.mounted) return;
                  await showDialog<void>(context: context, builder: (context) => AlertDialog(
                    title: const Text('Términos aceptados'),
                    content: SingleChildScrollView(child: Text(terms == null
                        ? 'No existe una aceptación registrada.'
                        : 'Versión ${terms['version']} · ${terms['acceptedAt']}\n\n${terms['text']}')),
                    actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar'))],
                  ));
                } catch (_) {
                  if (context.mounted) setState(() => _error = 'No se pudieron consultar los términos aceptados.');
                }
              },
              child: const Text('Consultar términos aceptados'),
            ),
            TextField(
              controller: _givenController,
              enabled: !_loading,
              decoration: const InputDecoration(labelText: 'Nombres'),
            ),
            TextField(
              controller: _paternalController,
              enabled: !_loading,
              decoration: const InputDecoration(labelText: 'Apellido paterno'),
            ),
            TextField(
              controller: _maternalController,
              enabled: !_loading,
              decoration: const InputDecoration(labelText: 'Apellido materno'),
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
              decoration: const InputDecoration(labelText: 'URL del backend'),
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
