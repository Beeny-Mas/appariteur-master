import 'package:appariteur/models/user.dart';
import 'package:flutter_test/flutter_test.dart';

/// Verrouille le corps envoye a `POST api/users/register.php`.
///
/// L'endpoint attend exactement : nameUser, nomUser, prenomUser, emailUser,
/// telUser ({ internationalNumber }), sexeUser, passwordUser, datenaisUser,
/// lieunaisUser, paysNaissanceUser, adresseAp, rueAp, codepostalAp, villeAp,
/// paysAp — et repond 201 Created.
void main() {
  group('corps de register.php', () {
    test('tous les champs attendus sont presents', () {
      final payload = UserData(
        name: 'Test Prénom Nom',
        email: 'test@exemple.fr',
        tel: '+33612345678',
        sexe: 'homme',
        password: 'MotDePasse123!',
        datenais: '1990-01-01',
        lieunais: 'Paris',
        paysNaissance: 'France',
        adresse: '1 rue de Test',
        rue: '1 rue de Test',
        codepostal: '75001',
        ville: 'Paris',
        pays: 'France',
      ).toApiJson();

      expect(
        payload.keys,
        containsAll(const [
          'nameUser',
          'nomUser',
          'prenomUser',
          'emailUser',
          'telUser',
          'sexeUser',
          'passwordUser',
          'datenaisUser',
          'lieunaisUser',
          'paysNaissanceUser',
          'adresseAp',
          'rueAp',
          'codepostalAp',
          'villeAp',
          'paysAp',
        ]),
      );
      expect(payload['emailUser'], 'test@exemple.fr');
      expect(payload['paysNaissanceUser'], 'France');
      expect(payload['adresseAp'], '1 rue de Test');
      expect(payload['rueAp'], '1 rue de Test');
      expect(payload['codepostalAp'], '75001');
      expect(payload['villeAp'], 'Paris');
      expect(payload['paysAp'], 'France');
    });

    test('telUser est un objet internationalNumber, pas une chaine', () {
      final payload = UserData(
        name: 'A B',
        tel: '+33612345678',
        password: 'x',
      ).toApiJson();

      expect(payload['telUser'], isA<Map>());
      expect((payload['telUser'] as Map)['internationalNumber'], '+33612345678');
    });

    test('nom et prenom sont deduits du nom complet', () {
      final payload =
          UserData(name: 'Test Prénom Nom', password: 'x').toApiJson();
      expect(payload['nomUser'], 'Nom');
      expect(payload['prenomUser'], 'Test Prénom');
    });

    test('un nom d\'un seul mot ne casse rien', () {
      final payload = UserData(name: 'Massou', password: 'x').toApiJson();
      expect(payload['nomUser'], 'Massou');
      expect(payload['prenomUser'], '');
    });

    test('nom et prenom explicites sont respectes', () {
      final payload = UserData(
        name: 'X Y',
        nom: 'Y',
        prenom: 'X',
        password: 'x',
      ).toApiJson();
      expect(payload['nomUser'], 'Y');
      expect(payload['prenomUser'], 'X');
    });

    test('replis : paysNaissance vers pays, adresseAp vers rue', () {
      final payload = UserData(
        name: 'A',
        rue: '2 rue',
        pays: 'France',
        password: 'x',
      ).toApiJson();
      expect(payload['paysNaissanceUser'], 'France');
      expect(payload['adresseAp'], '2 rue');
    });
  });
}
