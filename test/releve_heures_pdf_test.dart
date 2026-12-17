import 'dart:io';

import 'package:appariteur/models/missionuser.dart';
import 'package:appariteur/util/releve_heures_pdf.dart';
import 'package:flutter_test/flutter_test.dart';

Mission _m(String date, String etabli, String numCmd, String moment,
        String debut, String fin, String duree, String lieu) =>
    Mission(
      date: DateTime.parse(date),
      etabli: etabli,
      duree: duree,
      moment: moment,
      numCmd: numCmd,
      heureDebut: debut,
      heureFin: fin,
      lieu: lieu,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('genere le releve d heures', () async {
    final missions = [
      _m('2026-08-14', 'Université de Californie à Berkeley (UC Berkeley)',
          '07/2026/03018', 'Matinée', '07:00:00', '11:30:00', '04:30:00',
          'APPARITEUR- 38 Rue Paul Lafargue, Noisy Le Grand — 00'),
      _m('2026-07-20', 'UNIVERSITE LAVAL', '06/2026/02932', 'Matinée',
          '08:30:00', '12:20:00', '03:50:00',
          '38 Rue Paul Lafargue , 93160 Noisy le grand — 00'),
      _m('2026-07-06', 'EMLV - Ecole de Management Léonard de Vinci',
          '06/2026/02979', 'Matinée', '08:00:00', '12:15:00', '04:15:00',
          'EMLV Rattrapage ( SAUVESTRE Carine ) École de Management Léonard de Vinci- 32 Rue des 3 Fontanot, 92000 Nanterre — T301'),
      _m('2026-07-02', 'ISTEC', '06/2026/02977', 'Soirée', '13:15:00',
          '18:00:00', '04:45:00',
          'ISTEC (Camille BARIL) 128 quai de Jemmapes, 75010 Paris — 00'),
      _m('2026-07-02', 'ISTEC', '06/2026/02977', 'Matinée', '08:45:00',
          '12:30:00', '03:45:00',
          'ISTEC (Camille BARIL) 128 quai de Jemmapes, 75010 Paris — 00'),
    ];

    final bytes = await ReleveHeuresPdf.build(
      missions: missions,
      nom: "YAO N'DRI",
      debut: DateTime(2026, 7, 1),
      fin: DateTime(2026, 9, 30),
      totalHeures: '21:05',
      generatedAt: DateTime(2026, 9, 1, 21, 27),
    );

    final out = Platform.environment['RELEVE_OUT'];
    if (out != null) File(out).writeAsBytesSync(bytes);
    expect(bytes.length, greaterThan(1000));
  });
}
