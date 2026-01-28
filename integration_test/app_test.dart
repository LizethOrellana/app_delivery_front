import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:delivery_app/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('End-to-end tests', () {
    testWidgets('Login flow test', (tester) async {
      await tester.pumpWidget(const DeliveryApp());
      await tester.pumpAndSettle();

      // Find login screen elements
      expect(find.text('Delivery App'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(2));
      expect(find.text('Iniciar Sesión'), findsOneWidget);

      // Enter credentials
      await tester.enterText(find.byType(TextFormField).first, 'testuser');
      await tester.enterText(find.byType(TextFormField).last, 'password123');
      
      // Tap login button
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pumpAndSettle();
    });

    testWidgets('Navigate to register screen', (tester) async {
      await tester.pumpWidget(const DeliveryApp());
      await tester.pumpAndSettle();

      // Tap register link
      await tester.tap(find.text('¿No tienes cuenta? Regístrate'));
      await tester.pumpAndSettle();

      // Verify register screen
      expect(find.text('Registro'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<dynamic>), findsOneWidget);
    });

    testWidgets('Form validation test', (tester) async {
      await tester.pumpWidget(const DeliveryApp());
      await tester.pumpAndSettle();

      // Tap login without filling fields
      await tester.tap(find.text('Iniciar Sesión'));
      await tester.pumpAndSettle();

      // Should show validation errors
      expect(find.text('Requerido'), findsWidgets);
    });
  });
}
