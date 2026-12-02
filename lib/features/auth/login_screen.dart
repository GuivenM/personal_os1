import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/models/app_module.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/i18n.dart';
import '../../core/i18n/text.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _serverController = TextEditingController();

  bool _isSubmitting = false;
  bool _obscurePassword = true;
  bool _signUp = false;

  /// Modules ticked in the sign-up picker (changeable later in More → Choose modules).
  final Set<AppModule> _chosenModules = {
    for (final m in AppModule.catalog)
      if (m.onByDefaultAtSignup) m,
  };
  String? _errorText;
  String? _serverMessage;

  /// `open`, `invite` or `closed`; null while unknown / server unreachable.
  /// "Create an account" is only offered when the server says `open`.
  String? _registrationMode;

  /// The server answered 404 on /auth/config: its API predates sign-ups.
  bool _serverOutdated = false;

  @override
  void initState() {
    super.initState();
    _loadServer();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _serverController.dispose();
    super.dispose();
  }

  Future<void> _loadServer() async {
    final saved = await ref.read(storageServiceProvider).readServerUrl();
    if (mounted) _serverController.text = saved ?? '';
    await _checkServer(silent: true);
  }

  /// Asks the server what it allows; doubles as a "can I reach it?" test.
  Future<void> _checkServer({bool silent = false}) async {
    try {
      final mode = await ref.read(authApiProvider).registrationMode();
      if (!mounted) return;
      setState(() {
        _registrationMode = mode;
        _serverOutdated = false;
        if (mode != 'open') _signUp = false;
        _serverMessage = silent ? null : 'Connected.';
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final outdated = e.statusCode == 404;
      setState(() {
        _registrationMode = null;
        _serverOutdated = outdated;
        _signUp = false;
        _serverMessage = silent
            ? null
            : (outdated ? 'This server is out of date: update the API to allow sign-ups.' : "Can't reach this server.");
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _registrationMode = null;
        _serverOutdated = false;
        _signUp = false;
        _serverMessage = silent ? null : "Can't reach this server.";
      });
    }
  }

  Future<void> _saveServer() async {
    final storage = ref.read(storageServiceProvider);
    final raw = _serverController.text.trim();

    if (raw.isEmpty) {
      await storage.deleteServerUrl(); // back to the built-in server
    } else {
      final url = ApiClient.normalizeUrl(raw);
      if (url == null) {
        setState(() => _serverMessage = 'That does not look like a valid address.');
        return;
      }
      await storage.saveServerUrl(url);
      _serverController.text = url;
    }
    await _checkServer();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    try {
      final auth = ref.read(authServiceProvider.notifier);
      if (_signUp) {
        await auth.register(
          username: _usernameController.text.trim(),
          password: _passwordController.text,
          modules: _chosenModules,
        );
      } else {
        await auth.login(
          username: _usernameController.text.trim(),
          password: _passwordController.text,
        );
      }
      // Navigation is handled by the router redirect once auth state changes.
    } on ApiException catch (e) {
      setState(() => _errorText = e.toString());
    } catch (_) {
      setState(() => _errorText = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset('assets/branding/logo_mark.png', height: 64, width: 64),
                  const SizedBox(height: 16),
                  Text(
                    'Personal OS',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _signUp ? 'Create your account.' : 'Build your life with intention.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: 40),
                  TextFormField(
                    controller: _usernameController,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    decoration: InputDecoration(
                      labelText: tr('Username'),
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (v.isEmpty) return tr('Enter your username');
                      if (_signUp && !RegExp(r'^[A-Za-z0-9_.-]{3,32}$').hasMatch(v)) {
                        return tr('3–32 characters: letters, digits, _ . -');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    textInputAction: _signUp ? TextInputAction.next : TextInputAction.done,
                    autofillHints: [_signUp ? AutofillHints.newPassword : AutofillHints.password],
                    onFieldSubmitted: (_) {
                      if (!_signUp) _submit();
                    },
                    decoration: InputDecoration(
                      labelText: tr('Password'),
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) return tr('Enter your password');
                      if (_signUp && value.length < 8) return tr('At least 8 characters');
                      return null;
                    },
                  ),
                  if (_signUp) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _confirmController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: tr('Confirm password'),
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (value) => value != _passwordController.text ? tr('Passwords do not match') : null,
                    ),
                    Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: EdgeInsets.zero,
                        title: const Text(
                          'What do you want to use?',
                          style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                        ),
                        subtitle: Text(
                          '${_chosenModules.length} of ${AppModule.catalog.length} optional modules · change anytime',
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                        children: [
                          for (final m in AppModule.catalog)
                            CheckboxListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              activeColor: AppColors.violet,
                              value: _chosenModules.contains(m),
                              onChanged: (on) => setState(() => on == true ? _chosenModules.add(m) : _chosenModules.remove(m)),
                              title: Text(m.label),
                              subtitle: Text(m.description, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                            ),
                        ],
                      ),
                    ),
                  ],
                  if (_errorText != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _errorText!,
                      style: const TextStyle(color: AppColors.rouge, fontSize: 13),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _submit,
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                          )
                        : Text(_signUp ? 'Create account' : 'Log in'),
                  ),
                  if (_registrationMode == 'invite' || _registrationMode == 'closed' || _serverOutdated) ...[
                    const SizedBox(height: 12),
                    Text(
                      _serverOutdated
                          ? 'This server does not offer sign-ups yet (the API needs an update).'
                          : (_registrationMode == 'invite'
                              ? 'Sign-ups are by invitation only on this server.'
                              : 'Sign-ups are closed on this server.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                  if (_registrationMode == 'open') ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() {
                                _signUp = !_signUp;
                                _errorText = null;
                              }),
                      child: Text(_signUp ? 'I already have an account' : 'Create an account'),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Theme(
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(bottom: 8),
                      title: const Text('Server', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                      children: [
                        TextField(
                          controller: _serverController,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText: tr('Server address'),
                            hintText: ApiClient.defaultBaseUrl,
                            helperText: tr('Leave empty to use the default server.'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            OutlinedButton(onPressed: _saveServer, child: const Text('Save & test')),
                            const SizedBox(width: 12),
                            if (_serverMessage != null)
                              Expanded(
                                child: Text(_serverMessage!, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
