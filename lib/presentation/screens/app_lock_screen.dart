import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:mindcash_app/presentation/widgets/brand_logo.dart';
import 'package:mindcash_app/presentation/widgets/primary_button.dart';

class AppLockScreen extends StatefulWidget {
  const AppLockScreen({required this.child, super.key});

  final Widget child;

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen>
    with WidgetsBindingObserver {
  final _localAuth = LocalAuthentication();
  var _isUnlocked = false;
  var _isAuthenticating = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _authenticate());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      setState(() => _isUnlocked = false);
      return;
    }

    if (state == AppLifecycleState.resumed && !_isUnlocked) {
      _authenticate();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isUnlocked) {
      return widget.child;
    }

    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandLogo(height: 120),
                  const SizedBox(height: 28),
                  Icon(
                    Icons.lock_outline,
                    size: 44,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Desbloqueie o MindCash',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Use biometria ou a senha do aparelho para acessar seus dados financeiros.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: theme.colorScheme.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: _isAuthenticating
                        ? 'Autenticando...'
                        : 'Desbloquear',
                    icon: Icons.fingerprint,
                    onPressed: _isAuthenticating ? null : _authenticate,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _authenticate() async {
    if (_isAuthenticating || _isUnlocked) {
      return;
    }

    setState(() {
      _isAuthenticating = true;
      _errorMessage = null;
    });

    try {
      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Desbloqueie o MindCash para acessar seus dados.',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _isUnlocked = didAuthenticate;
        _errorMessage = didAuthenticate ? null : 'Autenticação cancelada.';
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage =
            'Não foi possível autenticar. Confira a biometria ou senha do aparelho.';
      });
    } finally {
      if (mounted) {
        setState(() => _isAuthenticating = false);
      }
    }
  }
}
