import 'dart:async';

import 'package:appariteur/models/planning.dart';
import 'package:appariteur/views/planning/missions_confiees.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';

Planning _mission({
  String prestationId = '85509',
  String statut = 'À venir',
  String date = '2099-01-01',
  String? acceptStatut,
}) =>
    Planning.fromJson({
      'prestation_id': prestationId,
      'ligne_cmd_id': '22203',
      'name_etabli': 'EXTRA APPARITEUR',
      'lieu': 'Flutter F1',
      'date_raw': date,
      'status': statut,
      'accept_statut': acceptStatut,
    });

/// Deux frames suffisent a laisser passer la chaine async du chargement.
/// On evite pumpAndSettle : l'indicateur de chargement tourne sans fin et la
/// police Google tente un chargement reseau.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

/// L'ecran ne doit jamais afficher une mission deja acceptee parmi les
/// missions "a accepter", meme le temps d'un rendu.
void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    // L'ecran formate les dates en fr_FR ; en test, les donnees de locale ne
    // sont pas chargees par MaterialApp.
    await initializeDateFormatting('fr_FR');
  });

  testWidgets('une mission deja acceptee n\'apparait jamais "en attente"',
      (tester) async {
    final acceptation = Completer<String?>();

    await tester.pumpWidget(MaterialApp(
      home: MissionsConfieesScreen(
        showBackButton: false,
        loadPlannings: () async => [_mission()],
        loadAcceptStatut: (_) => acceptation.future,
      ),
    ));

    // Tant que mission.php n'a pas repondu : chargement, et surtout aucune
    // section "en attente" (c'etait le defaut : la mission s'y affichait puis
    // se corrigeait apres coup).
    await _settle(tester);
    expect(find.text('Missions en attente de réponse'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    acceptation.complete('accepted');
    await _settle(tester);

    expect(find.text('Réponses déjà envoyées'), findsOneWidget);
    expect(find.text('Missions en attente de réponse'), findsNothing);
    expect(find.text('Acceptée'), findsOneWidget);
  });

  testWidgets('une mission sans decision reste dans "en attente"',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: MissionsConfieesScreen(
        showBackButton: false,
        loadPlannings: () async => [_mission(prestationId: '42')],
        loadAcceptStatut: (_) async => '',
      ),
    ));
    await _settle(tester);

    expect(find.text('Missions en attente de réponse'), findsOneWidget);
    expect(find.text('Réponses déjà envoyées'), findsNothing);
    expect(find.text('Accepter'), findsOneWidget);
  });

  testWidgets('une mission refusee cote serveur sort aussi des "en attente"',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: MissionsConfieesScreen(
        showBackButton: false,
        loadPlannings: () async => [_mission(prestationId: '43')],
        loadAcceptStatut: (_) async => 'refused',
      ),
    ));
    await _settle(tester);

    expect(find.text('Missions en attente de réponse'), findsNothing);
    expect(find.text('Réponses déjà envoyées'), findsOneWidget);
    expect(find.text('Refusée'), findsOneWidget);
  });
}

