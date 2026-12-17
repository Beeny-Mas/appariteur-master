import 'package:appariteur/util/app_log.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('masquage des secrets', () {
    test('un jeton JWT et un mot de passe ne sont jamais ecrits', () {
      const jwt =
          'eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9.eyJ1c2VyX2lkIjoyMDkwMywiYXBwYXJpdGV1cl9pZCI6MjAyODJ9.signatureabcdef';
      final texte = AppLog.redact(
          '{"success":true,"token":"$jwt","passwordUser":"motdepasse123"}');

      expect(texte.contains(jwt), isFalse, reason: 'le JWT doit disparaitre');
      expect(texte.contains('motdepasse123'), isFalse);
      expect(texte.contains('<masque>'), isTrue);
    });

    test('un en-tete Authorization est masque', () {
      final texte = AppLog.redact('Authorization: Bearer abc.def.ghi-jkl');
      expect(texte.contains('abc.def.ghi-jkl'), isFalse);
      expect(texte, contains('Bearer <masque>'));
    });

    test('un JWT nu est masque', () {
      final texte = AppLog.redact(
          'recu eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.abcdefg');
      expect(texte.contains('eyJhbGciOiJIUzI1NiJ9'), isFalse);
    });

    test('le contenu utile reste lisible', () {
      final texte = AppLog.redact('{"success":true,"result":[]}');
      expect(texte, '{"success":true,"result":[]}');
    });

    test('un mot de passe dans une chaine classique est masque', () {
      final texte = AppLog.redact('password: "secret123"');
      expect(texte.contains('secret123'), isFalse);
    });
  });
}
