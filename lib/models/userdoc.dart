class Progression {
  final int fournis;
  final int total;
  final int pct;

  Progression({
    required this.fournis,
    required this.total,
    required this.pct,
  });

  factory Progression.fromJson(Map<String, dynamic> json) {
    return Progression(
      fournis: json['fournis'] ?? 0,
      total: json['total'] ?? 0,
      pct: json['pct'] ?? 0,
    );
  }
}

class UserDoc {
  final int docId;
  final int? docFourniId;
  final String libelle;
  final bool fourni;
  final String lien;
  final String? url;
  final String? dateFourni;
  final String statut;
  final String statutLabel;

  UserDoc({
    required this.docId,
    this.docFourniId,
    required this.libelle,
    required this.fourni,
    required this.lien,
    this.url,
    this.dateFourni,
    required this.statut,
    required this.statutLabel,
  });

  factory UserDoc.fromJson(Map<String, dynamic> json) {
    return UserDoc(
      docId: json['doc_id'] ?? 0,
      docFourniId: json['doc_fourni_id'],
      libelle: json['libelle'] ?? '',
      fourni: json['fourni'] ?? false,
      lien: json['lien'] ?? '',
      url: json['url'],
      dateFourni: json['date_fourni'],
      statut: json['statut'] ?? '',
      statutLabel: json['statut_label'] ?? '',
    );
  }
}

class DocumentResponse {
  final bool success;
  final Progression progression;
  final int count;
  final List<UserDoc> data;

  DocumentResponse({
    required this.success,
    required this.progression,
    required this.count,
    required this.data,
  });

  factory DocumentResponse.fromJson(Map<String, dynamic> json) {
    return DocumentResponse(
      success: json['success'] ?? false,
      progression: Progression.fromJson(json['progression'] ?? {}),
      count: json['count'] ?? 0,
      data: (json['data'] as List?)
              ?.map((item) => UserDoc.fromJson(item))
              .toList() ??
          [],
    );
  }
}
