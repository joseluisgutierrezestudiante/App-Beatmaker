import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beatmaker/ui/beatmaker_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('muestra la interfaz del beatmaker', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: BeatmakerScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('MONOLITO BEATS'), findsOneWidget);
    expect(find.text('PADS'), findsOneWidget);
    expect(find.text('Banco 1'), findsOneWidget);
    expect(find.text('1 COMPÁS'), findsOneWidget);
    expect(find.text('120 BPM'), findsOneWidget);
    expect(find.byTooltip('Exportar audio'), findsOneWidget);
    expect(find.byTooltip('Importar audio'), findsOneWidget);
  });

  testWidgets('navega a la biblioteca de muestras y a recordatorios', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BeatmakerScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('SAMPLE'));
    await tester.pumpAndSettle();
    expect(find.text('BIBLIOTECA DE MUESTRAS'), findsOneWidget);
    expect(find.text('kick.wav'), findsWidgets);

    await tester.tap(find.text('MORE'));
    await tester.pumpAndSettle();
    expect(find.text('Recordatorio diario'), findsOneWidget);

    await tester.tap(find.text('SEQ'));
    await tester.pumpAndSettle();
    expect(find.text('SECUENCIADOR'), findsOneWidget);
  });

  testWidgets('activa y desactiva el modo en vivo desde herramientas', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BeatmakerScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    final liveTool = find.byKey(const Key('live-mode-tool'));
    await tester.ensureVisible(liveTool);
    await tester.pumpAndSettle();
    await tester.tap(liveTool);
    await tester.pumpAndSettle();
    expect(find.text('LIVE'), findsOneWidget);
    expect(find.byTooltip('Desactivar modo en vivo'), findsOneWidget);

    await tester.tap(liveTool);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Modo en vivo'), findsOneWidget);
  });

  testWidgets('muestra ocho bancos de la A a la H', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BeatmakerScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    for (final letter in 'ABCDEFGH'.split('')) {
      expect(find.text(letter), findsOneWidget);
    }
    expect(find.text('16 sonidos / 8 bancos'), findsOneWidget);

    await tester.ensureVisible(find.text('H'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('H'));
    await tester.pumpAndSettle();

    expect(find.text('Banco 8'), findsOneWidget);
    expect(find.text('Laser'), findsOneWidget);
  });

  testWidgets('añade patrones y activa el modo canción', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BeatmakerScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('LOOP'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Añadir patrón'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Añadir patrón'));
    await tester.pumpAndSettle();
    expect(find.text('2. Patrón 2'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('song-mode-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('song-mode-switch')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Añade otro patrón'), findsNothing);
  });

  testWidgets('el modo canción pide al menos dos patrones', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BeatmakerScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('LOOP'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('song-mode-switch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('song-mode-switch')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Añade otro patrón'), findsOneWidget);
  });

  testWidgets('renombra un patrón', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: BeatmakerScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('LOOP'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Renombrar o borrar patrón'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Renombrar o borrar patrón'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Renombrar'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Estribillo');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('1. Estribillo'), findsOneWidget);
  });

  testWidgets('deshace y rehace una edición del secuenciador', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BeatmakerScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.text('SEQ'));
    await tester.pumpAndSettle();

    final step = find.byKey(const Key('step-0-0'));
    await tester.ensureVisible(step);
    await tester.pumpAndSettle();

    Color stepColor() {
      final container = tester.widget<Container>(
        find.descendant(of: step, matching: find.byType(Container)).first,
      );
      return (container.decoration! as BoxDecoration).color!;
    }

    final originalColor = stepColor();
    await tester.tap(step);
    await tester.pumpAndSettle();
    final editedColor = stepColor();
    expect(editedColor, isNot(originalColor));

    await tester.ensureVisible(find.byKey(const Key('undo-tool')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('undo-tool')));
    await tester.pumpAndSettle();
    expect(stepColor(), originalColor);

    await tester.tap(find.byKey(const Key('redo-tool')));
    await tester.pumpAndSettle();
    expect(stepColor(), editedColor);
  });
}
