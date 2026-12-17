import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/apihelper.dart';
import '../../models/dashboard.dart';
import '../../services/firebase_messaging_service.dart';
import '../../util/app_theme.dart';
import '../contrat/contrabody.dart';
import '../notif/notifScreen.dart';
import '../widgets/addonglobal/app_drawer.dart';
import '../widgets/addonglobal/topbar.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  DashboardData? _data;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshAll();
    FirebaseMessagingService().syncFcmToken();
  }

  Future<void> _refreshAll() async {
    setState(() => _isLoading = true);

    // Un seul appel consolidé : stats, compteurs, activité récente, contrat, ui.
    final data = await AuthApi.getDashboardData();

    if (!mounted) return;
    setState(() {
      _data = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(selectedRoute: 'dashboard'),
      appBar: TopBarS(
        showBackButton: false,
        onNotificationPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => NotifScreen()),
          );
        },
        PageName: "Tableau de bord",
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _WelcomeAndContractCard(
              data: _data,
              onSeeContract: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ContratVue()),
                );
              },
            ),
            const SizedBox(height: 16),
            _HoursSection(
              stats: _data?.stats,
              isLoading: _isLoading,
            ),
            const SizedBox(height: 16),
            _StatsGrid(
              counters: _data?.counters,
              stats: _data?.stats,
              isLoading: _isLoading,
            ),
            const SizedBox(height: 16),
            _RecentActivityCard(
              activities: _data?.recentActivities ?? [],
              isLoading: _isLoading,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _WelcomeAndContractCard extends StatelessWidget {
  final DashboardData? data;
  final VoidCallback onSeeContract;

  const _WelcomeAndContractCard({
    required this.data,
    required this.onSeeContract,
  });

  @override
  Widget build(BuildContext context) {
    // Le backend fournit directement le greeting ("Bonjour, N'DRI").
    final greeting = (data?.ui?.greeting?.isNotEmpty ?? false)
        ? data!.ui!.greeting!
        : "Bonjour";

    final contract = data?.contract;
    final isActive = contract?.status == 'active';
    final contractLabel = (contract?.label?.isNotEmpty ?? false)
        ? contract!.label!
        : "Appariteur";
    final contractDesc = isActive
        ? "Votre contrat « $contractLabel » est actif."
        : "Votre contrat est en attente de signature. Consultez la section Documents.";

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, Color(0xFF1C3DA3)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            greeting,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "Voici un résumé de votre activité en tant que surveillant",
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.assignment_outlined,
                      color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Contrat en cours d'édition",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        contractDesc,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  onPressed: onSeeContract,
                  child: const Text("Voir le contrat →"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HoursSection extends StatelessWidget {
  final DashboardStats? stats;
  final bool isLoading;

  const _HoursSection({required this.stats, required this.isLoading});

  static String _monthShort(int month) {
    const months = {
      1: "janv.",
      2: "févr.",
      3: "mars",
      4: "avr.",
      5: "mai",
      6: "juin",
      7: "juil.",
      8: "août",
      9: "sept.",
      10: "oct.",
      11: "nov.",
      12: "déc.",
    };
    return months[month] ?? "";
  }

  String _thisYearLabel() {
    final now = DateTime.now();
    return "depuis Janv. ${now.year}";
  }

  String _thisMonthLabel() {
    final now = DateTime.now();
    final month = DateFormat.MMMM('fr_FR').format(DateTime(now.year, now.month, 1));
    final cap = "${month[0].toUpperCase()}${month.substring(1)}";
    return "$cap ${now.year}";
  }

  String _thisWeekLabel() {
    final now = DateTime.now();
    // Lundi = 1
    final start = now.subtract(Duration(days: now.weekday - 1));
    final end = start.add(const Duration(days: 6));

    final mStart = _monthShort(start.month);
    final mEnd = _monthShort(end.month);
    if (start.month == end.month) {
      return "${start.day} - ${end.day} $mEnd";
    }
    return "${start.day} - ${end.day} $mEnd";
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(
                child: Card(
                  elevation: 0,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  color: AppColors.primary.withOpacity(0.08),
                  child: const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    final yearHours = stats?.year.value ?? "00:00";
    final monthHours = stats?.month.value ?? "00:00";
    final weekHours = stats?.week.value ?? "00:00";

    // On privilégie les labels serveur ("Depuis Janv. 2026", "Juin 2026",
    // "22 – 28 juin") et on retombe sur les calculs locaux en cas d'absence.
    final yearLabel =
        (stats?.year.label?.isNotEmpty ?? false) ? stats!.year.label! : _thisYearLabel();
    final monthLabel =
        (stats?.month.label?.isNotEmpty ?? false) ? stats!.month.label! : _thisMonthLabel();
    final weekLabel =
        (stats?.week.label?.isNotEmpty ?? false) ? stats!.week.label! : _thisWeekLabel();

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _HighlightCard(
              value: yearHours,
              color: AppColors.secondary,
              label: "CETTE ANNÉE",
              subtitle: yearLabel,
              icon: Icons.watch_later_outlined,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _HighlightCard(
              value: monthHours,
              color: AppColors.primary,
              label: "CE MOIS",
              subtitle: monthLabel,
              icon: Icons.date_range,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _HighlightCard(
              value: weekHours,
              color: const Color(0xFF16A34A),
              label: "CETTE SEMAINE",
              subtitle: weekLabel,
              icon: Icons.timeline,
            ),
          ),
        ],
      ),
    );
  }
}

class _HighlightCard extends StatelessWidget {
  final String value;
  final String label;
  final String subtitle;
  final Color color;
  final IconData icon;

  const _HighlightCard({
    required this.value,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      color: color.withOpacity(0.10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.max,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 22,
                height: 1.1,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 11,
                letterSpacing: 0.3,
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            Text(
              subtitle,
              style: TextStyle(
                color: color.withOpacity(0.9),
                fontSize: 11,
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  final DashboardCounters? counters;
  final DashboardStats? stats;
  final bool isLoading;

  const _StatsGrid({
    required this.counters,
    required this.stats,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const SizedBox.shrink();

    final missionsTotal = counters?.missionsTotal.toString() ?? "0";
    final etablissements = counters?.etablissements.toString() ?? "0";
    final hoursYear = stats?.year.value ?? "00:00";
    final hoursMonth = stats?.month.value ?? "00:00";

    final cards = <Widget>[
      _StatCard(
        icon: Icons.check_circle_outline,
        value: missionsTotal,
        label: "Missions totales",
      ),
      _StatCard(
        icon: Icons.access_time_outlined,
        value: hoursYear,
        label: "Heures cette année",
      ),
      _StatCard(
        icon: Icons.star_outline,
        value: etablissements,
        label: "Établissements",
      ),
      _StatCard(
        icon: Icons.calendar_view_month_outlined,
        value: hoursMonth,
        label: "Heures ce mois",
      ),
    ];

    // Hauteur de tuile calculee (et non un ratio) : elle suit l'echelle de
    // texte du systeme, sinon les cartes debordent sur les petits ecrans.
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final tileHeight = 24 + 40 + 8 + (30 * textScale) + (10 * (textScale - 1));

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 620 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: cards.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: tileHeight,
          ),
          itemBuilder: (context, index) => cards[index],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                      height: 1.1,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentActivityCard extends StatelessWidget {
  final List<DashboardActivity> activities;
  final bool isLoading;

  const _RecentActivityCard({
    required this.activities,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    // Le backend renvoie déjà la liste triée par date décroissante ; on trie
    // quand même au cas où pour rester robuste (comparaison sur la date ISO).
    final visible = List<DashboardActivity>.from(activities)
      ..sort((a, b) {
        final da = a.date ?? '';
        final db = b.date ?? '';
        return db.compareTo(da);
      });

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  "Activité récente",
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                const Spacer(),
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Color(0xFF22C55E),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      "Live",
                      style: TextStyle(
                        color: Color(0xFF22C55E),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ],
                )
              ],
            ),
            const SizedBox(height: 12),
            if (isLoading)
              const Center(child: CircularProgressIndicator())
            else if (visible.isEmpty)
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: Color(0xFFE8EEFF),
                  child: Icon(Icons.check_circle, color: AppColors.primary),
                ),
                title: Text("Aucune activité récente pour le moment"),
                subtitle: Text("Vos dernières missions apparaîtront ici"),
              )
            else
              ...visible.take(6).map((a) {
                // Date label serveur ("Hier", "Il y a 5 semaines"...) avec
                // repli sur la date brute si absent.
                final dateLabel = (a.dateLabel?.isNotEmpty ?? false)
                    ? a.dateLabel!
                    : (a.date ?? '');
                final duree = a.duree ?? '';
                final subtitle =
                    "$dateLabel · ${duree.isNotEmpty ? duree : '—'} · ${a.client ?? ''}";
                final titre = a.titre ?? '';

                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFE8FBEF),
                    child: Icon(Icons.check_circle, color: AppColors.primary),
                  ),
                  title: Text(
                    titre.isNotEmpty ? "Mission $titre terminée" : "Mission terminée",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
