/// Contrat d'un appariteur (GET api/users/contrat.php).
///
/// Tous les champs sont normalises en String a la lecture : l'API renvoie
/// certaines colonnes en nombre (identifiants, nombre d'heures, montant) et
/// d'autres en chaine. Un cast direct faisait echouer tout le parsing avec
/// "type 'int' is not a subtype of type 'String'", et la liste des contrats
/// restait vide sans message d'erreur.
class Contrat {
  final String idContratApp;
  final String appariteurId;
  final String typeContrat;
  final String dateEmbauche;
  final String dateFinContrat;
  final String dateEdition;
  final String disponibilite;
  final String nbrHeure;
  final String montantHeure;
  final String nameFichier;

  Contrat({
    required this.idContratApp,
    required this.appariteurId,
    required this.typeContrat,
    required this.dateEmbauche,
    required this.dateFinContrat,
    required this.dateEdition,
    required this.disponibilite,
    required this.nbrHeure,
    required this.montantHeure,
    required this.nameFichier,
  });

  /// Normalise n'importe quelle valeur JSON (int, double, String, null) en String.
  static String _s(dynamic value) {
    if (value == null) return '';
    if (value is String) return value;
    if (value is double && value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toString();
  }

  /// Lit la premiere cle presente parmi [keys] (l'API a plusieurs graphies).
  static String _pick(Map<String, dynamic> json, List<String> keys) {
    for (final k in keys) {
      if (json.containsKey(k) && json[k] != null) return _s(json[k]);
    }
    return '';
  }

  factory Contrat.fromJson(Map<String, dynamic> json) {
    return Contrat(
      idContratApp: _pick(json, ['Id_contrat_app', 'id_contrat_app', 'id']),
      appariteurId: _pick(json, ['appariteur_id', 'appariteurId']),
      typeContrat: _pick(json, ['TypeContrat', 'type_contrat']),
      dateEmbauche: _pick(json, ['DateEmbauche', 'date_embauche']),
      dateFinContrat: _pick(json, ['DateFinContrat', 'date_fin_contrat']),
      dateEdition: _pick(json, ['DateEdition', 'date_edition']),
      disponibilite: _pick(json, ['Disponibilite', 'disponibilite']),
      nbrHeure: _pick(json, ['nbr_heure', 'nbrHeure']),
      montantHeure: _pick(json, ['montant_heure', 'montantHeure']),
      nameFichier: _pick(json, ['name_fichier', 'nameFichier', 'fichier']),
    );
  }

  /// Identifiant numerique quand l'appelant en a besoin.
  int? get id => int.tryParse(idContratApp);

  num? get nbrHeureValue => num.tryParse(nbrHeure.replaceAll(',', '.'));

  num? get montantHeureValue => num.tryParse(montantHeure.replaceAll(',', '.'));

  @override
  String toString() =>
      'Contrat($idContratApp, $typeContrat, $dateEmbauche -> $dateFinContrat)';
}
