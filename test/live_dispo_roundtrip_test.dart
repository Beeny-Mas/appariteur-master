import 'dart:io';

import 'package:appariteur/data/apihelper.dart';
import 'package:appariteur/models/disponibilites.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Test de contrat "live" : il interroge la vraie API avec un token reel.
///
/// Volontairement desactive par defaut : il exige le reseau et un compte de
/// test. Pour le lancer :
///
///   APPARITEUR_TOKEN='<jeton>' flutter test test/live_dispo_roundtrip_test.dart
///
/// Le second test ecrit une journee (il faut en plus APPARITEUR_LIVE_WRITE=1)
/// sur une date lointaine et verifie qu'elle est relue. C'est ce test qui
/// reproduit le bug : le POST repond 200 sans corps, mais la journee n'est
/// jamais renvoyee par le GET.
void main() {
  final token = Platform.environment['APPARITEUR_TOKEN'];
  final allowWrite = Platform.environment['APPARITEUR_LIVE_WRITE'] == '1';

  setUp(() {
    if (token != null && token.isNotEmpty) {
      SharedPreferences.setMockInitialValues({'token': token});
    }
  });

  test('le GET des disponibilites repond (mois courant)', () async {
    final list = await AuthApi.getDisponibilites(annee: 2026, mois: 9);
    expect(list, isNotNull, reason: 'le GET doit renvoyer une liste, meme vide');
    // ignore: avoid_print
    print('GET 2026-09 -> ${list!.length} jour(s) : $list');
  }, skip: token == null || token.isEmpty
      ? 'APPARITEUR_TOKEN non defini'
      : false);

  test('une journee enregistree est relue', () async {
    const date = '2027-12-31';
    const journee = Disponibilite(
      date: date,
      heureDebutMatin: '07:00',
      heureFinMatin: '13:00',
      heureDebutSoir: '00:00',
      heureFinSoir: '00:00',
    );

    final ok = await AuthApi.sendDisponibilites([journee]);
    expect(ok, isTrue, reason: 'le POST doit signaler une erreur si l\'ecriture echoue');

    final relu = await AuthApi.getDisponibilites(annee: 2027, mois: 12);
    final trouve = relu?.where((d) => d.date == date).toList() ?? const [];
    // ignore: avoid_print
    print('POST puis GET $date -> ${trouve.isEmpty ? "ABSENT" : trouve.first}');
    expect(
      trouve,
      isNotEmpty,
      reason: 'le POST a repondu success mais le GET ne renvoie pas la journee : '
          'l\'ecriture ne persiste pas cote serveur',
    );
  },
      skip: (token == null || token.isEmpty)
          ? 'APPARITEUR_TOKEN non defini'
          : (!allowWrite ? 'APPARITEUR_LIVE_WRITE != 1' : false));
}
