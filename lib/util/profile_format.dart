/// Regles d'affichage et de saisie du profil, partagees par l'ecran
/// "Mon compte", l'ecran de modification et la carte professionnelle, pour
/// que les trois montrent les memes valeurs que l'espace web.
class ProfileFormat {
  ProfileFormat._();

  /// Separe un nom complet en (nom, prenom).
  ///
  /// Meme regle qu'a l'inscription ([UserData.toApiJson]) : le dernier mot est
  /// le nom, ce qui precede est le prenom. "Bienvenu Massou" donne
  /// nom "Massou", prenom "Bienvenu", comme sur l'espace web.
  static (String nom, String prenom) splitName(String? complet) {
    final mots = (complet ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((m) => m.isNotEmpty)
        .toList();
    if (mots.isEmpty) return ('', '');
    if (mots.length == 1) return (mots.first, '');
    return (mots.last, mots.sublist(0, mots.length - 1).join(' '));
  }

  /// Nom complet tel que l'espace web l'affiche : "Prenom Nom".
  static String fullName(String nom, String prenom) =>
      [prenom.trim(), nom.trim()].where((s) => s.isNotEmpty).join(' ');

  /// Met un numero au format international, sans espaces.
  ///
  /// - "06 27 23 72 23"  -> "+33627237223"
  /// - "+330627237223"   -> "+33627237223" (le 0 national en trop est retire)
  /// - "0033627237223"   -> "+33627237223"
  /// Un numero d'un autre pays ("+229...") est garde tel quel.
  static String normalizePhone(String? brut) {
    var tel = (brut ?? '').replaceAll(RegExp(r'[\s.\-()]'), '');
    if (tel.isEmpty) return '';
    if (tel.startsWith('00')) tel = '+${tel.substring(2)}';
    if (tel.startsWith('+330')) tel = '+33${tel.substring(4)}';
    if (tel.startsWith('0') && tel.length == 10) tel = '+33${tel.substring(1)}';
    return tel;
  }

  /// Vrai si le numero (deja normalise) est vide ou a un format plausible :
  /// +33 suivi de 9 chiffres, ou un autre indicatif suivi de 8 a 14 chiffres.
  static bool isValidPhone(String tel) {
    if (tel.isEmpty) return true;
    if (tel.startsWith('+33')) return RegExp(r'^\+33[1-9][0-9]{8}$').hasMatch(tel);
    return RegExp(r'^\+[1-9][0-9]{7,14}$').hasMatch(tel);
  }

  static bool isValidEmail(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());
}
