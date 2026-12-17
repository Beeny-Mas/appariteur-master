import 'package:appariteur/util/profile_format.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nom / prenom comme sur l\'espace web', () {
    expect(ProfileFormat.splitName('Bienvenu Massou'), ('Massou', 'Bienvenu'));
    expect(ProfileFormat.splitName('  Jean  Paul Dupont '), ('Dupont', 'Jean Paul'));
    expect(ProfileFormat.splitName('Massou'), ('Massou', ''));
    expect(ProfileFormat.fullName('Massou', 'Bienvenu'), 'Bienvenu Massou');
  });

  test('telephone normalise', () {
    expect(ProfileFormat.normalizePhone('+330627237223'), '+33627237223');
    expect(ProfileFormat.normalizePhone('06 27 23 72 23'), '+33627237223');
    expect(ProfileFormat.normalizePhone('0033627237223'), '+33627237223');
    expect(ProfileFormat.normalizePhone('+22997000000'), '+22997000000');
    expect(ProfileFormat.isValidPhone('+33627237223'), isTrue);
    expect(ProfileFormat.isValidPhone('+3306272372'), isFalse);
    expect(ProfileFormat.isValidPhone(''), isTrue);
  });
}
