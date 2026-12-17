import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../data/apihelper.dart';
import '../../models/dispo_selection.dart';
import '../../models/disponibilites.dart';
import '../../util/app_log.dart';
import '../../util/app_theme.dart';
import '../../views/widgets/calendar_theme.dart';
import '../../util/responsive.dart';

const Color kMorningColor = Color(0xFF16A34A);
const Color kEveningColor = Color(0xFFF59E0B);

/// Saisie des disponibilites.
///
/// Les badges **M** (matin) et **S** (soir) sont sous chaque date, dans la
/// case du calendrier, et se touchent directement : c'est le geste principal.
/// Activer un creneau pose les horaires fixes de l'entreprise : Matin
/// 07:00-13:00, Soir 13:00-19:00. Ils ne sont pas modifiables.
///
/// Une date touchee passe dans un brouillon local ; rien n'est envoye avant
/// "Enregistrer", ce qui permet de preparer plusieurs journees en une fois.
///
/// Plage de dates : on touche le numero d'une date pour le debut, celui d'une
/// autre pour la fin. Toucher ensuite M ou S sur une date de la plage
/// applique le creneau a **toute la plage** — c'etait l'intention du code
/// d'origine, qui ne pouvait pas fonctionner faute d'etat par date.
class DisponibiliteScreen extends StatefulWidget {
  const DisponibiliteScreen({Key? key}) : super(key: key);

  @override
  State<DisponibiliteScreen> createState() => _DisponibiliteScreenState();
}

class _DisponibiliteScreenState extends State<DisponibiliteScreen> {
  /// Etat renvoye par le serveur.
  final Map<String, Disponibilite> _saved = {};

  /// Journees modifiees et pas encore envoyees.
  final Map<String, Disponibilite> _draft = {};

  bool _loading = true;
  bool _saving = false;

  DateTime _focusedDay = DateTime.now();
  DateTime? _rangeStart;
  DateTime? _rangeEnd;

  /// Jours de la semaine retenus dans une plage (1 = lundi ... 7 = dimanche).
  Set<int> _weekdays = {1, 2, 3, 4, 5, 6, 7};

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  /// Mois deja charges ("yyyy-MM") : le serveur ne renvoie qu'un mois par
  /// appel, on recharge donc a chaque changement de page du calendrier.
  final Set<String> _loadedMonths = {};

  Future<void> _fetch({DateTime? month, bool force = true}) async {
    final target = month ?? _focusedDay;
    final prefix = DateFormat('yyyy-MM').format(target);
    if (!force && _loadedMonths.contains(prefix)) return;

    AppLog.info('DISPO', 'Chargement du mois $prefix...');
    final list =
        await AuthApi.getDisponibilites(annee: target.year, mois: target.month);
    if (!mounted) return;
    if (list == null) {
      AppLog.error('DISPO',
          'Chargement du mois $prefix impossible : on garde l\'affichage courant.');
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = false;
      _loadedMonths.add(prefix);
      // On ne remplace que le mois recu : les autres mois deja charges
      // resteraient sinon vides apres un simple changement de page.
      _saved.removeWhere((key, _) => key.startsWith(prefix));
      _saved.addEntries(list.map((d) => MapEntry(d.date, d)));
      _draft.removeWhere((key, value) =>
          key.startsWith(prefix) &&
          (_saved[key] ?? Disponibilite.empty(key)) == value);
    });
    AppLog.info('DISPO',
        '$prefix : ${list.length} jour(s) marque(s) cote serveur, ${_saved.length} jour(s) en memoire, ${_draft.length} en brouillon.');
  }

  // --- Etat d'une journee --------------------------------------------------

  Disponibilite _dispoOf(DateTime day) {
    final key = dayKey(day);
    return _draft[key] ?? _saved[key] ?? Disponibilite.empty(key);
  }

  bool _isDirty(DateTime day) => _draft.containsKey(dayKey(day));

  /// Enregistre [next] dans le brouillon, ou l'en retire si la journee revient
  /// exactement a ce que le serveur a renvoye.
  void _stage(Disponibilite next) {
    final reference = _saved[next.date] ?? Disponibilite.empty(next.date);
    if (next == reference) {
      _draft.remove(next.date);
    } else {
      _draft[next.date] = next;
    }
  }

  // --- Selection -----------------------------------------------------------

  /// Dates de la plage, filtre des jours de la semaine applique.
  List<DateTime> get _rangeDates {
    final start = _rangeStart;
    if (start == null || _rangeEnd == null) return const [];
    return daysBetween(start, _rangeEnd!)
        .where((d) => _weekdays.contains(d.weekday))
        .toList();
  }

  bool _isInRange(DateTime day) {
    final start = _rangeStart;
    final end = _rangeEnd;
    if (start == null || end == null) return false;
    final d = dayOnly(day);
    return !d.isBefore(dayOnly(start)) && !d.isAfter(dayOnly(end));
  }

  bool _isExcluded(DateTime day) =>
      _isInRange(day) && !_weekdays.contains(dayOnly(day).weekday);

  /// Journees auxquelles un appui sur M ou S s'applique : la plage si la date
  /// touchee en fait partie, sinon cette seule date.
  List<DateTime> _scopeFor(DateTime day) {
    if (_isInRange(day) && !_isExcluded(day)) return _rangeDates;
    return [dayOnly(day)];
  }

  void _onRangeSelected(DateTime? start, DateTime? end, DateTime focusedDay) {
    setState(() {
      _focusedDay = focusedDay;
      _rangeStart = start == null ? null : dayOnly(start);
      _rangeEnd = end == null ? null : dayOnly(end);
    });
  }

  void _applyPreset(DateTime start, DateTime end) {
    setState(() {
      _rangeStart = dayOnly(start);
      _rangeEnd = dayOnly(end);
      _focusedDay = dayOnly(start);
    });
  }

  void _clearSelection() {
    setState(() {
      _rangeStart = null;
      _rangeEnd = null;
      _weekdays = {1, 2, 3, 4, 5, 6, 7};
    });
  }

  // --- Bascule d'un creneau ------------------------------------------------

  void _toggleMorning(DateTime day) {
    final scope = _scopeFor(day);
    // L'etat de la date touchee decide du sens : si son matin est actif, on
    // eteint sur toute la portee, sinon on allume.
    final activate = !_dispoOf(day).hasMatin;
    AppLog.info('DISPO',
        'Matin ${activate ? "active" : "desactive"} sur ${dayKey(day)} (${scope.length} jour(s)).');
    setState(() {
      for (final d in scope) {
        final cur = _dispoOf(d);
        _stage(activate
            ? cur.withMatin(Disponibilite.kDefaultDebutMatin,
                Disponibilite.kDefaultFinMatin)
            : cur.sansMatin);
      }
    });
  }

  void _toggleEvening(DateTime day) {
    final scope = _scopeFor(day);
    final activate = !_dispoOf(day).hasSoir;
    AppLog.info('DISPO',
        'Soir ${activate ? "active" : "desactive"} sur ${dayKey(day)} (${scope.length} jour(s)).');
    setState(() {
      for (final d in scope) {
        final cur = _dispoOf(d);
        _stage(activate
            ? cur.withSoir(Disponibilite.kDefaultDebutSoir,
                Disponibilite.kDefaultFinSoir)
            : cur.sansSoir);
      }
    });
  }

  // --- Enregistrement ------------------------------------------------------

  Future<void> _save() async {
    if (_draft.isEmpty || _saving) return;
    final count = _draft.length;
    AppLog.info('DISPO',
        'Enregistrer demande : $count jour(s) en brouillon (${_draft.keys.join(", ")}).');

    setState(() => _saving = true);
    // Le serveur enregistre un mois complet : pour chaque mois touche on
    // renvoie l'etat consolide (serveur + brouillon), sinon les journees non
    // modifiees de ce mois seraient effacees.
    final moisTouches = _draft.keys
        .where((k) => k.length >= 7)
        .map((k) => k.substring(0, 7))
        .toSet();
    // Envoyer un mois dont la lecture a echoue effacerait cote serveur les
    // journees qu'on n'a jamais recues : on le recharge d'abord, et on
    // renonce si le serveur reste injoignable.
    for (final m in moisTouches.where((m) => !_loadedMonths.contains(m))) {
      final annee = int.tryParse(m.substring(0, 4));
      final mois = int.tryParse(m.substring(5, 7));
      if (annee == null || mois == null) continue;
      await _fetch(month: DateTime(annee, mois));
      if (!mounted) return;
      if (!_loadedMonths.contains(m)) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mois non charge : verifiez votre connexion.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    final etat = <String, Disponibilite>{..._saved, ..._draft};
    final aEnvoyer = etat.entries
        .where((e) =>
            e.key.length >= 7 && moisTouches.contains(e.key.substring(0, 7)))
        .map((e) => e.value)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final ok = await AuthApi.sendDisponibilites(aEnvoyer);
    if (!mounted) return;

    if (!ok) {
      AppLog.error('DISPO', 'Le serveur a refuse l\'enregistrement (voir ci-dessus).');
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Echec de l\'enregistrement. Reessayez.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Relecture de chaque mois envoye, pas seulement du mois affiche : c'est
    // la seule preuve que le serveur a reellement garde les journees. `_fetch`
    // retire du brouillon tout ce qu'il retrouve a l'identique ; ce qui reste
    // n'a donc pas ete enregistre.
    AppLog.info('DISPO',
        'Relecture de controle apres envoi (${moisTouches.join(", ")})...');
    for (final m in moisTouches) {
      final annee = int.tryParse(m.substring(0, 4));
      final mois = int.tryParse(m.substring(5, 7));
      if (annee == null || mois == null) continue;
      await _fetch(month: DateTime(annee, mois));
      if (!mounted) return;
    }
    final nonEnregistres = _draft.length;
    if (!mounted) return;
    if (nonEnregistres == 0) {
      AppLog.success('DISPO',
          'Verification OK : les $count jour(s) sont bien relus depuis le serveur.');
    } else {
      AppLog.error('DISPO',
          'Verification KO : $nonEnregistres jour(s) sur $count ne reviennent pas du serveur (${_draft.keys.join(", ")}). L\'ecriture ne persiste pas.');
    }
    setState(() => _saving = false);

    // Un POST peut repondre 200 sans rien ecrire : on ne dit "enregistre" que
    // si la relecture le confirme.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor:
            nonEnregistres == 0 ? null : const Color(0xFFB91C1C),
        content: Text(nonEnregistres == 0
            ? 'Disponibilites enregistrees sur $count jour(s).'
            : 'Le serveur n\'a pas enregistre $nonEnregistres jour(s) sur '
                '$count. Vos choix restent affiches : reessayez plus tard.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _discard() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler les modifications'),
        content: Text('Abandonner les changements sur ${_draft.length} jour(s) ?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Non')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Oui')),
        ],
      ),
    );
    if (confirmed == true && mounted) setState(_draft.clear);
  }

  // --- Detail d'une journee ------------------------------------------------

  void _showDayDetails(DateTime day, DateTime focusedDay) {
    final dispo = _dispoOf(day);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(day),
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary)),
            if (_isDirty(day))
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('Modification non enregistree',
                    style: TextStyle(fontSize: 12, color: AppColors.secondary)),
              ),
            const SizedBox(height: 14),
            if (dispo.isEmpty)
              const Row(children: [
                Icon(Icons.event_busy_outlined, color: AppColors.textMuted),
                SizedBox(width: 10),
                Expanded(child: Text('Aucune disponibilite.')),
              ])
            else ...[
              if (dispo.hasMatin)
                _SlotLine(
                  color: kMorningColor,
                  letter: 'M',
                  label: 'Matin',
                  hours: '${dispo.heureDebutMatin} - ${dispo.heureFinMatin}',
                ),
              if (dispo.hasSoir)
                _SlotLine(
                  color: kEveningColor,
                  letter: 'S',
                  label: 'Soir',
                  hours: '${dispo.heureDebutSoir} - ${dispo.heureFinSoir}',
                ),
            ],
          ],
        ),
      ),
    );
  }

  // --- Rendu ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _fetch,
            child: MaxWidthBody(
              child: ListView(
                key: const Key('dispo-list'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  _calendarCard(),
                  const SizedBox(height: 14),
                  _selectionCard(),
                  const SizedBox(height: 14),
                  _hoursCard(),
                  const SizedBox(height: 14),
                  const _HowItWorksCard(),
                ],
              ),
            ),
          ),
        ),
        _saveBar(),
      ],
    );
  }

  Widget _calendarCard() {
    final now = DateTime.now();
    return Container(
      decoration: _cardDecoration,
      padding: const EdgeInsets.fromLTRB(6, 12, 6, 10),
      child: Column(
        children: [
          TableCalendar<Disponibilite>(
            key: const Key('dispo-calendar'),
            locale: 'fr_FR',
            firstDay: DateTime(now.year - 1, 1, 1),
            lastDay: DateTime(now.year + 2, 12, 31),
            focusedDay: _focusedDay,
            calendarFormat: CalendarFormat.month,
            availableCalendarFormats: const {CalendarFormat.month: 'Mois'},
            startingDayOfWeek: StartingDayOfWeek.monday,
            // Place pour le numero du jour ET les deux badges en dessous.
            rowHeight: kCalendarRowHeight,
            daysOfWeekHeight: kCalendarDaysOfWeekHeight,
            // Par defaut, table_calendar capte aussi les glissements VERTICAUX
            // (bascule mois / semaine). Un seul format est propose ici, et ce
            // geste empeche de faire defiler la page quand le doigt part du
            // calendrier : on ne garde que l'horizontal, pour changer de mois.
            availableGestures: AvailableGestures.horizontalSwipe,
            rangeSelectionMode: RangeSelectionMode.toggledOn,
            rangeStartDay: _rangeStart,
            rangeEndDay: _rangeEnd,
            onRangeSelected: _onRangeSelected,
            onDayLongPressed: _showDayDetails,
            // Sans ce callback, le calendrier revient au mois initial des
            // qu'un setState() a lieu ailleurs dans la page.
            onPageChanged: (day) {
              _focusedDay = day;
              // Le serveur ne renvoie qu'un mois : on charge celui affiche.
              _fetch(month: day, force: false);
            },
            headerStyle: kCalendarHeaderStyle,
            daysOfWeekStyle: kCalendarDaysOfWeekStyle,
            calendarStyle: buildCalendarStyle(),
            calendarBuilders: CalendarBuilders<Disponibilite>(
              // Les badges M / S occupent le bas de la case et sont montes
              // au-dessus de son contenu : ils captent donc l'appui avant la
              // selection de date. Chaque lettre prend la moitie de la largeur
              // comme zone tactile — une pastille de 16 px serait sinon
              // impossible a viser au doigt.
              markerBuilder: (context, day, events) {
                final dispo = _dispoOf(day);
                final excluded = _isExcluded(day);
                return Positioned.fill(
                  child: Stack(
                    children: [
                      // Point rouge : journee modifiee, pas encore envoyee.
                      if (_isDirty(day))
                        const Positioned(
                          top: 5,
                          right: 5,
                          child: _DirtyDot(),
                        ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 2,
                        height: 22,
                        child: Row(
                          children: [
                            Expanded(
                              child: _SlotBadge(
                                letter: 'M',
                                color: kMorningColor,
                                active: dispo.hasMatin,
                                dimmed: excluded,
                                onTap:
                                    excluded ? null : () => _toggleMorning(day),
                              ),
                            ),
                            Expanded(
                              child: _SlotBadge(
                                letter: 'S',
                                color: kEveningColor,
                                active: dispo.hasSoir,
                                dimmed: excluded,
                                onTap:
                                    excluded ? null : () => _toggleEvening(day),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 4),
          const Padding(
            padding: EdgeInsets.fromLTRB(10, 4, 10, 2),
            child: Text(
              'Touchez M ou S sous une date pour activer le creneau. '
              'Touchez deux dates pour former une plage : M et S s\'appliquent '
              'alors a toute la plage.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _selectionCard() {
    final now = dayOnly(DateTime.now());
    final start = _rangeStart;
    final end = _rangeEnd;
    final dates = _rangeDates;

    return Container(
      decoration: _cardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.date_range_outlined,
                  size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  start == null
                      ? 'Aucune plage'
                      : end == null
                          ? 'Debut : ${DateFormat('d MMM yyyy', 'fr_FR').format(start)}'
                              ' — touchez la date de fin'
                          : 'Du ${DateFormat('d MMM', 'fr_FR').format(start)} '
                              'au ${DateFormat('d MMM yyyy', 'fr_FR').format(end)}'
                              ' · ${dates.length} jour${dates.length > 1 ? 's' : ''}',
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary),
                ),
              ),
              if (start != null)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Effacer la plage',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: _clearSelection,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PresetChip(
                label: 'Cette semaine',
                onTap: () {
                  final monday =
                      DateTime(now.year, now.month, now.day - now.weekday + 1);
                  _applyPreset(monday,
                      DateTime(monday.year, monday.month, monday.day + 6));
                },
              ),
              _PresetChip(
                label: '30 jours',
                onTap: () => _applyPreset(
                    now, DateTime(now.year, now.month, now.day + 29)),
              ),
              _PresetChip(
                label: 'Ce mois',
                onTap: () => _applyPreset(DateTime(now.year, now.month, 1),
                    DateTime(now.year, now.month + 1, 0)),
              ),
            ],
          ),
          if (end != null) ...[
            const SizedBox(height: 14),
            const Text('Jours de la semaine',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted)),
            const SizedBox(height: 8),
            _WeekdayFilter(
              selected: _weekdays,
              onChanged: (days) => setState(() => _weekdays = days),
            ),
          ],
        ],
      ),
    );
  }

  Widget _hoursCard() {
    return Container(
      decoration: _cardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.schedule, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text('Horaires',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
              ),
            ],
          ),
          const SizedBox(height: 2),
          const Text(
            'Fixes : ils s\'appliquent quand vous activez un creneau.',
            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
          const SizedBox(height: 12),
          const _HoursRow(
            letter: 'M',
            label: 'Matin',
            color: kMorningColor,
            start: Disponibilite.kDefaultDebutMatin,
            end: Disponibilite.kDefaultFinMatin,
          ),
          const SizedBox(height: 10),
          const _HoursRow(
            letter: 'S',
            label: 'Soir',
            color: kEveningColor,
            start: Disponibilite.kDefaultDebutSoir,
            end: Disponibilite.kDefaultFinSoir,
          ),
        ],
      ),
    );
  }

  Widget _saveBar() {
    if (_draft.isEmpty) return const SizedBox.shrink();
    final n = _draft.length;

    return Material(
      elevation: 8,
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: MaxWidthBody(
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    key: const Key('dispo-save'),
                    onPressed: _saving ? null : _save,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: _saving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.check, size: 18),
                    // ElevatedButton.icon place deja son label dans un
                    // Flexible : le FittedBox evite que le libelle deborde a
                    // grande echelle de texte.
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        n == 1 ? 'Enregistrer 1 jour' : 'Enregistrer $n jours',
                        maxLines: 1,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Annuler les modifications',
                  onPressed: _saving ? null : _discard,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.background,
                    padding: const EdgeInsets.all(14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.undo, color: AppColors.secondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Carte blanche des sections de l'ecran, partagee avec le planning.
BoxDecoration get _cardDecoration => kCalendarCardDecoration;

/// Badge M ou S sous une date. Eteint, il reste visible mais discret : c'est
/// lui qu'on touche pour activer le creneau.
class _SlotBadge extends StatelessWidget {
  final String letter;
  final Color color;
  final bool active;
  final bool dimmed;
  final VoidCallback? onTap;

  const _SlotBadge({
    required this.letter,
    required this.color,
    required this.active,
    required this.dimmed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color background = active
        ? (dimmed ? color.withOpacity(0.35) : color)
        : Colors.black.withOpacity(dimmed ? 0.04 : 0.07);

    return Semantics(
      button: true,
      label: '$letter ${active ? 'actif' : 'inactif'}',
      child: GestureDetector(
        onTap: onTap,
        // opaque : toute la moitie de case repond, pas seulement la pastille.
        behavior: HitTestBehavior.opaque,
        child: Center(
          child: Container(
            width: 16,
            height: 15,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              letter,
              style: TextStyle(
                fontSize: 10,
                height: 1.0,
                fontWeight: FontWeight.w900,
                color: active
                    ? Colors.white
                    : AppColors.textMuted.withOpacity(dimmed ? 0.4 : 0.9),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pastille signalant une journee modifiee et pas encore enregistree.
class _DirtyDot extends StatelessWidget {
  const _DirtyDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 6,
      height: 6,
      decoration: const BoxDecoration(
          color: AppColors.secondary, shape: BoxShape.circle),
    );
  }
}

/// Ligne d'horaires d'un creneau : badge, libelle, debut et fin.
///
/// Les horaires ne sont plus modifiables : ce sont ceux de l'entreprise
/// (Matin 07:00-13:00, Soir 13:00-19:00), affiches a titre informatif.
class _HoursRow extends StatelessWidget {
  final String letter;
  final String label;
  final Color color;
  final String start;
  final String end;

  const _HoursRow({
    required this.letter,
    required this.label,
    required this.color,
    required this.start,
    required this.end,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration:
              BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
          alignment: Alignment.center,
          child: Text(letter,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 13)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        ),
        const SizedBox(width: 8),
        // Les deux heures gardent leur ligne : sur un petit ecran a grande
        // echelle de texte, le groupe se reduit au lieu de deborder.
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _TimeChip(value: start, color: color),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: Text('-', style: TextStyle(color: AppColors.textMuted)),
                ),
                _TimeChip(value: end, color: color),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Horaire affiche en lecture seule (aucune interaction).
class _TimeChip extends StatelessWidget {
  final String value;
  final Color color;

  const _TimeChip({required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Text(value,
          style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: AppColors.textPrimary)),
    );
  }
}

/// Filtre des jours de la semaine applique a la plage.
class _WeekdayFilter extends StatelessWidget {
  static const _labels = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  const _WeekdayFilter({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: List.generate(7, (i) {
            final weekday = i + 1;
            final on = selected.contains(weekday);
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () {
                    final next = Set<int>.from(selected);
                    on ? next.remove(weekday) : next.add(weekday);
                    // Tout decocher ne laisserait aucune date dans la plage.
                    if (next.isNotEmpty) onChanged(next);
                  },
                  child: Container(
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? AppColors.primary : AppColors.background,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      _labels[i],
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12.5,
                        color: on ? Colors.white : AppColors.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 8,
            children: [
              _PresetChip(
                  label: 'Jours ouvres',
                  dense: true,
                  onTap: () => onChanged({1, 2, 3, 4, 5})),
              _PresetChip(
                  label: 'Week-end',
                  dense: true,
                  onTap: () => onChanged({6, 7})),
              _PresetChip(
                  label: 'Tous',
                  dense: true,
                  onTap: () => onChanged({1, 2, 3, 4, 5, 6, 7})),
            ],
          ),
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool dense;

  const _PresetChip(
      {required this.label, required this.onTap, this.dense = false});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: dense ? 10 : 14, vertical: dense ? 5 : 8),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withOpacity(0.18)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: dense ? 11.5 : 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _SlotLine extends StatelessWidget {
  final Color color;
  final String letter;
  final String label;
  final String hours;

  const _SlotLine({
    required this.color,
    required this.letter,
    required this.label,
    required this.hours,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(9)),
            alignment: Alignment.center,
            child: Text(letter,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 13)),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
          const SizedBox(width: 8),
          Text(hours,
              maxLines: 1,
              style: const TextStyle(
                  fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _HowItWorksCard extends StatelessWidget {
  const _HowItWorksCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _cardDecoration,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.help_outline, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text('Comment ca marche ?',
                    style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const _StepLine(
            step: '1',
            text: 'Cliquez sur M sous une date pour le creneau matin '
                '(fixe 7h-13h)',
            color: kMorningColor,
          ),
          const _StepLine(
            step: '2',
            text: 'Cliquez sur S pour le creneau soir (fixe 13h-19h)',
            color: kEveningColor,
          ),
          const _StepLine(
            step: '3',
            text: 'Recliquez sur un badge actif pour le desactiver',
            color: AppColors.primary,
          ),
          const _StepLine(
            step: '4',
            text: 'Pour une plage : touchez la date de debut puis celle de '
                'fin, puis M ou S sur une date de la plage',
            color: AppColors.primary,
          ),
          const _StepLine(
            step: '5',
            text: 'Enregistrez vos disponibilites avant de quitter',
            color: AppColors.secondary,
          ),
        ],
      ),
    );
  }
}

class _StepLine extends StatelessWidget {
  final String step;
  final String text;
  final Color color;

  const _StepLine({
    required this.step,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 1, right: 10),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: color.withOpacity(0.45)),
            ),
            alignment: Alignment.center,
            child: Text(step,
                style: TextStyle(
                    fontWeight: FontWeight.w900, color: color, fontSize: 12)),
          ),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    height: 1.35,
                    fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}
