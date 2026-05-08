import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:app_chicho/main.dart' as app;

/// 🔑 Helper SOLO para tests
Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final end = DateTime.now().add(timeout);

  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 300));
    if (finder.evaluate().isNotEmpty) return;
  }

  throw Exception('Widget no encontrado dentro del tiempo esperado');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Login exitoso', (tester) async {
  await FirebaseAuth.instance.signOut();

  app.main();

  final emailField = find.byKey(const Key('emailField'));
  final passwordField = find.byKey(const Key('passwordField'));
  final loginButton = find.byKey(const Key('loginButton'));

  await pumpUntilFound(tester, emailField);

  await tester.tap(emailField);
  await tester.enterText(emailField, 'diego.acost04@gmail.com');

  await tester.tap(passwordField);
  await tester.enterText(passwordField, '123456');

  await tester.tap(loginButton);

  // 🔥 ESPERAR SOLO LO NECESARIO
  await pumpUntilFound(tester, find.text('Bienvenido'));
});
}