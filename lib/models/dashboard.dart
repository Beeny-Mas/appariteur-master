/// Modèles typés pour le payload de l'endpoint consolidé
/// `getdashboarddata.php`.
///
/// Toutes les factory `fromJson` sont défensives : elles tolèrent les champs
/// absents ou null afin de ne jamais crasher si le backend fait évoluer la
/// forme de la réponse.

class DashboardData {
  final bool success;
  final String? date;
  final DashboardContract? contract;
  final DashboardStats? stats;
  final DashboardCounters? counters;
  final List<DashboardUpcoming> upcoming;
  final List<DashboardActivity> recentActivities;
  final DashboardChart? chart;
  final DashboardUi? ui;

  DashboardData({
    required this.success,
    this.date,
    this.contract,
    this.stats,
    this.counters,
    this.upcoming = const [],
    this.recentActivities = const [],
    this.chart,
    this.ui,
  });

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      success: json['success'] == true,
      date: json['date'] as String?,
      contract: json['contract'] is Map<String, dynamic>
          ? DashboardContract.fromJson(json['contract'])
          : null,
      stats: json['stats'] is Map<String, dynamic>
          ? DashboardStats.fromJson(json['stats'])
          : null,
      counters: json['counters'] is Map<String, dynamic>
          ? DashboardCounters.fromJson(json['counters'])
          : null,
      upcoming: json['missions'] is Map<String, dynamic> &&
              (json['missions']['upcoming'] is List)
          ? (json['missions']['upcoming'] as List)
              .whereType<Map<String, dynamic>>()
              .map(DashboardUpcoming.fromJson)
              .toList()
          : const [],
      recentActivities: json['recentActivities'] is List
          ? (json['recentActivities'] as List)
              .whereType<Map<String, dynamic>>()
              .map(DashboardActivity.fromJson)
              .toList()
          : const [],
      chart: json['chart'] is Map<String, dynamic>
          ? DashboardChart.fromJson(json['chart'])
          : null,
      ui: json['ui'] is Map<String, dynamic>
          ? DashboardUi.fromJson(json['ui'])
          : null,
    );
  }
}

class DashboardContract {
  final String? status;
  final String? label;

  DashboardContract({this.status, this.label});

  factory DashboardContract.fromJson(Map<String, dynamic> json) {
    return DashboardContract(
      status: json['status'] as String?,
      label: json['label'] as String?,
    );
  }
}

class DashboardStatItem {
  final String? label;
  final String? value;
  final String? trend; // uniquement renseigné pour "month" ("up" / "down")

  DashboardStatItem({this.label, this.value, this.trend});

  factory DashboardStatItem.fromJson(Map<String, dynamic> json) {
    return DashboardStatItem(
      label: json['label'] as String?,
      value: json['value'] as String?,
      trend: json['trend'] as String?,
    );
  }
}

class DashboardStats {
  final DashboardStatItem year;
  final DashboardStatItem month;
  final DashboardStatItem week;

  DashboardStats({
    required this.year,
    required this.month,
    required this.week,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    DashboardStatItem item(String key) {
      final v = json[key];
      return v is Map<String, dynamic>
          ? DashboardStatItem.fromJson(v)
          : DashboardStatItem();
    }

    return DashboardStats(
      year: item('year'),
      month: item('month'),
      week: item('week'),
    );
  }
}

class DashboardCounters {
  final int missionsTotal;
  final int etablissements;
  final double? noteMoy;
  final int missionsMoisRestantes;

  DashboardCounters({
    this.missionsTotal = 0,
    this.etablissements = 0,
    this.noteMoy,
    this.missionsMoisRestantes = 0,
  });

  factory DashboardCounters.fromJson(Map<String, dynamic> json) {
    return DashboardCounters(
      missionsTotal: _readInt(json['missions_total']),
      etablissements: _readInt(json['etablissements']),
      noteMoy: json['note_moy'] == null
          ? null
          : (json['note_moy'] as num).toDouble(),
      missionsMoisRestantes: _readInt(json['missions_mois_restantes']),
    );
  }
}

class DashboardUpcoming {
  final String? id;
  final String? titre;
  final String? client;
  final String? lieu;
  final String? date;
  final String? hDebut;
  final String? hFin;
  final String? duree;
  final String? status;

  DashboardUpcoming({
    this.id,
    this.titre,
    this.client,
    this.lieu,
    this.date,
    this.hDebut,
    this.hFin,
    this.duree,
    this.status,
  });

  factory DashboardUpcoming.fromJson(Map<String, dynamic> json) {
    return DashboardUpcoming(
      id: json['id']?.toString(),
      titre: json['titre'] as String?,
      client: json['client'] as String?,
      lieu: json['lieu'] as String?,
      date: json['date'] as String?,
      hDebut: json['hDebut'] as String?,
      hFin: json['hFin'] as String?,
      duree: json['duree'] as String?,
      status: json['status'] as String?,
    );
  }
}

/// Entrée de "recentActivities". Modèle dédié (ne pas confondre avec
/// `Mission` : les champs sont différents).
class DashboardActivity {
  final String? titre;
  final String? client;
  final String? date;
  final String? dateLabel;
  final String? duree;
  final String? status;

  DashboardActivity({
    this.titre,
    this.client,
    this.date,
    this.dateLabel,
    this.duree,
    this.status,
  });

  factory DashboardActivity.fromJson(Map<String, dynamic> json) {
    return DashboardActivity(
      titre: json['titre'] as String?,
      client: json['client'] as String?,
      date: json['date'] as String?,
      dateLabel: json['date_label'] as String?,
      duree: json['duree'] as String?,
      status: json['status'] as String?,
    );
  }
}

class DashboardChartPoint {
  final String? m;
  final double h;
  final int miss;

  DashboardChartPoint({this.m, this.h = 0, this.miss = 0});

  factory DashboardChartPoint.fromJson(Map<String, dynamic> json) {
    return DashboardChartPoint(
      m: json['m'] as String?,
      // `h` vaut tantôt un int (0) tantôt un double (4.5) dans le payload.
      h: (json['h'] as num?)?.toDouble() ?? 0,
      miss: _readInt(json['miss']),
    );
  }
}

class DashboardChart {
  final String? dateFrom;
  final String? dateTo;
  final List<DashboardChartPoint> data;

  DashboardChart({
    this.dateFrom,
    this.dateTo,
    this.data = const [],
  });

  factory DashboardChart.fromJson(Map<String, dynamic> json) {
    return DashboardChart(
      dateFrom: json['date_from'] as String?,
      dateTo: json['date_to'] as String?,
      data: json['data'] is List
          ? (json['data'] as List)
              .whereType<Map<String, dynamic>>()
              .map(DashboardChartPoint.fromJson)
              .toList()
          : const [],
    );
  }
}

class DashboardUi {
  final String? greeting;
  final String? initiales;
  final String? nomComplet;
  final String? image;

  DashboardUi({this.greeting, this.initiales, this.nomComplet, this.image});

  factory DashboardUi.fromJson(Map<String, dynamic> json) {
    return DashboardUi(
      greeting: json['greeting'] as String?,
      initiales: json['initiales'] as String?,
      nomComplet: json['nom_complet'] as String?,
      image: json['image'] as String?,
    );
  }
}

/// Lit un entier de façon permissive : accepte int, double et String.
int _readInt(dynamic v) {
  if (v is int) return v;
  if (v is double) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}
