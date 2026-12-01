import 'dart:async';

import 'package:flutter/foundation.dart';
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
  bool _enrollBiometrics = false;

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
          allowBiometricUnlock: widget.auth.canLock,
          onBiometricEnroll: widget.biometricController == null ||
                  widget.auth.biometricEnabled
              ? null
              : () async {
                  final biometric = widget.biometricController!;
                  final verified = await biometric.authenticate();
                  if (verified) {
                    _enrollBiometrics = true;
                    return null;
                  }
                  return biometric.message ??
                      'No se pudo verificar la biometría.';
                },
          onLocalMode: kDebugMode ? widget.auth.enterLocalMode : null,
          onLogin: ({required email, required password}) async {
            final enroll = _enrollBiometrics;
            _enrollBiometrics = false;
            final signedIn = await widget.auth.login(
              email: email,
              password: password,
              enableBiometrics: enroll,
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
