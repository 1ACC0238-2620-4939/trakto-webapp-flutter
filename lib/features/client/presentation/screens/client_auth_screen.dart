import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as raw show Text;
import 'package:trakto_route_flutter/core/i18n/ui_language.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/panel.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/primary_button.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/secondary_text.dart';
import 'package:trakto_route_flutter/core/presentation/widgets/trakto_page.dart';
import 'package:trakto_route_flutter/features/client/data/client_api_service.dart';
import 'package:trakto_route_flutter/features/client/data/client_models.dart';

class ClientAuthScreen extends StatefulWidget {
  const ClientAuthScreen({
    super.key,
    required this.api,
    required this.onAuthenticated,
    this.onLanguageChange,
  });

  final ClientApiService api;
  final ValueChanged<ClientSession> onAuthenticated;
  final VoidCallback? onLanguageChange;

  @override
  State<ClientAuthScreen> createState() => _ClientAuthScreenState();
}

class _ClientAuthScreenState extends State<ClientAuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _nameController = TextEditingController();
  final _orgController = TextEditingController();
  late final TextEditingController _urlController;

  bool _isRegister = false;
  bool _showServer = false;
  bool _busy = false;
  Map<String, dynamic>? _terms;
  bool _acceptedTerms = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: widget.api.baseUrl);
    for (final controller in [_emailController, _passwordController, _confirmPasswordController, _nameController, _orgController]) {
      controller.addListener(_refreshForm);
    }
  }

  void _refreshForm() { if (mounted) setState(() {}); }

  bool get _registerReady => _acceptedTerms && _terms != null &&
      _nameController.text.trim().isNotEmpty && _orgController.text.trim().isNotEmpty &&
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_emailController.text.trim()) &&
      _passwordController.text.length >= 8 && _passwordController.text == _confirmPasswordController.text;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _nameController.dispose();
    _orgController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  bool get _isLocalServer {
    final u = widget.api.baseUrl;
    return u.contains('10.0.2.2') ||
        u.contains('127.0.0.1') ||
        u.contains('localhost');
  }

  Future<void> _submitCredentials() async {
    if (_isRegister && (_nameController.text.trim().isEmpty ||
        _orgController.text.trim().isEmpty ||
        !_emailController.text.trim().contains('@') ||
        _passwordController.text.length < 8 ||
        _passwordController.text != _confirmPasswordController.text)) {
      setState(() => _error = 'Completa los datos y confirma una contraseña de al menos 8 caracteres.');
      return;
    }
    if (_isRegister && (!_acceptedTerms || _terms == null)) {
      setState(() => _error = 'Lee y acepta los términos para registrarte.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = _isRegister
          ? await widget.api.signUp(
              email: _emailController.text,
              password: _passwordController.text,
              fullName: _nameController.text,
              organizationName: _orgController.text,
              termsVersion: _terms!['version'] as String,
              termsLanguage: _terms!['language'] as String,
            )
          : await widget.api.signIn(
              _emailController.text,
              _passwordController.text,
            );
      if (!mounted) return;
      widget.onAuthenticated(session);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showTerms() async {
    try {
      final terms = await widget.api.fetchCurrentTerms(language: UiLanguage.language);
      if (!mounted) return;
      setState(() { _terms = terms; _acceptedTerms = false; });
      await showDialog<void>(context: context, builder: (context) => AlertDialog(
        title: Text('Términos · ${terms['version']}'),
        content: SingleChildScrollView(child: raw.Text(terms['text'] as String)),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cerrar'))],
      ));
    } catch (_) {
      if (mounted) setState(() => _error = 'No se pudieron cargar los términos. Inténtalo de nuevo.');
    }
  }

  Future<void> _submitDemoPin(String pin) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final session = await widget.api.demoPin(pin);
      if (!mounted) return;
      widget.onAuthenticated(session);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Trakto Client · Clientes'), actions: [if (widget.onLanguageChange != null) TextButton(onPressed: _busy ? null : widget.onLanguageChange, child: Text(UiLanguage.english ? 'Español' : 'English'))]),
      body: TraktoPage(
        'Seguimiento de envíos',
        'Portal exclusivo para empresas clientes: consulta tus despachos, mapa en vivo e incidencias.',
        children: [
          Panel(
            _isRegister ? 'Crear cuenta cliente' : 'Iniciar sesión',
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  label: const Text('Segmento Cliente · Flutter'),
                  backgroundColor: colors.primaryContainer,
                ),
              ),
              if (_isRegister) ...[
                TextField(
                  controller: _nameController,
                  enabled: !_busy,
                  decoration: InputDecoration(labelText: ui('Nombre completo')),
                ),
                TextField(
                  controller: _orgController,
                  enabled: !_busy,
                  decoration:
                      InputDecoration(labelText: ui('Empresa cliente')),
                ),
              ],
              TextField(
                controller: _emailController,
                enabled: !_busy,
                keyboardType: TextInputType.emailAddress,
                decoration:
                    InputDecoration(labelText: ui('Correo corporativo')),
              ),
              TextField(
                controller: _passwordController,
                enabled: !_busy,
                obscureText: true,
                decoration: InputDecoration(labelText: ui('Contraseña')),
              ),
              if (_isRegister)
                TextField(
                  controller: _confirmPasswordController,
                  enabled: !_busy,
                  obscureText: true,
                  decoration: InputDecoration(labelText: ui('Confirmar contraseña')),
                ),
              if (_isRegister) ...[
                TextButton(onPressed: _busy ? null : _showTerms, child: const Text('Leer términos y condiciones')),
                Material(color: Colors.transparent, child: CheckboxListTile(
                  value: _acceptedTerms,
                  onChanged: _busy || _terms == null ? null : (value) => setState(() => _acceptedTerms = value ?? false),
                  title: const Text('Acepto los términos y condiciones'),
                  controlAffinity: ListTileControlAffinity.leading,
                )),
              ],
              if (_error != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.errorContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _error!,
                    style: TextStyle(color: colors.error),
                  ),
                ),
              PrimaryButton(
                _busy
                    ? 'Conectando...'
                    : (_isRegister ? 'Registrar cuenta cliente' : 'Ingresar'),
                onPressed: _busy || (_isRegister && !_registerReady) ? null : _submitCredentials,
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _isRegister = !_isRegister;
                          _error = null;
                        }),
                child: Text(
                  _isRegister
                      ? '¿Ya tienes cuenta? Inicia sesión'
                      : '¿Nuevo cliente? Crear cuenta',
                ),
              ),
            ],
          ),
          if (kDebugMode && _isLocalServer)
            Panel(
              'Demostración local (aislamiento multiempresa)',
              children: [
                const SecondaryText(
                  'Disponible solo en entorno local de pruebas. En nube se autentica con correo y contraseña.',
                ),
                OutlinedButton(
                  onPressed: _busy ? null : () => _submitDemoPin('2026'),
                  child: const Text(
                    'Entrar como Andrea Salazar · Logística Andina SAC',
                  ),
                ),
                OutlinedButton(
                  onPressed: _busy ? null : () => _submitDemoPin('7777'),
                  child: const Text(
                    'Entrar como Roberto Quispe · Distribuidora Pacífico SAC',
                  ),
                ),
              ],
            ),
          Panel(
            'Servidor backend',
            children: [
              SecondaryText('Actual: ${widget.api.baseUrl}'),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() => _showServer = !_showServer),
                  child: Text(_showServer ? 'Ocultar configuración' : 'Configurar URL'),
                ),
              ),
              if (_showServer) ...[
                TextField(
                  controller: _urlController,
                  enabled: !_busy,
                  decoration: InputDecoration(
                    labelText: ui('URL del backend'),
                  ),
                ),
                OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          await widget.api.updateBaseUrl(_urlController.text);
                          if (!mounted) return;
                          setState(() => _showServer = false);
                        },
                  child: const Text('Guardar URL'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
