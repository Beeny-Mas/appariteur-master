import 'package:appariteur/models/dispo_selection.dart';
import 'package:appariteur/models/disponibilites.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('daysBetween', () {
    test('inclut les deux bornes', () {
      final days = daysBetween(DateTime(2026, 3, 2), DateTime(2026, 3, 5));
      expect(days.map((d) => d.day), [2, 3, 4, 5]);
    });

    test('une seule date', () {
      expect(
          daysBetween(DateTime(2026, 3, 2), DateTime(2026, 3, 2)), hasLength(1));
    });

    test('bornes inversees : la plage reste valide', () {
      final days = daysBetween(DateTime(2026, 3, 5), DateTime(2026, 3, 2));
      expect(days.map((d) => d.day), [2, 3, 4, 5]);
    });

    test('traverse un changement de mois', () {
      final days = daysBetween(DateTime(2026, 1, 30), DateTime(2026, 2, 2));
      expect(days.map(dayKey),
          ['2026-01-30', '2026-01-31', '2026-02-01', '2026-02-02']);
    });

    test('traverse le passage a l\'heure d\'ete sans perdre de jour', () {
      // En France, l'heure d'ete 2026 commence le 29 mars : cette journee ne
      // fait que 23 h. Incrementer par Duration(days: 1) decalerait toutes les
      // dates suivantes d'une heure et casserait les comparaisons.
      final days = daysBetween(DateTime(2026, 3, 27), DateTime(2026, 3, 31));
      expect(days.map(dayKey), [
        '2026-03-27',
        '2026-03-28',
        '2026-03-29',
        '2026-03-30',
        '2026-03-31',
      ]);
      for (final d in days) {
        expect(d.hour, 0, reason: 'chaque date doit etre a minuit');
      }
    });

    test('traverse le retour a l\'heure d\'hiver', () {
      final days = daysBetween(DateTime(2026, 10, 24), DateTime(2026, 10, 27));
      expect(days.map(dayKey),
          ['2026-10-24', '2026-10-25', '2026-10-26', '2026-10-27']);
    });

    test('annee bissextile', () {
      final days = daysBetween(DateTime(2028, 2, 27), DateTime(2028, 3, 1));
      expect(days.map(dayKey),
          ['2028-02-27', '2028-02-28', '2028-02-29', '2028-03-01']);
    });

    test('un mois entier', () {
      expect(daysBetween(DateTime(2026, 9, 1), DateTime(2026, 9, 30)),
          hasLength(30));
    });

    test('jours ouvres d\'une semaine', () {
      final semaine = daysBetween(DateTime(2026, 8, 31), DateTime(2026, 9, 6));
      final ouvres = semaine.where((d) => d.weekday <= 5).map(dayKey);
      expect(ouvres, [
        '2026-08-31',
        '2026-09-01',
        '2026-09-02',
        '2026-09-03',
        '2026-09-04',
      ]);
    });
  });

  group('heures', () {
    test('format envoye a l\'API', () {
      expect(formatApiTime(const TimeOfDay(hour: 7, minute: 0)), '07:00');
      expect(formatApiTime(const TimeOfDay(hour: 13, minute: 30)), '13:30');
      expect(formatApiTime(const TimeOfDay(hour: 0, minute: 0)), '00:00');
    });

    test('relecture d\'une heure de l\'API', () {
      expect(parseApiTime('07:00'), const TimeOfDay(hour: 7, minute: 0));
      expect(parseApiTime('7:5'), const TimeOfDay(hour: 7, minute: 5));
      expect(parseApiTime('19:00:00'), const TimeOfDay(hour: 19, minute: 0));
    });

    test('creneaux par defaut : M 7h-13h, S 13h-19h', () {
      expect(formatApiTime(DispoDefaults.startMorning), '07:00');
      expect(formatApiTime(DispoDefaults.endMorning), '13:00');
      expect(formatApiTime(DispoDefaults.startEvening), '13:00');
      expect(formatApiTime(DispoDefaults.endEvening), '19:00');
    });
  });

  group('Disponibilite : bascule des creneaux', () {
    Disponibilite jour() => Disponibilite.empty('2026-09-01');

    test('activer le matin ne touche pas le soir', () {
      final d = jour().withMatin('07:00', '13:00');
      expect(d.hasMatin, isTrue);
      expect(d.hasSoir, isFalse);
      expect(d.toJson(), {
        'date': '2026-09-01',
        'heure_debutMatin': '07:00',
        'heure_finMatin': '13:00',
        'heure_debutSoir': '00:00',
        'heure_finSoir': '00:00',
      });
    });

    test('les deux creneaux cumulables', () {
      final d = jour().withMatin('07:00', '13:00').withSoir('13:00', '19:00');
      expect(d.hasMatin, isTrue);
      expect(d.hasSoir, isTrue);
    });

    test('couper le matin remet ses bornes a 00:00 et garde le soir', () {
      final d =
          jour().withMatin('07:00', '13:00').withSoir('13:00', '19:00').sansMatin;
      expect(d.hasMatin, isFalse);
      expect(d.hasSoir, isTrue);
      expect(d.toJson()['heure_debutMatin'], '00:00');
      expect(d.toJson()['heure_finSoir'], '19:00');
    });

    test('couper les deux revient a une journee vide', () {
      final d = jour()
          .withMatin('07:00', '13:00')
          .withSoir('13:00', '19:00')
          .sansMatin
          .sansSoir;
      expect(d.isEmpty, isTrue);
      expect(d, jour());
    });

    test('egalite par valeur : sert a detecter un retour a l\'etat serveur', () {
      final serveur = Disponibilite.fromJson({
        'date': '2026-09-01',
        'heure_debutMatin': '07:00',
        'heure_finMatin': '13:00',
      });
      final apresAllerRetour = serveur.sansMatin.withMatin('07:00', '13:00');
      expect(apresAllerRetour, serveur);
      expect(serveur.sansMatin, isNot(serveur));
    });
  });

  group('Disponibilite : lecture de l\'API', () {
    test('normalise les heures renvoyees', () {
      final d = Disponibilite.fromJson({
        'date': '2026-09-01 00:00:00',
        'heure_debutMatin': '7:00',
        'heure_finMatin': '13:00:00',
        'heure_debutSoir': '',
        'heure_finSoir': null,
      });
      expect(d.date, '2026-09-01');
      expect(d.heureDebutMatin, '07:00');
      expect(d.heureFinMatin, '13:00');
      expect(d.heureDebutSoir, '00:00');
      expect(d.heureFinSoir, '00:00');
      expect(d.hasMatin, isTrue);
      expect(d.hasSoir, isFalse);
    });

    test('accepte Heure_finSoir avec un H majuscule', () {
      final d = Disponibilite.fromJson({
        'date': '2026-09-01',
        'heure_debutSoir': '13:00',
        'Heure_finSoir': '19:00',
      });
      expect(d.heureFinSoir, '19:00');
      expect(d.hasSoir, isTrue);
    });

    test('accepte aussi la graphie snake_case', () {
      final d = Disponibilite.fromJson({
        'date': '2026-09-01',
        'heure_debut_soir': '13:00',
        'heure_fin_soir': '19:00',
      });
      expect(d.hasSoir, isTrue);
    });

    test('journee entierement vide', () {
      final d = Disponibilite.fromJson({'date': '2026-09-01'});
      expect(d.isEmpty, isTrue);
    });

    test('une borne a 00:00 suffit a invalider le creneau', () {
      final d = Disponibilite.fromJson({
        'date': '2026-09-01',
        'heure_debutMatin': '07:00',
        'heure_finMatin': '00:00',
      });
      expect(d.hasMatin, isFalse);
    });

    test('drapeaux matin/soir sans horaires : horaires par defaut', () {
      final d = Disponibilite.fromJson({
        'date': '2026-09-02',
        'matin': true,
        'soir': false,
      });
      expect(d.hasMatin, isTrue);
      expect(d.heureDebutMatin, '07:00');
      expect(d.heureFinMatin, '13:00');
      expect(d.hasSoir, isFalse);
    });

    test('drapeaux numeriques ou textuels acceptes', () {
      final d = Disponibilite.fromJson({
        'date': '2026-09-02',
        'matin': 0,
        'soir': '1',
      });
      expect(d.hasMatin, isFalse);
      expect(d.hasSoir, isTrue);
      expect(d.heureDebutSoir, '13:00');
      expect(d.heureFinSoir, '19:00');
    });

    test('un drapeau a false l\'emporte sur des horaires renvoyes', () {
      final d = Disponibilite.fromJson({
        'date': '2026-09-02',
        'matin': false,
        'heure_debutMatin': '07:00',
        'heure_finMatin': '13:00',
      });
      expect(d.hasMatin, isFalse);
    });

    test('horaires explicites prioritaires sur les valeurs par defaut', () {
      final d = Disponibilite.fromJson({
        'date': '2026-09-02',
        'matin': true,
        'heure_debutMatin': '08:30',
        'heure_finMatin': '12:00',
      });
      expect(d.heureDebutMatin, '08:30');
      expect(d.heureFinMatin, '12:00');
    });

    test('date portee par la cle du dictionnaire (dateFallback)', () {
      final d = Disponibilite.fromJson(
        {'matin': true, 'soir': true},
        dateFallback: '2026-09-02',
      );
      expect(d.date, '2026-09-02');
      expect(d.hasMatin, isTrue);
      expect(d.hasSoir, isTrue);
    });

    test('aller-retour JSON stable', () {
      const source = {
        'date': '2026-09-01',
        'heure_debutMatin': '07:00',
        'heure_finMatin': '13:00',
        'heure_debutSoir': '13:00',
        'heure_finSoir': '19:00',
      };
      expect(Disponibilite.fromJson(source).toJson(), source);
    });
  });
}
