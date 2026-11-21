import 'package:flutter_test/flutter_test.dart';
import 'package:pokeclase20263/main.dart';
import 'package:pokeclase20263/screens/auth_screen.dart';

void main() {
  testWidgets('La app arranca en la pantalla de inicio de sesión', (tester) async {
    await tester.pumpWidget(const AppState());

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsWidgets);
  });
}
