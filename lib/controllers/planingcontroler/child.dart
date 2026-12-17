import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../data/apihelper.dart';
import '../../models/planning.dart';
import '../../util/app_theme.dart';
import '../../views/widgets/calendar_theme.dart';
import '../../util/responsive.dart';

class CalendarPage extends StatefulWidget {
  final bool isListView;
  const CalendarPage({Key? key, this.isListView = false}) : super(key: key);

  @override
  _CalendarPageState createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  CalendarFormat _calendarFormat = CalendarFormat.month;
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  DateTime? _previouslySelectedDay;
  List<Planning>? _plannings;
  bool _isProcessingCancelation = false;
  String _planningTab = 'all'; // all | week | month | upcoming | completed

  @override
  void initState() {
    super.initState();
    _fetchPlannings();
  }

  void _closeAndRefresh() {
    Navigator.of(context).pop();
    _refreshPlannings();
  }
  void _refreshPlannings() async {
    _fetchPlannings();
  }

  void _fetchPlannings() async {
    _plannings = await AuthApi.getPlanningData();
    if (mounted) {
      setState(() {});
    }
  }

  void _showEditForm(Planning planning) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        String salle = planning.salle;
        String heureDebut = planning.heureDebut.substring(0,5);
        String heureFin = planning.heureFin.substring(0,5);

        return AlertDialog(
          titlePadding: EdgeInsets.zero,
          title: Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: const [
                    Text(
                      "Modifier la mission",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2A4494),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    color: Colors.red[400],
                    size: 28,
                  ),
                  splashRadius: 24,
                  onPressed: () => Navigator.of(context).pop(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                TextFormField(
                  initialValue: salle,
                  onChanged: (value) => salle = value,
                  decoration: const InputDecoration(labelText: 'Salle'),
                ),
                TextFormField(
                  initialValue: heureDebut,
                  onChanged: (value) => heureDebut = value,
                  decoration: const InputDecoration(labelText: 'Heure de début'),
                ),
                TextFormField(
                  initialValue: heureFin,
                  onChanged: (value) => heureFin = value,
                  decoration: const InputDecoration(labelText: 'Heure de fin'),
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Annuler'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Soumettre'),
              onPressed: () {
                _confirmEditMission(planning, salle, heureDebut, heureFin);
              },
            ),
          ],
        );
      },
    );
  }

  void _showCancelForm(Planning planning) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          titlePadding: EdgeInsets.zero,
          title:Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: const [
                    Text(
                      "Annuler la mission",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2A4494),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    color: Colors.red[400],
                    size: 28,
                  ),
                  splashRadius: 24,
                  onPressed: () => Navigator.of(context).pop(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),
            ],
          ),
          content: const Text('Êtes-vous sûr de vouloir annuler cette mission ?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Non'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Oui'),
              onPressed: () {
                _confirmCancelMission(planning);
              },
            ),
          ],
        );
      },
    );
  }

  void _confirmEditMission(Planning planning, String salle, String heureDebut, String heureFin) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirmer la modification'),
          content: const Text('Voulez-vous vraiment modifier cette mission ?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Non'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Oui'),
              onPressed: () {
                Navigator.of(context).pop();
                AuthApi.updatePlanning(planning, salle, heureDebut, heureFin).then((success) {
                  _handleUpdateResult(success);
                });
              },
            ),
          ],
        );
      },
    );
  }

  void _confirmCancelMission(Planning planning) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirmer l\'annulation'),
          content: const Text('Voulez-vous vraiment annuler cette mission ?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Non'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text('Oui'),
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).pop();
                setState(() {
                  _isProcessingCancelation = true;
                });

                AuthApi.cancelMission(planning.prestationId).then((success) {
                  setState(() {
                    _isProcessingCancelation = false;
                  });
                  _handleCancelResult(success);
                });
              },
            ),
          ],
        );
      },
    );
  }

  /// Pastille sous la date : couleur de la mission et nombre de missions.
  /// Placee en bas de la case, comme les badges M / S des disponibilites.
  Widget _buildEventMarker(DateTime date, List<dynamic> events) {
    if (events.isEmpty) return const SizedBox.shrink();

    final Planning first = events.first as Planning;
    final Color color = _getDotColor(first.eventColor);

    return Positioned(
      left: 0,
      right: 0,
      bottom: 4,
      child: Center(
        child: Container(
          height: 18,
          padding: const EdgeInsets.symmetric(horizontal: 7),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            events.length > 1 ? '${events.length} missions' : '1 mission',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Color _getDotColor(String eventColor) {
    switch (eventColor) {
      case 'green':
        return const Color(0xFF16A34A);
      case 'gray':
        return AppColors.secondary;
      case 'blue':
        return AppColors.primary;
      default:
        return AppColors.primary;
    }
  }

  void _showMissionDetails(DateTime date) {
    final plannings = _getPlanningsForDay(date);

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          titlePadding: EdgeInsets.zero,
          title:Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: const [
                    Icon(Icons.assignment, color: Color(0xFF2A4494)),
                    SizedBox(width: 10),
                    Text(
                      "Missions",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2A4494),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    color: Colors.red[400],
                    size: 28,
                  ),
                  splashRadius: 24,
                  onPressed: () => Navigator.of(context).pop(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),
            ],
          ),

          content: Container(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: plannings.length,
              itemBuilder: (context, index) {
                return Card(
                  margin: const EdgeInsets.all(8.0),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: [
                            const Icon(Icons.location_on, color: Color(0xFF2A4494)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                plannings[index].lieu,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.meeting_room_rounded, color:Color(0xFF2A4494)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text("N\u00b0 "+plannings[index].salle),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.access_time, color:Color(0xFF2A4494)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(plannings[index].heureDebut.length >= 5 ? plannings[index].heureDebut.substring(0, 5) : plannings[index].heureDebut),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.timer_off, color: Color(0xFF2A4494)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(plannings[index].heureFin.length >= 5 ? plannings[index].heureFin.substring(0, 5) : plannings[index].heureFin),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton(
                              child: const Text('Modifier'),
                              onPressed: () {
                                _showEditForm(plannings[index]);
                              },
                            ),
                            if (plannings[index].btnCancel && !_isProcessingCancelation)
                              ElevatedButton(
                                child: const Text('Annuler'),
                                onPressed: () {
                                  _showCancelForm(plannings[index]);
                                },
                              ),
                            if (_isProcessingCancelation)
                              const CircularProgressIndicator(),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              child: const Text('Fermer'),
              onPressed: () {
                Navigator.of(ctx).pop();
              },
            ),
          ],
        );
      },
    );
  }

  void _handleCancelResult(bool success) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(success ? 'Succès' : 'Échec'),
          content: Text(success
              ? 'Mission annulée avec succès.'
              : 'Erreur lors de l\'annulation de la mission.'),
          actions: <Widget>[
            TextButton(
              child: const Text('OK'),
              onPressed: () {
                Navigator.of(context).pop();
                if (success) {
                  _refreshPlannings();
                }
              },
            ),
          ],
        );
      },
    );
  }

  void _handleUpdateResult(bool success) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(success ? 'Succès' : 'Échec'),
          content: Text(success
              ? 'Opération effectuée avec succès.'
              : 'Échec de l\'opération.'),
          actions: <Widget>[
            TextButton(
              child: const Text('OK'),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    double _w = refWidth(context);
    double _h = refHeight(context);

    if (widget.isListView) {
      return _buildListView(_w, _h);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListView(
        children: [
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(_w / 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(_w / 20),
            ),
            child: Text(
              "Planning des missions du mois",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: _w / 24,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(height: _h * 0.015),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              _LegendChip(label: "Mission", color: AppColors.secondary),
            ],
          ),
          SizedBox(height: _h * 0.03),
          Container(
            // Meme carte que l'ecran des disponibilites.
            decoration: kCalendarCardDecoration,
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 10),
            child: RefreshIndicator(
              onRefresh: () async {
                _refreshPlannings();
              },
              child: TableCalendar<Planning>(
                key: const Key('planning-calendar'),
                locale: 'fr_FR',
                firstDay: DateTime(DateTime.now().year - 1, 1, 1),
                lastDay: DateTime(DateTime.now().year + 2, 12, 31),
                focusedDay: _focusedDay,
                calendarFormat: _calendarFormat,
                availableCalendarFormats: const {CalendarFormat.month: 'Mois'},
                startingDayOfWeek: StartingDayOfWeek.monday,
                rowHeight: kCalendarRowHeight,
                daysOfWeekHeight: kCalendarDaysOfWeekHeight,
                // Comme pour les disponibilites : seul le glissement
                // horizontal est capte, sinon le calendrier vole le
                // defilement vertical de la page.
                availableGestures: AvailableGestures.horizontalSwipe,
                eventLoader: _getPlanningsForDay,
                selectedDayPredicate: (day) =>
                    _selectedDay != null && isSameDay(_selectedDay, day),
                onDaySelected: _onDaySelected,
                onDayLongPressed: (selectedDay, focusedDay) {
                  _showMissionDetails(selectedDay);
                },
                // Sans ce callback, le calendrier revient au mois initial des
                // qu'un setState() a lieu ailleurs dans la page.
                onPageChanged: (day) => _focusedDay = day,
                headerStyle: kCalendarHeaderStyle,
                daysOfWeekStyle: kCalendarDaysOfWeekStyle,
                calendarStyle: buildCalendarStyle(),
                calendarBuilders: CalendarBuilders<Planning>(
                  markerBuilder: (context, date, events) =>
                      _buildEventMarker(date, events),
                ),
              ),
            ),
          ),
          const SizedBox(height: 30.0),
        ],
      ),
    );
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    if (_previouslySelectedDay != null &&
        selectedDay.day == _previouslySelectedDay!.day &&
        selectedDay.month == _previouslySelectedDay!.month &&
        selectedDay.year == _previouslySelectedDay!.year) {
      _showMissionDetails(selectedDay);
    } else {
      setState(() {
        _selectedDay = selectedDay;
        _focusedDay = focusedDay;
      });
    }
    _previouslySelectedDay = selectedDay;
  }

  Widget _buildListView(double _w, double _h) {
    if (_plannings == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_plannings!.isEmpty) {
      return const Center(child: Text("Aucune mission prévue"));
    }

    final DateTime now = DateTime.now();
    final DateTime startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final DateTime endOfWeek = startOfWeek.add(const Duration(days: 6));
    final DateTime startOfMonth = DateTime(now.year, now.month, 1);
    final DateTime endOfMonth = DateTime(now.year, now.month + 1, 0);

    DateTime? _eventDateOf(Planning p) {
      // Le backend envoie généralement `YYYY-MM-DD` (date uniquement).
      final dateStr = p.datePres.length >= 10 ? p.datePres.substring(0, 10) : p.datePres;
      return DateTime.tryParse(dateStr);
    }

    bool _isCompleted(Planning p) {
      final d = _eventDateOf(p);
      final raw = (p.statut).toLowerCase();
      final looksTerminee = raw.contains('term');
      final looksAvenir = raw.contains('venir');
      if (looksTerminee) return true;
      if (looksAvenir) return false;
      if (d == null) return false;
      return d.isBefore(DateTime(now.year, now.month, now.day));
    }

    final sortedPlannings = List<Planning>.from(_plannings!)
      ..sort((a, b) => (b.datePres).compareTo(a.datePres));

    final int countAll = sortedPlannings.length;
    final int countWeek = sortedPlannings.where((p) {
      final d = _eventDateOf(p);
      if (d == null) return false;
      return !d.isBefore(startOfWeek) && !d.isAfter(endOfWeek);
    }).length;
    final int countMonth = sortedPlannings.where((p) {
      final d = _eventDateOf(p);
      if (d == null) return false;
      return !d.isBefore(startOfMonth) && !d.isAfter(endOfMonth);
    }).length;
    final int countUpcoming = sortedPlannings.where((p) => !_isCompleted(p)).length;
    final int countCompleted = sortedPlannings.where((p) => _isCompleted(p)).length;

    List<Planning> filtered = sortedPlannings;
    if (_planningTab == 'week') {
      filtered = sortedPlannings.where((p) {
        final d = _eventDateOf(p);
        if (d == null) return false;
        return !d.isBefore(startOfWeek) && !d.isAfter(endOfWeek);
      }).toList();
    } else if (_planningTab == 'month') {
      filtered = sortedPlannings.where((p) {
        final d = _eventDateOf(p);
        if (d == null) return false;
        return !d.isBefore(startOfMonth) && !d.isAfter(endOfMonth);
      }).toList();
    } else if (_planningTab == 'upcoming') {
      filtered = sortedPlannings.where((p) => !_isCompleted(p)).toList();
    } else if (_planningTab == 'completed') {
      filtered = sortedPlannings.where((p) => _isCompleted(p)).toList();
    }

    String tabLabel() {
      switch (_planningTab) {
        case 'week':
          return 'Cette semaine';
        case 'month':
          return 'Ce mois';
        case 'upcoming':
          return 'À venir';
        case 'completed':
          return 'Terminées';
        default:
          return 'Toutes';
      }
    }

    Future<void> onDownloadPdf() async {
      await _generatePlanningPdf(filtered, filterLabel: tabLabel());
    }

    return RefreshIndicator(
      onRefresh: () async => _refreshPlannings(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: onDownloadPdf,
                  icon: const Icon(Icons.download),
                  label: const Text('Télécharger PDF'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _PlanningFilterChip(
                label: 'Toutes',
                count: countAll,
                selected: _planningTab == 'all',
                onSelected: () => setState(() => _planningTab = 'all'),
              ),
              _PlanningFilterChip(
                label: 'Cette semaine',
                count: countWeek,
                selected: _planningTab == 'week',
                onSelected: () => setState(() => _planningTab = 'week'),
              ),
              _PlanningFilterChip(
                label: 'Ce mois',
                count: countMonth,
                selected: _planningTab == 'month',
                onSelected: () => setState(() => _planningTab = 'month'),
              ),
              _PlanningFilterChip(
                label: 'À venir',
                count: countUpcoming,
                selected: _planningTab == 'upcoming',
                onSelected: () => setState(() => _planningTab = 'upcoming'),
              ),
              _PlanningFilterChip(
                label: 'Terminées',
                count: countCompleted,
                selected: _planningTab == 'completed',
                onSelected: () => setState(() => _planningTab = 'completed'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text("Aucune mission pour ce filtre.")),
            )
          else
            ...filtered.map((p) {
              final d = _eventDateOf(p);
              final bool completed = _isCompleted(p);
              final String statusText = completed ? 'Terminées' : 'À venir';
              final Color statusBg = completed
                  ? Colors.grey.shade200
                  : AppColors.primary.withOpacity(0.12);
              final Color statusFg = completed ? Colors.grey.shade700 : AppColors.primary;

              final String dateDay = (p.datePres.length >= 10) ? p.datePres.substring(8, 10) : (d?.day.toString() ?? '--');
              final String dateMonth = (p.datePres.length >= 10) ? p.datePres.substring(5, 7) : (d?.month.toString().padLeft(2, '0') ?? '');
              final String dateYear = (p.datePres.length >= 10) ? p.datePres.substring(0, 4) : (d?.year.toString() ?? '');

              final String dureeText = p.duree.length >= 5 ? p.duree.substring(0, 5) : p.duree;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    final dd = _eventDateOf(p);
                    if (dd != null) _showMissionDetails(dd);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 58,
                          height: 66,
                          decoration: BoxDecoration(
                            color: completed
                                ? Colors.grey.shade200
                                : AppColors.primary.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                dateDay,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                              ),
                              Text(
                                _getMonthName(dateMonth),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                dateYear,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 9,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      p.nameEtabli,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (p.btnCancel && !completed)
                                    GestureDetector(
                                      onTap: () => _showCancelForm(p),
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: AppColors.secondary.withOpacity(0.12),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close_rounded,
                                          color: Colors.red,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      p.lieu,
                                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const Icon(Icons.access_time, size: 16, color: Colors.grey),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${p.heureDebut.length >= 5 ? p.heureDebut.substring(0, 5) : p.heureDebut} - ${p.heureFin.length >= 5 ? p.heureFin.substring(0, 5) : p.heureFin}',
                                    style: const TextStyle(color: Colors.grey, fontSize: 13),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: statusBg,
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(
                                      statusText.toUpperCase(),
                                      style: TextStyle(
                                        color: statusFg,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  if (dureeText.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.grey.shade100,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        dureeText,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
        ],
      ),
    );
  }

  Future<void> _generatePlanningPdf(List<Planning> plannings, {required String filterLabel}) async {
    try {
      final pdf = pw.Document();

      String formatDatePres(Planning p) {
        final s = p.datePres.length >= 10 ? p.datePres.substring(0, 10) : p.datePres;
        final d = DateTime.tryParse(s);
        if (d == null) return s;
        // Exemple: 01/2026/02253 - mais ici on met une date standard dd/MM/yyyy
        return DateFormat('dd/MM/yyyy', 'fr_FR').format(d);
      }

      pdf.addPage(
        pw.Page(
          build: (pw.Context context) {
            return pw.Padding(
              padding: const pw.EdgeInsets.all(20),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Mon planning',
                    style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text(
                    'Filtre : $filterLabel',
                    style: pw.TextStyle(fontSize: 12, color: PdfColors.grey),
                  ),
                  pw.SizedBox(height: 16),
                  pw.Table.fromTextArray(
                    headers: [
                      'Date',
                      'Etablissement',
                      'Lieu',
                      'Heure',
                      'Durée',
                      'Salle',
                    ],
                    data: plannings.map((p) {
                      final dureeText = p.duree.length >= 5 ? p.duree.substring(0, 5) : p.duree;
                      return [
                        formatDatePres(p),
                        p.nameEtabli,
                        p.lieu,
                        '${p.heureDebut.length >= 5 ? p.heureDebut.substring(0, 5) : p.heureDebut}-${p.heureFin.length >= 5 ? p.heureFin.substring(0, 5) : p.heureFin}',
                        dureeText,
                        p.salle,
                      ];
                    }).toList(),
                    border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
                    cellPadding: const pw.EdgeInsets.all(4),
                    headerStyle: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                    headerDecoration: const pw.BoxDecoration(color: PdfColors.blue),
                    cellStyle: const pw.TextStyle(fontSize: 9),
                    columnWidths: const {
                      0: pw.FixedColumnWidth(70),
                      1: pw.FixedColumnWidth(110),
                      2: pw.FixedColumnWidth(150),
                      3: pw.FixedColumnWidth(70),
                      4: pw.FixedColumnWidth(50),
                      5: pw.FixedColumnWidth(50),
                    },
                  ),
                ],
              ),
            );
          },
        ),
      );

      await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
    } catch (e) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Erreur PDF'),
          content: Text('Impossible de générer le PDF: $e'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            )
          ],
        ),
      );
    }
  }

  String _getMonthName(String month) {
    const months = {
      '01': 'JAN', '02': 'FEV', '03': 'MAR', '04': 'AVR',
      '05': 'MAI', '06': 'JUIN', '07': 'JUIL', '08': 'AOUT',
      '09': 'SEPT', '10': 'OCT', '11': 'NOV', '12': 'DEC',
    };
    return months[month] ?? month;
  }

  List<Planning> _getPlanningsForDay(DateTime date) {
    final List<Planning> plannings = _plannings ?? [];
    return plannings
        .where((p) {
      final eventDate = DateTime.tryParse(p.datePres) ?? DateTime(0);
      return eventDate.day == date.day &&
          eventDate.month == date.month &&
          eventDate.year == date.year;
    })
        .toList()
      ..sort((a, b) => a.matinSoir.compareTo(b.matinSoir));
  }
}

class _PlanningFilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onSelected;

  const _PlanningFilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final String text = '$label (${count})';
    return ChoiceChip(
      label: Text(
        text,
        style: TextStyle(
          color: selected ? AppColors.primary : AppColors.textMuted,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.primary.withOpacity(0.12),
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }
}

class _LegendChip extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
    );
  }
}
