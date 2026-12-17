import 'dart:io';

import 'package:appariteur/data/apihelper.dart';
import 'package:appariteur/models/planning.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Test de contrat "live" sur les missions confiees.
///
/// Il verifie que l'acceptation d'une mission reste detectable alors que la
/// liste `planning.php` renvoie `accept_statut: null` : l'ecran s'appuie sur
/// `mission.php` (via [AuthApi.getMissionAcceptStatut]) pour sortir une mission
/// deja acceptee de la section "en attente de reponse".
///
/// Desactive par defaut. Pour le lancer :
///
///   APPARITEUR_TOKEN='<jeton>' flutter test test/live_missions_test.dart
void main() {
  final token = Platform.environment['APPARITEUR_TOKEN'];

  setUp(() {
    if (token != null && token.isNotEmpty) {
      SharedPreferences.setMockInitialValues({'token': token});
    }
  });

  test('une mission acceptee cote serveur produit bien une decision', () async {
    final plannings = await AuthApi.getPlanningData();
    expect(plannings, isNotNull, reason: 'planning.php doit repondre');

    final relues = <String, String>{};
    for (final p in plannings!.take(10)) {
      final id = p.prestationId.isNotEmpty ? p.prestationId : p.ligneCmdId;
      if (id.isEmpty) continue;

      final brut = await AuthApi.getMissionAcceptStatut(id);
      if (brut == null || brut.isEmpty) continue; // non decidee, ou appel rate
      relues[id] = brut;
      expect(
        missionDecisionFromAcceptStatut(brut),
        isNotNull,
        reason: 'mission $id : accept_statut "$brut" doit produire une decision',
      );
    }

    // ignore: avoid_print
    print('acceptations relues via mission.php : $relues');
    expect(relues, isNotEmpty,
        reason: 'au moins une mission acceptee attendue sur ce compte');
  }, skip: token == null || token.isEmpty ? 'APPARITEUR_TOKEN non defini' : false);
}
