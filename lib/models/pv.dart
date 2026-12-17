class PvResponse {
  final bool success;
  final PvStats? stats;
  final int count;
  final List<PvItem> data;

  PvResponse({
    required this.success,
    this.stats,
    required this.count,
    required this.data,
  });

  factory PvResponse.fromJson(Map<String, dynamic> json) {
    return PvResponse(
      success: json['success'] ?? false,
      stats: json['stats'] != null ? PvStats.fromJson(json['stats']) : null,
      count: json['count'] ?? 0,
      data: json['data'] != null
          ? List<PvItem>.from(json['data'].map((x) => PvItem.fromJson(x)))
          : [],
    );
  }
}

class PvStats {
  final int total;
  final int created;
  final int signed;
  final int pending;

  PvStats({
    required this.total,
    required this.created,
    required this.signed,
    required this.pending,
  });

  factory PvStats.fromJson(Map<String, dynamic> json) {
    return PvStats(
      total: json['total'] ?? 0,
      created: json['created'] ?? 0,
      signed: json['signed'] ?? 0,
      pending: json['pending'] ?? 0,
    );
  }
}

class PvItem {
  final int? ligneCmdId;
  final int? prestationId;
  final String? date;
  final String? dateRaw;
  final bool? isToday;
  final String? hDebut;
  final String? hFin;
  final String? salle;
  final String? lieu;
  final String? titre;
  final String? client;
  final List<CoSurveillant> coSurveillants;
  final int? pvId;
  final bool? isSigned;
  final String? signedAt;
  final String? myObs;
  final PvDetail? pv;

  PvItem({
    this.ligneCmdId,
    this.prestationId,
    this.date,
    this.dateRaw,
    this.isToday,
    this.hDebut,
    this.hFin,
    this.salle,
    this.lieu,
    this.titre,
    this.client,
    required this.coSurveillants,
    this.pvId,
    this.isSigned,
    this.signedAt,
    this.myObs,
    this.pv,
  });

  factory PvItem.fromJson(Map<String, dynamic> json) {
    return PvItem(
      ligneCmdId: json['ligne_cmd_id'],
      prestationId: json['prestation_id'],
      date: json['date'],
      dateRaw: json['date_raw'],
      isToday: json['is_today'],
      hDebut: json['hDebut'],
      hFin: json['hFin'],
      salle: json['salle'],
      lieu: json['lieu'],
      titre: json['titre'],
      client: json['client'],
      coSurveillants: (json['co_surveillants'] ?? json['coSurveillants']) is List
          ? List<CoSurveillant>.from(
              (json['co_surveillants'] ?? json['coSurveillants'])
                  .map((x) => CoSurveillant.fromJson(x)))
          : [],
      pvId: json['pv_id'],
      isSigned: json['is_signed'],
      signedAt: json['signed_at'],
      myObs: json['my_obs'],
      pv: json['pv'] != null ? PvDetail.fromJson(json['pv']) : null,
    );
  }
}

class CoSurveillant {
  final int? aid;
  final String? nomComplet;
  final String? initials;
  final bool? hasSigned;

  CoSurveillant({
    this.aid,
    this.nomComplet,
    this.initials,
    this.hasSigned,
  });

  factory CoSurveillant.fromJson(Map<String, dynamic> json) {
    return CoSurveillant(
      aid: json['aid'],
      nomComplet: json['nom_complet'],
      initials: json['initials'],
      hasSigned: json['has_signed'],
    );
  }
}

class PvDetail {
  final int? id;
  final String? typeExamen;
  final int? nbCandidats;
  final int? nbPresents;
  final int? nbCopiesRemises;
  final bool? incident;
  final List<PvObservation> observations;
  final String? myObservation;
  final List<dynamic>? otherObservations;
  final String? dateCreation;

  PvDetail({
    this.id,
    this.typeExamen,
    this.nbCandidats,
    this.nbPresents,
    this.nbCopiesRemises,
    this.incident,
    required this.observations,
    this.myObservation,
    this.otherObservations,
    this.dateCreation,
  });

  factory PvDetail.fromJson(Map<String, dynamic> json) {
    return PvDetail(
      id: json['id'],
      typeExamen: json['type_examen'],
      nbCandidats: json['nb_candidats'] != null ? int.tryParse(json['nb_candidats'].toString()) : null,
      nbPresents: json['nb_presents'] != null ? int.tryParse(json['nb_presents'].toString()) : null,
      nbCopiesRemises: json['nb_copies_remises'] != null ? int.tryParse(json['nb_copies_remises'].toString()) : null,
      incident: json['incident'],
      observations: json['observations'] != null
          ? List<PvObservation>.from(
              json['observations'].map((x) => PvObservation.fromJson(x)))
          : [],
      myObservation: json['my_observation'],
      otherObservations: json['other_observations'] != null ? List<dynamic>.from(json['other_observations']) : [],
      dateCreation: json['date_creation'],
    );
  }
}

class PvObservation {
  final int? aid;
  final String? nom;
  final String? text;
  final String? date;

  PvObservation({
    this.aid,
    this.nom,
    this.text,
    this.date,
  });

  factory PvObservation.fromJson(Map<String, dynamic> json) {
    return PvObservation(
      aid: json['aid'],
      nom: json['nom'],
      text: json['text'],
      date: json['date'],
    );
  }
}
