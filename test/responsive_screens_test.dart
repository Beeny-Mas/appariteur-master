import 'package:appariteur/controllers/loginController/childlogin.dart';
import 'package:appariteur/controllers/profile/profilpage.dart';
import 'package:appariteur/views/carte/cartevue.dart';
import 'package:appariteur/views/chat/chat_view.dart';
import 'package:appariteur/views/contrat/contrabody.dart';
import 'package:appariteur/views/dashboard/dashboard_view.dart';
import 'package:appariteur/views/disponibilite/dispovue.dart';
import 'package:appariteur/views/document/documentbody.dart';
import 'package:appariteur/views/fiche paie/fichevue.dart';
import 'package:appariteur/views/mission/missionvue.dart';
import 'package:appariteur/views/planning/missions_confiees.dart';
import 'package:appariteur/views/planning/planingvue.dart';
import 'package:appariteur/views/profil/profilevue.dart';
import 'package:appariteur/views/pv/pv_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:appariteur/controllers/registerController/childRegister.dart';
import 'package:appariteur/controllers/passwordresetController/passwordreset.dart';
import 'package:appariteur/models/pv.dart';
import 'package:appariteur/views/pv/widgets/pv_card.dart';
import 'package:appariteur/views/pv/widgets/pv_modal.dart';
import 'package:appariteur/views/splash/spash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Tailles couvertes : petit telephone, telephone courant, grand telephone,
/// tablette, et un telephone en paysage.
const sizes = <String, Size>{
  'iPhone SE (320x568)': Size(320, 568),
  'iPhone 8 (375x667)': Size(375, 667),
  'Pixel (411x731)': Size(411, 731),
  'iPhone 15 Pro Max (430x932)': Size(430, 932),
  'iPad (834x1194)': Size(834, 1194),
  'Paysage (844x390)': Size(844, 390),
};

/// Echelles de texte systeme (bornees par le builder de MyApp).
const textScales = <double>[1.0, 1.3];

PvItem _pvItem() => PvItem(
      ligneCmdId: 1,
      date: '2026-07-02',
      hDebut: '08:45',
      hFin: '12:30',
      salle: 'Amphi A - Salle 214 bis',
      lieu: 'ISTEC (Camille BARIL) 128 quai de Jemmapes, 75010 Paris',
      titre: 'Surveillance examen partiel semestre 1',
      client: 'ISTEC - Institut Superieur',
      isSigned: false,
      coSurveillants: [
        CoSurveillant(aid: 1, nomComplet: 'YAO N\'DRI', initials: 'YN'),
        CoSurveillant(aid: 2, nomComplet: 'Camille BARIL', initials: 'CB'),
      ],
    );

Widget _wrap(Widget child) => MaterialApp(
      home: child,
      debugShowCheckedModeBanner: false,
    );

Future<void> _check(
  WidgetTester tester,
  String label,
  Widget Function() build,
) async {
  for (final entry in sizes.entries) {
    for (final scale in textScales) {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: entry.value,
            textScaler: TextScaler.linear(scale),
          ),
          child: _wrap(build()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      // On ne retient que les debordements de mise en page : les erreurs
      // d'environnement (Firebase, reseau) ne concernent pas ce test.
      final errors = <Object>[];
      for (Object? e = tester.takeException(); e != null; e = tester.takeException()) {
        errors.add(e);
      }
      final overflows = errors
          .map((e) => e.toString())
          .where((e) => e.contains('overflowed by'))
          .toList();
      expect(
        overflows,
        isEmpty,
        reason: '$label - ${entry.key} - textScale $scale :\n'
            '${overflows.join('\n')}',
      );
    }
  }
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Onboarding', (t) async => _check(t, 'Onboarding', () => OnboardingScreen()));

  testWidgets('Connexion', (t) async => _check(t, 'Connexion', () => SignInScreen()));

  testWidgets('Inscription', (t) async => _check(t, 'Inscription', () => SignUpScreen()));

  testWidgets('Mot de passe oublie',
      (t) async => _check(t, 'Mot de passe oublie', () => ResetPasswordScreen()));

  testWidgets('Carte PV', (t) async {
    await _check(
      t,
      'Carte PV',
      () => Scaffold(body: ListView(children: [PvCard(pv: _pvItem(), onRemplir: () {})])),
    );
  });

  testWidgets('Modale PV', (t) async {
    await _check(
      t,
      'Modale PV',
      () => Scaffold(body: PvModal(pvItem: _pvItem(), onSaved: () {})),
    );
  });

  // Ecrans alimentes par l'API : sans reseau ils affichent leur etat vide /
  // chargement, ce qui suffit a valider la mise en page.
  testWidgets('Tableau de bord', (t) async => _check(t, 'Tableau de bord', () => const DashboardView()));
  testWidgets('Proces verbaux', (t) async => _check(t, 'Proces verbaux', () => const PvPage()));
  testWidgets('Missions effectuees', (t) async => _check(t, 'Missions effectuees', () => MissionScreen()));
  testWidgets('Missions confiees', (t) async => _check(t, 'Missions confiees', () => const MissionsConfieesScreen()));
  testWidgets('Planning', (t) async => _check(t, 'Planning', () => PlanningScreen()));
  testWidgets('Disponibilites', (t) async => _check(t, 'Disponibilites', () => DispoScreen()));
  testWidgets('Documents', (t) async => _check(t, 'Documents', () => DocumentShild()));
  testWidgets('Contrats', (t) async => _check(t, 'Contrats', () => ContratVue()));
  testWidgets('Fiches de paie', (t) async => _check(t, 'Fiches de paie', () => FicheVue()));
  testWidgets('Carte professionnelle', (t) async => _check(t, 'Carte professionnelle', () => CarteVue()));
  testWidgets('Messagerie', (t) async => _check(t, 'Messagerie', () => const ChatView()));
  testWidgets('Profil', (t) async => _check(t, 'Profil', () => ProfileVue()));
  testWidgets('Mon compte', (t) async => _check(t, 'Mon compte', () => const ProfilePage()));
}
