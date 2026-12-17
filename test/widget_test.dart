// Smoke test de l'ecran de connexion.
//
// (Remplace le test compteur genere par `flutter create`, qui ne correspondait
// a aucun ecran de l'application et echouait donc systematiquement.)

import 'package:appariteur/controllers/loginController/childlogin.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('L\'ecran de connexion s\'affiche', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home: SignInScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(SignInScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
