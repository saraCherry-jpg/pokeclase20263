import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokeclase20263/screens/healing_machine_screen.dart';
import 'package:pokeclase20263/screens/pokemon_center_screen.dart';
import 'package:pokeclase20263/screens/pokemon_selection_screen.dart';

// En una ventana ancha (como Chrome en una laptop), Chansey se dibuja encima del
// panel de diálogo; los botones del panel deben seguir respondiendo.
Future<void> _abrirMenuDeMaquinas(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1890, 870);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const MaterialApp(home: PokemonCenterScreen()));
  for (var i = 0; i < 10 && find.text('>>').evaluate().isNotEmpty; i++) {
    await tester.tap(find.text('>>'));
    await tester.pump(const Duration(seconds: 3));
  }
  expect(find.text('IR A LA MAQUINA DE CURACION'), findsOneWidget);
}

void main() {
  testWidgets('Pantalla ancha: el botón de curación abre la máquina', (tester) async {
    await _abrirMenuDeMaquinas(tester);

    await tester.tap(find.text('IR A LA MAQUINA DE CURACION'));
    await tester.pumpAndSettle();

    expect(find.byType(HealingMachineScreen), findsOneWidget);
  });

  testWidgets('Pantalla ancha: el botón de intercambio abre la selección', (tester) async {
    await _abrirMenuDeMaquinas(tester);

    await tester.tap(find.text('IR A LA MAQUINA DE INTERCAMBIO'));
    await tester.pumpAndSettle();

    expect(find.byType(PokemonSelectionScreen), findsOneWidget);
  });
}
