/// Disponibilite d'un appariteur pour une journee : deux creneaux, Matin et
/// Soir. L'API represente un creneau non renseigne par "00:00" (et non par
/// null), convention conservee ici et dans [toJson].
class Disponibilite {
  final String date; // yyyy-MM-dd
  final String heureDebutMatin;
  final String heureFinMatin;
  final String heureDebutSoir;
  final String heureFinSoir;

  const Disponibilite({
    required this.date,
    required this.heureDebutMatin,
    required this.heureFinMatin,
    required this.heureDebutSoir,
    required this.heureFinSoir,
  });

  /// Journee sans aucun creneau (utilisee pour effacer une disponibilite).
  factory Disponibilite.empty(String date) => Disponibilite(
        date: date,
        heureDebutMatin: kNoTime,
        heureFinMatin: kNoTime,
        heureDebutSoir: kNoTime,
        heureFinSoir: kNoTime,
      );

  static const String kNoTime = '00:00';

  /// Horaires poses quand l'API annonce un creneau actif sans donner d'heures
  /// (format { "matin": true, "soir": false }).
  static const String kDefaultDebutMatin = '07:00';
  static const String kDefaultFinMatin = '13:00';
  static const String kDefaultDebutSoir = '13:00';
  static const String kDefaultFinSoir = '19:00';

  /// [dateFallback] sert quand la date n'est pas dans l'objet mais porte par
  /// la cle qui le contient : { "jours": { "2026-09-02": { "matin": true } } }.
  factory Disponibilite.fromJson(Map<String, dynamic> json,
      {String? dateFallback}) {
    var debutMatin =
        _time(json, const ['heure_debutMatin', 'heure_debut_matin']);
    var finMatin = _time(json, const ['heure_finMatin', 'heure_fin_matin']);
    var debutSoir = _time(json, const ['heure_debutSoir', 'heure_debut_soir']);
    // L'API a livre ce champ avec un H majuscule ; on accepte les deux
    // graphies, sinon la fin de soiree revient vide et le creneau Soir
    // disparait de l'affichage.
    var finSoir = _time(
        json, const ['heure_finSoir', 'Heure_finSoir', 'heure_fin_soir']);

    // Le serveur peut ne renvoyer que deux drapeaux, sans horaires : sans cette
    // conversion la journee serait lue comme vide et rien ne s'afficherait.
    final matin = _flag(json, const ['matin', 'dispo_matin', 'is_matin', 'am']);
    if (matin == true && (debutMatin == kNoTime || finMatin == kNoTime)) {
      debutMatin = kDefaultDebutMatin;
      finMatin = kDefaultFinMatin;
    } else if (matin == false) {
      debutMatin = kNoTime;
      finMatin = kNoTime;
    }

    final soir = _flag(json, const ['soir', 'dispo_soir', 'is_soir', 'pm']);
    if (soir == true && (debutSoir == kNoTime || finSoir == kNoTime)) {
      debutSoir = kDefaultDebutSoir;
      finSoir = kDefaultFinSoir;
    } else if (soir == false) {
      debutSoir = kNoTime;
      finSoir = kNoTime;
    }

    return Disponibilite(
      date: _date(json, dateFallback),
      heureDebutMatin: debutMatin,
      heureFinMatin: finMatin,
      heureDebutSoir: debutSoir,
      heureFinSoir: finSoir,
    );
  }

  static String _date(Map<String, dynamic> json, [String? fallback]) {
    final raw = (json['date'] ??
            json['date_dispo'] ??
            json['jour'] ??
            json['day'] ??
            fallback ??
            '')
        .toString()
        .trim();
    if (raw.isEmpty) return '';
    // Certaines reponses incluent l'heure ("2026-09-01 00:00:00").
    return raw.length >= 10 ? raw.substring(0, 10) : raw;
  }

  /// Lit un drapeau de creneau : true/false, 1/0, "1"/"0", "oui"/"non".
  /// Renvoie null si la cle est absente (l'API donne alors des horaires).
  static bool? _flag(Map<String, dynamic> json, List<String> keys) {
    for (final k in keys) {
      if (!json.containsKey(k) || json[k] == null) continue;
      final v = json[k];
      if (v is bool) return v;
      if (v is num) return v != 0;
      final s = v.toString().trim().toLowerCase();
      if (s.isEmpty) continue;
      if (s == '1' || s == 'true' || s == 'oui' || s == 'yes') return true;
      if (s == '0' || s == 'false' || s == 'non' || s == 'no') return false;
    }
    return null;
  }

  /// Normalise une heure en "HH:mm". Accepte "07:00:00", "7:00", 7, "", null.
  static String _time(Map<String, dynamic> json, List<String> keys) {
    dynamic raw;
    for (final k in keys) {
      if (json[k] != null) {
        raw = json[k];
        break;
      }
    }
    if (raw == null) return kNoTime;
    if (raw is num) return _pad(raw.toInt());
    final s = raw.toString().trim();
    if (s.isEmpty) return kNoTime;
    final parts = s.split(':');
    final h = int.tryParse(parts[0]);
    if (h == null) return kNoTime;
    final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return '${_pad(h)}:${m.toString().padLeft(2, '0')}'.substring(0, 5);
  }

  static String _pad(int h) => h.toString().padLeft(2, '0');

  /// Un creneau compte comme renseigne si ses deux bornes different de "00:00".
  bool get hasMatin =>
      heureDebutMatin != kNoTime && heureFinMatin != kNoTime;

  bool get hasSoir => heureDebutSoir != kNoTime && heureFinSoir != kNoTime;

  bool get isEmpty => !hasMatin && !hasSoir;

  Map<String, dynamic> toJson() => {
        'date': date,
        'heure_debutMatin': heureDebutMatin,
        'heure_finMatin': heureFinMatin,
        'heure_debutSoir': heureDebutSoir,
        'heure_finSoir': heureFinSoir,
      };

  Disponibilite copyWith({
    String? date,
    String? heureDebutMatin,
    String? heureFinMatin,
    String? heureDebutSoir,
    String? heureFinSoir,
  }) {
    return Disponibilite(
      date: date ?? this.date,
      heureDebutMatin: heureDebutMatin ?? this.heureDebutMatin,
      heureFinMatin: heureFinMatin ?? this.heureFinMatin,
      heureDebutSoir: heureDebutSoir ?? this.heureDebutSoir,
      heureFinSoir: heureFinSoir ?? this.heureFinSoir,
    );
  }

  /// Active ou coupe le creneau matin. Activer pose les horaires fournis.
  Disponibilite withMatin(String debut, String fin) =>
      copyWith(heureDebutMatin: debut, heureFinMatin: fin);

  Disponibilite get sansMatin =>
      copyWith(heureDebutMatin: kNoTime, heureFinMatin: kNoTime);

  Disponibilite withSoir(String debut, String fin) =>
      copyWith(heureDebutSoir: debut, heureFinSoir: fin);

  Disponibilite get sansSoir =>
      copyWith(heureDebutSoir: kNoTime, heureFinSoir: kNoTime);

  /// Comparaison par valeur : sert a savoir si une journee a reellement change
  /// par rapport a ce que le serveur a renvoye.
  @override
  bool operator ==(Object other) =>
      other is Disponibilite &&
      other.date == date &&
      other.heureDebutMatin == heureDebutMatin &&
      other.heureFinMatin == heureFinMatin &&
      other.heureDebutSoir == heureDebutSoir &&
      other.heureFinSoir == heureFinSoir;

  @override
  int get hashCode => Object.hash(date, heureDebutMatin, heureFinMatin,
      heureDebutSoir, heureFinSoir);

  @override
  String toString() =>
      'Disponibilite($date, matin: $heureDebutMatin-$heureFinMatin, '
      'soir: $heureDebutSoir-$heureFinSoir)';
}

/// Extrait les journees de la reponse de `disponibilites.php`.
///
/// Forme observee sur l'API : `{ "success": true, "result": [ ... ] }`.
/// Le serveur renvoie aussi "disponibilites + missions du mois" : on accepte
/// donc les enveloppes `data` / `disponibilites`, la liste comme le
/// dictionnaire indexe par date, plutot que de rendre une liste vide (et un
/// calendrier muet) au premier changement de forme.
List<Disponibilite> parseDisponibilites(Map decoded) {
  dynamic brut;
  for (final key in const [
    'disponibilites',
    'dispos',
    'result',
    'data',
    'jours',
    'days'
  ]) {
    if (decoded[key] != null) {
      brut = decoded[key];
      break;
    }
  }
  // Enveloppe { data: { disponibilites: [...], missions: [...] } }.
  if (brut is Map) {
    for (final key in const ['disponibilites', 'dispos', 'jours', 'days']) {
      if (brut[key] != null) {
        brut = brut[key];
        break;
      }
    }
  }

  final out = <Disponibilite>[];
  if (brut is List) {
    for (final e in brut) {
      if (e is Map) {
        out.add(Disponibilite.fromJson(Map<String, dynamic>.from(e)));
      }
    }
  } else if (brut is Map) {
    // Dictionnaire indexe par date : la cle porte le jour.
    brut.forEach((key, value) {
      if (value is Map) {
        out.add(Disponibilite.fromJson(Map<String, dynamic>.from(value),
            dateFallback: key.toString()));
      }
    });
  }
  return out.where((d) => d.date.isNotEmpty).toList();
}
