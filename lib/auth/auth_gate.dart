import 'dart:async';

import 'package:flutter/material.dart';

import '../ui/login_screen.dart';
import 'auth_controller.dart';
import 'biometric_controller.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.auth,
    required this.studioBuilder,
    this.biometricController,
  });

  final AuthController auth;
  final WidgetBuilder studioBuilder;
  final BiometricController? biometricController;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.auth.bootstrap());
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.auth,
      builder: (context, _) => switch (widget.auth.status) {
        AuthStatus.unknown => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        AuthStatus.authenticated => KeyedSubtree(
          key: ValueKey<String>('session-${widget.auth.sessionKey ?? ''}'),
          child: widget.studioBuilder(context),
        ),
        AuthStatus.unauthenticated => LoginScreen(
          biometricController: widget.biometricController,
          onLocalMode: widget.auth.enterLocalMode,
          onLogin: ({required email, required password}) async {
            final signedIn = await widget.auth.login(
              email: email,
              password: password,
            );
            return signedIn ? null : widget.auth.error;
          },
          onBiometricSuccess: widget.biometricController == null
              ? null
              : () async {
                  final unlocked = await widget.auth.unlockWithStoredToken();
                  return unlocked ? null : widget.auth.error;
                },
        ),
      },
    );
  }
}
