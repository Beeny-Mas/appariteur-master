class FichePaie {
  final int id;
  final String mois;
  final int? moisNum;
  final int annee;
  final String fichier;
  final String dateCreate;

  FichePaie({
    required this.id,
    required this.mois,
    this.moisNum,
    required this.annee,
    required this.fichier,
    required this.dateCreate,
  });

  factory FichePaie.fromJson(Map<String, dynamic> json) {
    return FichePaie(
      id: json['id'] is int ? json['id'] : int.tryParse(json['id'].toString()) ?? 0,
      mois: json['mois']?.toString() ?? '',
      moisNum: json['mois_num'] is int ? json['mois_num'] : int.tryParse(json['mois_num']?.toString() ?? ''),
      annee: json['annee'] is int ? json['annee'] : int.tryParse(json['annee'].toString()) ?? 0,
      fichier: json['fichier']?.toString() ?? '',
      dateCreate: json['date_create']?.toString() ?? json['Datecreate']?.toString() ?? '',
    );
  }
}
