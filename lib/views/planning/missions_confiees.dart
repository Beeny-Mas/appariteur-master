import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/apihelper.dart';
import '../../services/app_events.dart';
import '../../models/planning.dart';
import '../../util/app_log.dart';
import '../../util/app_theme.dart';
import '../notif/notifScreen.dart';
import '../widgets/addonglobal/app_drawer.dart';
import '../widgets/addonglobal/topbar.dart';

/// Missions confiées : l'appariteur accepte ou refuse chaque mission
/// via POST planning.php (action accept / cancel).
class MissionsConfieesScreen extends StatefulWidget {
  static String routeName = '/missions-confiees';

  /// false quand l'ecran est un onglet de la bottom bar (pas de pile a depiler)
  final bool showBackButton;

  /// Points d'injection reserves aux tests. Null en production : les appels
  /// reels a l'API sont alors utilises.
  final Future<List<Planning>?> Function()? loadPlannings;
  final Future<String?> Function(String missionId)? loadAcceptStatut;

  const MissionsConfieesScreen({
    Key? key,
    this.showBackButton = true,
    this.loadPlannings,
    this.loadAcceptStatut,
  }) : super(key: key);

  @override
  State<MissionsConfieesScreen> createState() => _MissionsConfieesScreenState();
}

class _MissionsConfieesScreenState extends State<MissionsConfieesScreen> {
  static const String _kAccepted = 'Accept\u00e9e';
  static const String _kRefused = 'Refus\u00e9e';

  List<Planning>? _plannings;
  String? _pendingMissionId; // décision en cours (anti double-tap)

  /// Décisions prises depuis cet écran, par identifiant de mission.
  ///
  /// `planning.php` (la liste) renvoie `accept_statut` à null même après une
  /// acceptation réussie : sans cette mémoire locale la mission retomberait
  /// aussitôt dans "en attente de réponse" après le rechargement.
  final Map<String, String> _localDecisions = {};

  /// Mêmes décisions, mais relues sur `mission.php` pour les missions déjà
  /// traitées lors d'une session précédente (la liste ne les remonte pas).
  final Map<String, String> _serverDecisions = {};

  @override
  void initState() {
    super.initState();
    _fetch();
    // Une notification d'assignation de mission declenche un rechargement.
    AppEvents.missionsRefresh.addListener(_onExternalRefresh);
  }

  @override
  void dispose() {
    AppEvents.missionsRefresh.removeListener(_onExternalRefresh);
    super.dispose();
  }

  void _onExternalRefresh() {
    if (mounted) _fetch();
  }

  /// Appels reels a l'API, ou fonctions injectees par les tests.
  Future<List<Planning>?> _loadPlannings() =>
      widget.loadPlannings?.call() ?? AuthApi.getPlanningData();

  Future<String?> _loadAcceptStatut(String missionId) =>
      widget.loadAcceptStatut?.call(missionId) ??
      AuthApi.getMissionAcceptStatut(missionId);

  Future<void> _fetch() async {
    AppLog.info('MISSIONS', 'Chargement de la liste des missions...');
    final data = await _loadPlannings();
    if (!mounted) return;

    final plannings = data ?? <Planning>[];
    // Les decisions sont relues AVANT le premier affichage : sinon une mission
    // deja acceptee s'affiche "en attente" le temps des appels a mission.php,
    // puis se corrige sous les yeux de l'utilisateur.
    await _loadServerDecisions(plannings);
    if (!mounted) return;

    setState(() => _plannings = plannings);

    if (data == null) {
      AppLog.error('MISSIONS', 'La liste des missions n\'a pas pu etre chargee.');
      return;
    }
    final enAttente = plannings
        .where((p) => !_isCompleted(p) && _decisionOf(p) == null)
        .length;
    AppLog.info('MISSIONS',
        '${plannings.length} mission(s) recue(s), $enAttente en attente de reponse.');
  }

  /// Renseigne [_serverDecisions] a partir de `mission.php`.
  ///
  /// `planning.php` renvoie `accept_statut: null` meme apres acceptation : sans
  /// cette relecture, une mission acceptee la veille reapparaitrait "en attente"
  /// a chaque ouverture. On ne verifie que les missions a venir encore indecises
  /// et on s'arrete apres [_maxVerifications] appels.
  ///
  /// N'appelle PAS `setState` : l'appelant affiche ensuite la liste deja
  /// correcte, en un seul rendu.
  static const int _maxVerifications = 20;

  Future<void> _loadServerDecisions(List<Planning> plannings) async {
    final aVerifier = <String>[];
    for (final p in plannings) {
      if (_isCompleted(p) || _decisionOf(p) != null) continue;
      final id = _missionIdOf(p);
      if (id.isEmpty || _serverDecisions.containsKey(id)) continue;
      aVerifier.add(id);
      if (aVerifier.length >= _maxVerifications) break;
    }
    if (aVerifier.isEmpty) return;

    // En parallele : enchainer 20 appels prendrait plusieurs secondes avant le
    // premier affichage. Chaque appel est borne pour ne jamais bloquer l'ecran.
    final resultats = await Future.wait(aVerifier.map((id) async {
      return MapEntry(id, await _acceptStatutBorne(id));
    }));
    if (!mounted) return;

    for (final e in resultats) {
      final statut = e.value;
      if (statut == null) {
        AppLog.warning('MISSIONS',
            'Etat de la mission ${e.key} illisible (mission.php) : elle reste affichee en attente.');
        continue; // appel en echec : on ne conclut rien
      }
      if (statut.isEmpty) continue; // pas encore decidee : rien a memoriser
      _serverDecisions[e.key] = statut;
      AppLog.info('MISSIONS',
          'Mission ${e.key} deja traitee cote serveur ("$statut") : retiree des missions en attente.');
    }
  }

  /// [AuthApi.getMissionAcceptStatut] avec un delai maximal : un serveur qui ne
  /// repond pas ne doit pas laisser l'ecran sur son indicateur de chargement.
  Future<String?> _acceptStatutBorne(String missionId) async {
    try {
      return await _loadAcceptStatut(missionId)
          .timeout(const Duration(seconds: 8));
    } on TimeoutException {
      return null;
    }
  }

  String _missionIdOf(Planning p) =>
      p.prestationId.isNotEmpty ? p.prestationId : p.ligneCmdId;

  /// Décision connue pour [p] : décision locale, puis état relu sur le serveur,
  /// puis repli sur les mots-clés du statut.
  String? _decisionOf(Planning p) {
    final id = _missionIdOf(p);

    // Ce que l'on vient de décider ici.
    final local = _localDecisions[id];
    if (local != null) return local;

    // Ce que `mission.php` a répondu pour une session précédente.
    final server = _serverDecisions[id];
    if (server != null) {
      final label = _labelOf(missionDecisionFromAcceptStatut(server));
      if (label != null) return label;
    }

    return _labelOf(missionDecisionOf(p));
  }

  String? _labelOf(MissionDecision? decision) {
    switch (decision) {
      case MissionDecision.accepted:
        return _kAccepted;
      case MissionDecision.refused:
        return _kRefused;
      case null:
        return null;
    }
  }

  bool _isCompleted(Planning p) {
    final raw = (p.statut).toLowerCase();
    if (raw.contains('term')) return true;
    if (raw.contains('venir')) return false;
    final d = DateTime.tryParse(p.datePres);
    if (d == null) return false;
    final now = DateTime.now();
    return d.isBefore(DateTime(now.year, now.month, now.day));
  }

  Future<void> _decide(Planning p, bool accept) async {
    final missionId = _missionIdOf(p);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(accept ? 'Accepter la mission' : 'Refuser la mission'),
        content: Text(accept
            ? 'Voulez-vous accepter la mission du ${p.nameEtabli} le ${_fmtDate(p)} ?'
            : 'Voulez-vous refuser la mission du ${p.nameEtabli} le ${_fmtDate(p)} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Non'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Oui'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _pendingMissionId = missionId);
    AppLog.info('MISSIONS',
        '${accept ? "Acceptation" : "Refus"} de la mission $missionId...');
    final ok = accept
        ? await AuthApi.acceptMission(missionId)
        : await AuthApi.cancelMission(missionId);
    if (!mounted) return;
    setState(() => _pendingMissionId = null);
    if (ok) {
      AppLog.success('MISSIONS', 'Mission $missionId : reponse enregistree.');
    } else {
      AppLog.error('MISSIONS', 'Mission $missionId : echec de l\'envoi.');
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? (accept ? 'Mission accept\u00e9e.' : 'Mission refus\u00e9e.')
            : (accept
                ? '\u00c9chec de l\'acceptation. R\u00e9essayez.'
                : '\u00c9chec du refus. R\u00e9essayez.')),
      ),
    );
    if (ok) {
      // Le serveur a accepté la décision, mais la liste `planning.php` ne la
      // remonte pas (`accept_statut` reste null). On la retient ici pour que la
      // mission quitte tout de suite la section "en attente de réponse".
      _localDecisions[missionId] = accept ? _kAccepted : _kRefused;
      _fetch();
    }
  }

  String _fmtDate(Planning p) {
    final d = DateTime.tryParse(p.datePres);
    return d == null ? p.datePres : DateFormat('dd/MM/yyyy', 'fr_FR').format(d);
  }

  String _hh(String t) => t.length >= 5 ? t.substring(0, 5) : t;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(selectedRoute: 'missions-confiees'),
      appBar: TopBarS(
        onNotificationPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => NotifScreen()),
          );
        },
        PageName: 'Missions confi\u00e9es',
        showBackButton: widget.showBackButton,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final plannings = _plannings;
    if (plannings == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final pending = plannings
        .where((p) => !_isCompleted(p) && _decisionOf(p) == null)
        .toList()
      ..sort((a, b) => a.datePres.compareTo(b.datePres));
    final decided = plannings.where((p) => _decisionOf(p) != null).toList();

    if (pending.isEmpty && decided.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetch,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 140),
            Icon(Icons.task_alt, color: AppColors.secondary, size: 64),
            SizedBox(height: 12),
            Center(
              child: Text(
                'Aucune mission \u00e0 confirmer.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetch,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (pending.isNotEmpty) ...[
            const _SectionLabel('Missions en attente de r\u00e9ponse'),
            ...pending.map(_missionCard),
          ],
          if (decided.isNotEmpty) ...[
            const _SectionLabel('R\u00e9ponses d\u00e9j\u00e0 envoy\u00e9es'),
            ...decided.map(_missionCard),
          ],
        ],
      ),
    );
  }

  Widget _missionCard(Planning p) {
    final decision = _decisionOf(p);
    final busy = _pendingMissionId == _missionIdOf(p);
    final bool accepted = decision == _kAccepted;
    final Color decisionColor = accepted ? const Color(0xFF16A34A) : Colors.red;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    p.nameEtabli.isNotEmpty ? p.nameEtabli : p.lieu,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (decision != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: decisionColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      decision,
                      style: TextStyle(
                        color: decisionColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _infoLine(Icons.calendar_today_outlined, _fmtDate(p)),
            _infoLine(
                Icons.access_time, '${_hh(p.heureDebut)} - ${_hh(p.heureFin)}'),
            if (p.lieu.isNotEmpty) _infoLine(Icons.location_on_outlined, p.lieu),
            if (p.salle.isNotEmpty) _infoLine(Icons.meeting_room_outlined, 'Salle ${p.salle}'),
            if (decision == null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: busy ? null : () => _decide(p, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                      icon: const Icon(Icons.close),
                      label: busy
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.red),
                            )
                          : const Text('Refuser'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: busy ? null : () => _decide(p, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.check),
                      label: busy
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Accepter'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _infoLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 15,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}