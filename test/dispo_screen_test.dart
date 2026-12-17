import 'package:appariteur/controllers/disponibilite/child.dart';
import 'package:appariteur/util/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sans token en cache, AuthApi.getDisponibilites() renvoie null sans appel
/// reseau : l'ecran se monte avec un calendrier vide, ce qui suffit a tester
/// la saisie (rien n'est envoye avant "Enregistrer").
Future<void> _pumpScreen(WidgetTester tester,
    {Size size = const Size(430, 1500), double scale = 1.0}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(MaterialApp(
    theme: buildAppTheme(),
    home: MediaQuery(
      data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
      child: const Scaffold(body: DisponibiliteScreen()),
    ),
  ));
  await tester.pumpAndSettle();
}

Finder _calendar() => find.byKey(const Key('dispo-calendar'));

Finder _saveButton() => find.byKey(const Key('dispo-save'));

/// Le libelle du bouton d'enregistrement, ou null s'il n'est pas affiche.
String? _saveLabel(WidgetTester tester) {
  if (_saveButton().evaluate().isEmpty) return null;
  return tester
      .widget<Text>(
          find.descendant(of: _saveButton(), matching: find.byType(Text)))
      .data;
}

/// La case du jour [day] dans la grille du mois affiche.
Finder _dayCell(String day) => find.ancestor(
      of: find.descendant(
          of: _calendar(), matching: find.text(day, skipOffstage: false)),
      matching: find.byType(Stack),
    );

/// Touche le numero d'une date (selection / plage).
Future<void> _tapDay(WidgetTester tester, String day) async {
  await tester.tap(find.descendant(of: _calendar(), matching: find.text(day)));
  await tester.pumpAndSettle();
}

/// Touche le badge M ou S sous la date [day].
Future<void> _tapSlot(WidgetTester tester, String day, String letter) async {
  await tester.tap(find.descendant(
    of: _dayCell(day).first,
    matching: find.bySemanticsLabel(RegExp('^$letter ')),
  ));
  await tester.pumpAndSettle();
}

/// L'etat visuel du badge : true si la lettre est active pour cette date.
bool _slotActive(WidgetTester tester, String day, String letter) {
  final finder = find.descendant(
    of: _dayCell(day).first,
    matching: find.bySemanticsLabel(RegExp('^$letter ')),
  );
  final semantics = tester.widget<Semantics>(finder.first);
  // "inactif" se termine aussi par "actif" : on compare le libelle entier.
  return semantics.properties.label == '$letter actif';
}

/// Amene [finder] a l'ecran. La ListView ne construit que ce qui est visible,
/// et la cible peut se trouver aussi bien plus bas que plus haut : on balaie
/// dans les deux sens (scrollUntilVisible ne va que dans une direction).
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  final list = find.byKey(const Key('dispo-list'));
  for (var i = 0; i < 20 && finder.evaluate().isEmpty; i++) {
    await tester.drag(list, const Offset(0, -200));
    await tester.pumpAndSettle();
  }
  for (var i = 0; i < 40 && finder.evaluate().isEmpty; i++) {
    await tester.drag(list, const Offset(0, 200));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollAndTap(WidgetTester tester, Finder finder) async {
  await _scrollTo(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('les badges M et S sont sous chaque date', (tester) async {
    await _pumpScreen(tester);
    // Un badge M et un badge S par case affichee, meme sans disponibilite.
    expect(find.bySemanticsLabel(RegExp('^M ')), findsWidgets);
    expect(_slotActive(tester, '10', 'M'), isFalse);
    expect(_slotActive(tester, '10', 'S'), isFalse);
  });

  testWidgets('cliquer sur M active le matin pour cette date seulement',
      (tester) async {
    await _pumpScreen(tester);
    await _tapSlot(tester, '10', 'M');

    expect(_slotActive(tester, '10', 'M'), isTrue);
    expect(_slotActive(tester, '10', 'S'), isFalse);
    // Les autres dates ne bougent pas : c'est bien un etat par date.
    expect(_slotActive(tester, '11', 'M'), isFalse);
    expect(_saveLabel(tester), 'Enregistrer 1 jour');
  });

  testWidgets('cliquer sur S active le soir', (tester) async {
    await _pumpScreen(tester);
    await _tapSlot(tester, '10', 'S');
    expect(_slotActive(tester, '10', 'S'), isTrue);
    expect(_slotActive(tester, '10', 'M'), isFalse);
  });

  testWidgets('recliquer sur un badge actif le desactive', (tester) async {
    await _pumpScreen(tester);
    await _tapSlot(tester, '10', 'M');
    expect(_slotActive(tester, '10', 'M'), isTrue);

    await _tapSlot(tester, '10', 'M');
    expect(_slotActive(tester, '10', 'M'), isFalse);
    // Revenu a l'etat du serveur : plus rien a enregistrer.
    expect(_saveLabel(tester), isNull);
  });

  testWidgets('M et S cumulables sur une meme date', (tester) async {
    await _pumpScreen(tester);
    await _tapSlot(tester, '10', 'M');
    await _tapSlot(tester, '10', 'S');
    expect(_slotActive(tester, '10', 'M'), isTrue);
    expect(_slotActive(tester, '10', 'S'), isTrue);
    expect(_saveLabel(tester), 'Enregistrer 1 jour');
  });

  testWidgets('deux dates modifiees comptent pour deux', (tester) async {
    await _pumpScreen(tester);
    await _tapSlot(tester, '10', 'M');
    await _tapSlot(tester, '12', 'S');
    expect(_saveLabel(tester), 'Enregistrer 2 jours');
  });

  group('plage de dates', () {
    testWidgets('M applique le creneau a toute la plage', (tester) async {
      await _pumpScreen(tester);
      await _tapDay(tester, '10');
      await _tapDay(tester, '15');
      await _tapSlot(tester, '12', 'M');

      // 10 -> 15 inclus = 6 jours.
      expect(_saveLabel(tester), 'Enregistrer 6 jours');
      for (final d in ['10', '11', '12', '13', '14', '15']) {
        expect(_slotActive(tester, d, 'M'), isTrue, reason: 'jour $d');
      }
      // Hors plage : inchange.
      expect(_slotActive(tester, '16', 'M'), isFalse);
      expect(_slotActive(tester, '9', 'M'), isFalse);
    });

    testWidgets('recliquer sur M eteint toute la plage', (tester) async {
      await _pumpScreen(tester);
      await _tapDay(tester, '10');
      await _tapDay(tester, '15');
      await _tapSlot(tester, '12', 'M');
      await _tapSlot(tester, '12', 'M');

      expect(_saveLabel(tester), isNull);
      expect(_slotActive(tester, '10', 'M'), isFalse);
      expect(_slotActive(tester, '15', 'M'), isFalse);
    });

    testWidgets('hors plage, le badge ne touche que sa propre date',
        (tester) async {
      await _pumpScreen(tester);
      await _tapDay(tester, '10');
      await _tapDay(tester, '15');
      await _tapSlot(tester, '20', 'M');

      expect(_saveLabel(tester), 'Enregistrer 1 jour');
      expect(_slotActive(tester, '20', 'M'), isTrue);
      expect(_slotActive(tester, '12', 'M'), isFalse);
    });

    testWidgets('le filtre jours ouvres exclut les week-ends', (tester) async {
      await _pumpScreen(tester);
      await _tapDay(tester, '1');
      await _tapDay(tester, '14');
      await _scrollAndTap(tester, find.text('Jours ouvres'));

      // Toute fenetre de 14 jours contient exactement 2 samedis et 2
      // dimanches : il reste 10 jours ouvres.
      await _tapSlot(tester, '1', 'M');
      expect(_saveLabel(tester), 'Enregistrer 10 jours');
    });

    testWidgets('le preset "Cette semaine" couvre 7 jours', (tester) async {
      await _pumpScreen(tester);
      await _scrollAndTap(tester, find.text('Cette semaine'));
      final now = DateTime.now();
      final monday = DateTime(now.year, now.month, now.day - now.weekday + 1);
      await _tapSlot(tester, '${monday.day}', 'M');
      expect(_saveLabel(tester), 'Enregistrer 7 jours');
    });
  });

  testWidgets('annuler les modifications vide le brouillon', (tester) async {
    await _pumpScreen(tester);
    await _tapSlot(tester, '10', 'M');
    expect(_saveLabel(tester), isNotNull);

    await tester.tap(find.byTooltip('Annuler les modifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oui'));
    await tester.pumpAndSettle();

    expect(_saveLabel(tester), isNull);
    expect(_slotActive(tester, '10', 'M'), isFalse);
  });

  testWidgets('changer les horaires ne cree pas de modification a lui seul',
      (tester) async {
    await _pumpScreen(tester);
    await _scrollTo(tester, find.text('07:00'));
    expect(_saveLabel(tester), isNull);
  });

  testWidgets('les horaires sont fixes : taper une heure n\'ouvre rien',
      (tester) async {
    await _pumpScreen(tester);
    // On amene le bas de la carte Horaires a l'ecran : les quatre heures
    // doivent alors etre construites.
    await _scrollTo(tester, find.text('19:00'));

    // Matin 07:00-13:00 et soir 13:00-19:00 sont affiches.
    expect(find.text('07:00'), findsOneWidget);
    expect(find.text('13:00'), findsNWidgets(2));
    expect(find.text('19:00'), findsOneWidget);

    await tester.tap(find.text('07:00'));
    await tester.pumpAndSettle();

    // Aucun selecteur d'heure ne s'ouvre : la carte est informative.
    expect(find.byType(TimePickerDialog), findsNothing);
    expect(
        find.text('Fixes : ils s\'appliquent quand vous activez un creneau.'),
        findsOneWidget);
  });

  group('mise en page', () {
    const sizes = <String, Size>{
      'iPhone SE (320x568)': Size(320, 568),
      'iPhone 8 (375x667)': Size(375, 667),
      'iPhone 15 Pro Max (430x932)': Size(430, 932),
      'iPad (834x1194)': Size(834, 1194),
      'Paysage (844x390)': Size(844, 390),
    };

    for (final entry in sizes.entries) {
      for (final scale in const [1.0, 1.3]) {
        testWidgets('${entry.key} - textScale $scale', (tester) async {
          await _pumpScreen(tester, size: entry.value, scale: scale);

          // Cas le plus dense : une plage de 30 jours, les deux creneaux
          // actifs, donc la barre d'enregistrement affichee.
          await _scrollAndTap(tester, find.text('30 jours'));
          await _scrollTo(tester, _calendar());
          await _tapSlot(tester, '${DateTime.now().day}', 'M');
          await _tapSlot(tester, '${DateTime.now().day}', 'S');
          expect(_saveButton().evaluate(), isNotEmpty);

          // Parcourt toute la page : la ListView ne construit que ce qui est
          // visible, un debordement plus bas passerait sinon inapercu.
          final list = find.byKey(const Key('dispo-list'));
          await tester.drag(list, const Offset(0, -3000));
          await tester.pumpAndSettle();
          await tester.drag(list, const Offset(0, 3000));
          await tester.pumpAndSettle();

          final overflows = <String>[];
          for (Object? e = tester.takeException();
              e != null;
              e = tester.takeException()) {
            if (e.toString().contains('overflowed by')) {
              overflows.add(e.toString());
            }
          }
          expect(overflows, isEmpty,
              reason: '${entry.key} - textScale $scale :\n'
                  '${overflows.join('\n')}');
        });
      }
    }
  });
}
