import 'dart:async';

import 'package:flutter/material.dart';

import '../auth/biometric_controller.dart';
import 'studio_palette.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onLogin,
    this.biometricController,
    this.onBiometricSuccess,
    this.onBiometricEnroll,
    this.allowBiometricUnlock,
    this.onLocalMode,
  });

  final Future<String?> Function({
    required String email,
    required String password,
  })
  onLogin;
  final BiometricController? biometricController;
  final Future<String?> Function()? onBiometricSuccess;
  final Future<String?> Function()? onBiometricEnroll;
  final bool? allowBiometricUnlock;
  final VoidCallback? onLocalMode;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _obscurePassword = true;
  bool _enrollBiometrics = false;

  @override
  void initState() {
    super.initState();
    final biometric = widget.biometricController;
    if (biometric != null) {
      unawaited(biometric.checkAvailability());
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy) return;
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _error = 'Escribe tu correo y contraseña para continuar.';
      });
      return;
    }

    setState(() {
      _error = null;
      _busy = true;
    });

    if (_enrollBiometrics && widget.onBiometricEnroll != null) {
      final enrollmentError = await widget.onBiometricEnroll!();
      if (!mounted) return;
      if (enrollmentError != null) {
        setState(() {
          _busy = false;
          _error = enrollmentError;
        });
        return;
      }
    }

    final error = await widget.onLogin(email: email, password: password);
    if (!mounted) return;

    setState(() {
      _busy = false;
      _error = error;
    });
  }

  Future<void> _authenticateBiometric() async {
    final biometric = widget.biometricController;
    final onSuccess = widget.onBiometricSuccess;
    if (biometric == null || onSuccess == null || biometric.isBusy) return;

    final verified = await biometric.authenticate();
    if (!verified || !mounted) return;

    final error = await onSuccess();
    if (!mounted) return;
    setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [StudioPalette.surface, StudioPalette.canvasDeep],
                ),
              ),
            ),
          ),
          Positioned(
            top: -180,
            right: -150,
            child: IgnorePointer(
              child: Container(
                width: 500,
                height: 500,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      StudioPalette.accent.withValues(alpha: 0.18),
                      StudioPalette.accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -220,
            left: -180,
            child: IgnorePointer(
              child: Container(
                width: 520,
                height: 520,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      StudioPalette.acid.withValues(alpha: 0.08),
                      StudioPalette.acid.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 900;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: constraints.maxWidth >= 600 ? 40 : 20,
                    vertical: 32,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: isWide ? 1080 : 460,
                      ),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) => Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(0, 14 * (1 - value)),
                            child: child,
                          ),
                        ),
                        child: isWide
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: _buildBrandSection(compact: false),
                                  ),
                                  const SizedBox(width: 48),
                                  SizedBox(
                                    width: 400,
                                    child: _buildLoginCard(),
                                  ),
                                ],
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _buildBrandSection(compact: true),
                                  const SizedBox(height: 28),
                                  _buildLoginCard(),
                                ],
                              ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandSection({required bool compact}) {
    if (compact) {
      return Column(
        children: [
          _buildBrandLockup(centered: true),
          const SizedBox(height: 10),
          const Text(
            'ESTUDIO DE BEATS · 16 PASOS',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.6,
              color: StudioPalette.textDim,
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildBrandLockup(centered: false),
        const SizedBox(height: 48),
        const Text(
          'Crea. Graba.\nRepite.',
          style: TextStyle(
            fontSize: 48,
            height: 1.05,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.6,
            color: StudioPalette.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Tu espacio para construir ritmos, explorar sonidos y dar forma a tus ideas.',
          style: TextStyle(
            fontSize: 15,
            height: 1.7,
            color: StudioPalette.textMuted,
          ),
        ),
        const SizedBox(height: 28),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _buildFeatureChip(Icons.grid_view_rounded, '16 PASOS'),
            _buildFeatureChip(Icons.graphic_eq_rounded, 'ESTUDIO DE BEATS'),
          ],
        ),
      ],
    );
  }

  Widget _buildBrandLockup({required bool centered}) {
    return Row(
      mainAxisSize: centered ? MainAxisSize.min : MainAxisSize.max,
      children: [
        Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [StudioPalette.accentAlt, StudioPalette.accent],
            ),
            borderRadius: BorderRadius.circular(19),
            boxShadow: [
              BoxShadow(
                color: StudioPalette.accent.withValues(alpha: 0.35),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(Icons.graphic_eq, size: 32, color: Colors.white),
        ),
        const SizedBox(width: 16),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'MONOLITO',
              style: TextStyle(
                fontSize: 22,
                height: 1.1,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: StudioPalette.textPrimary,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'BEATS',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 5,
                color: StudioPalette.accentAlt,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFeatureChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: StudioPalette.surfaceRaised,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: StudioPalette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: StudioPalette.accentAlt),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: StudioPalette.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: StudioPalette.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: StudioPalette.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x44000000),
            blurRadius: 44,
            offset: Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: StudioPalette.accentSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              'ACCESO A TU ESTUDIO',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
                color: StudioPalette.accentAlt,
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Bienvenido de nuevo',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: StudioPalette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Inicia sesión para continuar creando.',
            style: TextStyle(
              fontSize: 13,
              height: 1.5,
              color: StudioPalette.textMuted,
            ),
          ),
          const SizedBox(height: 24),
          AutofillGroup(
            child: Column(
              children: [
                TextField(
                  key: const Key('login-email'),
                  controller: _emailController,
                  enabled: !_busy,
                  keyboardType: TextInputType.emailAddress,
                  textCapitalization: TextCapitalization.none,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'Correo electrónico',
                    hintText: 'tu@correo.com',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const Key('login-password'),
                  controller: _passwordController,
                  enabled: !_busy,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _login(),
                  autofillHints: const [AutofillHints.password],
                  decoration: InputDecoration(
                    labelText: 'Contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _obscurePassword
                          ? 'Mostrar contraseña'
                          : 'Ocultar contraseña',
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 14),
            _buildErrorMessage(_error!),
          ],
          const SizedBox(height: 20),
          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: _busy ? null : _login,
              child: _busy
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 10),
                        Text('Conectando...'),
                      ],
                    )
                  : const Text('Entrar al estudio'),
            ),
          ),
          if (widget.biometricController != null) ...[
            const SizedBox(height: 12),
            _buildBiometricControls(),
          ],
          if (widget.onLocalMode != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('local-mode-button'),
              onPressed: _busy ? null : widget.onLocalMode,
              icon: const Icon(Icons.offline_bolt_outlined),
              label: const Text('Entrar en modo local'),
            ),
            const SizedBox(height: 6),
            const Text(
              'Sin servidor. Ideal para presentar el estudio.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: StudioPalette.textDim),
            ),
          ],
          const SizedBox(height: 20),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 14,
                color: StudioPalette.textDim,
              ),
              SizedBox(width: 7),
              Flexible(
                child: Text(
                  'Tu sesión se almacena de forma segura.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: StudioPalette.textDim),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: StudioPalette.errorSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: StudioPalette.error.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline,
            size: 17,
            color: StudioPalette.error,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: StudioPalette.errorText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBiometricControls() {
    return AnimatedBuilder(
      animation: widget.biometricController!,
      builder: (context, _) {
        final biometric = widget.biometricController!;
        if (!biometric.canShowButton) return const SizedBox.shrink();

        final canEnroll = widget.onBiometricEnroll != null;
        final canUnlock = widget.allowBiometricUnlock ?? true;
        if (!canEnroll && !canUnlock) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (canEnroll)
              CheckboxListTile(
                key: const Key('biometric-enroll-toggle'),
                value: _enrollBiometrics,
                dense: true,
                contentPadding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                title: const Text(
                  'Activar desbloqueo biométrico',
                  style: TextStyle(fontSize: 12),
                ),
                onChanged: _busy
                    ? null
                    : (value) =>
                        setState(() => _enrollBiometrics = value ?? false),
              ),
            if (canUnlock)
              OutlinedButton.icon(
                key: const Key('biometric-unlock-button'),
                onPressed: biometric.isBusy || _busy
                    ? null
                    : _authenticateBiometric,
                icon: const Icon(Icons.fingerprint),
                label: Text(
                  biometric.isAuthenticating
                      ? 'Verificando biometría...'
                      : 'Entrar con biometría',
                ),
              ),
            if (biometric.message != null) ...[
              const SizedBox(height: 7),
              Text(
                biometric.message!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: StudioPalette.textMuted,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
