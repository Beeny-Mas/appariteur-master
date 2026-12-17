import 'package:appariteur/views/widgets/addonglobal/app_drawer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Le menu lateral enveloppe ses entrees dans un `Material` local.
///
/// Auparavant, `tileColor` pose sur un `ListTile` a l'interieur du Container
/// colore du Drawer declenchait l'avertissement Flutter :
/// "ListTile background color or ink splashes may be invisible".
/// Un widget test echoue des qu'une FlutterError est rapportee : ce test virera
/// donc au rouge si l'avertissement revient.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('le menu lateral ne declenche aucun avertissement',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: AppDrawer(selectedRoute: 'reporting'),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Reporting'), findsOneWidget);
    expect(find.text('Deconnexion'), findsOneWidget);
  });
}
