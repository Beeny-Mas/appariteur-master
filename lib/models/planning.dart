class Planning {
  final String ligneCmdId;
  final String lieu;
  final String salle;
  final String heureDebut;
  final String heureFin;
  final String duree;
  final String nbreAppariteur;
  final String description;
  final String cmdId;
  final String statut;
  final String deletedAt;
  final String createdAt;
  final String updatedAt;
  final String datePres;
  final String matinSoir;
  final String nameEtabli;
  final String prestationId;
  final String eventColor;
  final bool btnCancel;

  /// Reponse de l'appariteur a l'assignation : "accepted" / "refused" quand le
  /// serveur la renvoie. `planning.php` livre encore ce champ a null, mais
  /// `mission.php` le renseigne : on l'expose pour ne pas dependre du seul
  /// libelle [statut], qui reste "A venir" apres acceptation.
  final String acceptStatut;

  Planning({
    required this.ligneCmdId,
    required this.lieu,
    required this.salle,
    required this.heureDebut,
    required this.heureFin,
    required this.duree,
    required this.nbreAppariteur,
    required this.description,
    required this.cmdId,
    required this.statut,
    required this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.datePres,
    required this.matinSoir,
    required this.nameEtabli,
    required this.prestationId,
    required this.eventColor,
    required this.btnCancel,
    this.acceptStatut = '',
  });

  factory Planning.fromJson(Map<String, dynamic> json) {
    return Planning(
      ligneCmdId: (json['ligne_cmd_id'])?.toString() ?? '',
      lieu: (json['lieu'])?.toString() ?? '',
      salle: (json['salle'])?.toString() ?? '',
      heureDebut: (json['hDebut'] ?? json['heure_debut'])?.toString() ?? '',
      heureFin: (json['hFin'] ?? json['heure_fin'])?.toString() ?? '',
      duree: (json['duree'])?.toString() ?? '',
      nbreAppariteur: (json['nbre_appariteur'])?.toString() ?? '',
      description: (json['description'])?.toString() ?? '',
      cmdId: (json['cmd_id'])?.toString() ?? '',
      statut: (json['status'] ?? json['Statut'])?.toString() ?? '',
      deletedAt: (json['deleted_at'])?.toString() ?? '',
      createdAt: (json['created_at'])?.toString() ?? '',
      updatedAt: (json['updated_at'])?.toString() ?? '',
      datePres: (json['date_raw'] ?? json['date'] ?? json['date_pres'])?.toString() ?? '',
      matinSoir: (json['matin_soir'])?.toString() ?? '',
      nameEtabli: (json['name_etabli'])?.toString() ?? '',
      prestationId: (json['prestation_id'])?.toString() ?? '',
      eventColor: (json['eventColor'])?.toString() ?? '',
      btnCancel: json['btnCancel'] ?? false,
      acceptStatut: (json['accept_statut'] ?? json['acceptStatut'] ?? '')
          .toString()
          .trim(),
    );
  }
}

/// Réponse de l'appariteur à une mission qui lui est confiée.
enum MissionDecision { accepted, refused }

/// Traduit un `accept_statut` brut (`"accepted"`, `"refused"`, `"en attente"`…).
/// Renvoie null quand la valeur ne dit rien (vide, absente, inconnue).
MissionDecision? missionDecisionFromAcceptStatut(String? raw) {
  final s = (raw ?? '').toLowerCase().trim();
  if (s.isEmpty) return null;
  if (s.contains('accept')) return MissionDecision.accepted;
  if (s.contains('refus') || s.contains('refuse') || s.contains('declin')) {
    return MissionDecision.refused;
  }
  return null;
}

/// Déduit la décision prise sur [p].
///
/// `accept_statut` fait foi quand le serveur le renseigne (`"accepted"` /
/// `"refused"`). À défaut, on retombe sur le libellé `statut` ("accepté",
/// "confirmé", "refusé", "annulé"). Renvoie null tant que rien n'est décidé :
/// c'est ce cas qui alimente la liste "en attente de réponse".
MissionDecision? missionDecisionOf(Planning p) {
  final fromAccept = missionDecisionFromAcceptStatut(p.acceptStatut);
  if (fromAccept != null) return fromAccept;

  final raw = p.statut.toLowerCase();
  if (raw.contains('accept') || raw.contains('confirm') || raw.contains('valid')) {
    return MissionDecision.accepted;
  }
  if (raw.contains('refus') || raw.contains('annul')) {
    return MissionDecision.refused;
  }
  return null;
}
