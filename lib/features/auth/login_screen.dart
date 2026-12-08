import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/services/auth_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/i18n/i18n.dart';
import '../../core/i18n/text.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _isSubmitting = false;
  bool _obscurePassword = true;

  /// False until we know whether this device has ever had an account.
  bool _ready = false;

  /// The person wants the sign-up form: true on the very first launch of the
  /// app, then whatever they toggle.
  bool _wantsSignUp = false;

  String? _errorText;

  /// `open`, `invite` or `closed`; null while unknown / server unreachable.
  /// Sign-up is only possible when the server says `open`.
  String? _registrationMode;

  /// The server answered 404 on /auth/config: its API predates sign-ups.
  bool _serverOutdated = false;

  /// Sign-up form shown: wanted, and not ruled out by the server.
  bool get _signUp => _wantsSignUp && _registrationMode != 'invite' && _registrationMode != 'closed' && !_serverOutdated;

  @override
  void initState() {
    super.initState();
    _init();
    _checkServer();
  }

  /// First launch ever on this device → straight to sign-up, not log-in.
  Future<void> _init() async {
    final seen = await ref.read(storageServiceProvider).readAccountSeen();
    if (!mounted) return;
    setState(() {
      _wantsSignUp = !seen;
      _ready = true;
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  /// Asks the server what it allows (sign-ups open / invite / closed).
  /// The server address is built into the app, the user never chooses it.
  Future<void> _checkServer() async {
    try {
      final mode = await ref.read(authApiProvider).registrationMode();
      if (!mounted) return;
      setState(() {
        _registrationMode = mode;
        _serverOutdated = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _registrationMode = null;
        _serverOutdated = e.statusCode == 404;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _registrationMode = null;
        _serverOutdated = false;
      });
    }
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
          email: _emailController.text.trim(),
          username: _usernameController.text.trim(),
          password: _passwordController.text,
        );
      } else {
        await auth.login(
          username: _usernameController.text.trim(),
          password: _passwordController.text,
        );
      }
      TextInput.finishAutofillContext(); // offers to save the credentials
      // Navigation is handled by the router redirect once auth state changes.
    } on ApiException catch (e) {
      setState(() => _errorText = e.toString());
    } catch (_) {
      setState(() => _errorText = 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _forgotPassword() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => ForgotPasswordScreen(
          initialEmail: _emailController.text.trim(),
        ),
      ),
    );
    if (changed == true && mounted) {
      setState(() {
        _wantsSignUp = false;
        _passwordController.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Password updated. Log in with your new password.'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Until we know whether this is a first launch, show only the logo: no
    // flash of the log-in form that then turns into the sign-up one.
    if (!_ready) {
      return Scaffold(
        body: Center(child: Image.asset('assets/branding/logo_mark.png', height: 64, width: 64)),
      );
    }

    final signUp = _signUp;
    return Scaffold(
      body: SafeArea(
        // The form is centred when it fits and scrolls when it doesn't (keyboard
        // open). Centring inside a plain scroll view made the content re-centre
        // while the keyboard animated AND scroll to the focused field at the same
        // time: two movements fighting each other, which feels stiff.
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(28, 24, 28, 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
              child: Center(
                child: AutofillGroup(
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
                          signUp ? 'Create your account.' : 'Build your life with intention.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                        const SizedBox(height: 36),
                        if (signUp) ...[
                          TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            autocorrect: false,
                            enableSuggestions: false,
                            decoration: InputDecoration(
                              labelText: tr('Email'),
                              prefixIcon: const Icon(Icons.mail_outline),
                            ),
                            validator: (value) {
                              final v = value?.trim() ?? '';
                              if (v.isEmpty) return tr('Enter your email');
                              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) {
                                return tr('Enter a valid email address');
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                        ],
                        TextFormField(
                          controller: _usernameController,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.none,
                          autofillHints: const [AutofillHints.username],
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: InputDecoration(
                            labelText: tr('Username'),
                            prefixIcon: const Icon(Icons.person_outline),
                          ),
                          validator: (value) {
                            final v = value?.trim() ?? '';
                            if (v.isEmpty) return tr('Enter your username');
                            if (signUp && !RegExp(r'^[A-Za-z0-9_.-]{3,32}$').hasMatch(v)) {
                              return tr('3–32 characters: letters, digits, _ . -');
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: signUp ? TextInputAction.next : TextInputAction.done,
                          autofillHints: [signUp ? AutofillHints.newPassword : AutofillHints.password],
                          onFieldSubmitted: (_) {
                            if (!signUp) _submit();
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
                            if (signUp && value.length < 8) return tr('At least 8 characters');
                            return null;
                          },
                        ),
                        if (signUp) ...[
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _confirmController,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.newPassword],
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: tr('Confirm password'),
                              prefixIcon: const Icon(Icons.lock_outline),
                            ),
                            validator: (value) => value != _passwordController.text ? tr('Passwords do not match') : null,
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
                        if (!signUp) ...[
                          const SizedBox(height: 4),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _isSubmitting ? null : _forgotPassword,
                              child: const Text('Forgot password?'),
                            ),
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
                              : Text(signUp ? 'Create account' : 'Log in'),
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
                                      _wantsSignUp = !_wantsSignUp;
                                      _errorText = null;
                                    }),
                            child: Text(signUp ? 'I already have an account' : 'Create an account'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
