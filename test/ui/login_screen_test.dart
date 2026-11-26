import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:beatmaker/ui/login_screen.dart';
import 'package:beatmaker/ui/studio_theme.dart';

void main() {
  testWidgets('adapta el acceso al escritorio y no desborda', (tester) async {
    tester.view.physicalSize = const Size(1173, 613);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: StudioTheme.data,
        home: LoginScreen(
          onLogin: ({required email, required password}) async {
            return null;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Crea. Graba.\nRepite.'), findsOneWidget);
    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('envía credenciales y presenta el error de autenticación', (
    tester,
  ) async {
    String? submittedEmail;
    String? submittedPassword;

    await tester.pumpWidget(
      MaterialApp(
        theme: StudioTheme.data,
        home: LoginScreen(
          onLogin: ({required email, required password}) async {
            submittedEmail = email;
            submittedPassword = password;
            return 'No se pudo conectar con el servidor.';
          },
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const Key('login-email')),
      '  beatmaker@example.com  ',
    );
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'clave-de-prueba',
    );
    await tester.tap(find.text('Entrar al estudio'));
    await tester.pumpAndSettle();

    expect(submittedEmail, 'beatmaker@example.com');
    expect(submittedPassword, 'clave-de-prueba');
    expect(find.text('No se pudo conectar con el servidor.'), findsOneWidget);
  });

  testWidgets('permite mostrar y ocultar la contraseña', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: StudioTheme.data,
        home: LoginScreen(
          onLogin: ({required email, required password}) async {
            return null;
          },
        ),
      ),
    );

    expect(
      tester
          .widget<TextField>(find.byKey(const Key('login-password')))
          .obscureText,
      isTrue,
    );
    await tester.tap(find.byTooltip('Mostrar contraseña'));
    await tester.pump();

    expect(
      tester
          .widget<TextField>(find.byKey(const Key('login-password')))
          .obscureText,
      isFalse,
    );
  });
}
