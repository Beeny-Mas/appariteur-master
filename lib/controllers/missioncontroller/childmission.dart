import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import '../../data/apihelper.dart';
import '../../models/missionuser.dart';
import '../../util/app_theme.dart';
import '../../util/releve_heures_pdf.dart';

class BodyM extends StatefulWidget {
  @override
  _BodyMState createState() => _BodyMState();
}

class _BodyMState extends State<BodyM> {
  DateTime now = DateTime.now();
  bool _hasSearched = false;
  DateTime? _startDate = DateTime.now();
  DateTime? _endDate = DateTime.now();
  List<Mission>? _missions = [];
  String? _totalHours = '';
  bool _isLoading = false; // generation du PDF en cours
  bool _isSearching = false; // appel API en cours

  // ---------------------------------------------------------------- decoration

  BoxDecoration get _cardDecoration => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      );

  Widget _iconBadge(IconData icon, Color color) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }

  // ------------------------------------------------------------------- filtres

  Widget _buildFilterCard() {
    return Container(
      decoration: _cardDecoration,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _iconBadge(Icons.event_note_outlined, AppColors.primary),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'P\u00e9riode \u00e0 consulter',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _buildDateField(true, 'Du', _startDate)),
              const SizedBox(width: 12),
              Expanded(child: _buildDateField(false, 'Au', _endDate)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildQuickChip('Ce mois', _thisMonthRange),
              _buildQuickChip('Mois dernier', _lastMonthRange),
              _buildQuickChip('30 derniers jours', _last30DaysRange),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primary.withOpacity(0.5),
                disabledForegroundColor: Colors.white70,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _isSearching ? null : _fetchMissions,
              icon: _isSearching
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.search),
              label: Text(
                _isSearching ? 'Recherche en cours...' : 'Rechercher',
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField(bool isStart, String label, DateTime? date) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _pickDate(context, isStart),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.primary.withOpacity(0.15)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 15, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    date == null
                        ? '--/--/----'
                        : DateFormat('dd/MM/yyyy', 'fr_FR').format(date),
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickChip(String label, void Function() applyRange) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: _isSearching
          ? null
          : () {
              applyRange();
              _fetchMissions();
            },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.06),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.primary.withOpacity(0.18)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  void _thisMonthRange() {
    final n = DateTime.now();
    setState(() {
      _startDate = DateTime(n.year, n.month, 1);
      _endDate = n;
    });
  }

  void _lastMonthRange() {
    final n = DateTime.now();
    setState(() {
      _startDate = DateTime(n.year, n.month - 1, 1);
      _endDate = DateTime(n.year, n.month, 0);
    });
  }

  void _last30DaysRange() {
    final n = DateTime.now();
    setState(() {
      _startDate = n.subtract(const Duration(days: 30));
      _endDate = n;
    });
  }

  // -------------------------------------------------------------------- resume

  Widget _buildSummaryRow(int missionCount) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _buildStatTile(
              value: (_totalHours != null && _totalHours!.isNotEmpty)
                  ? formatTotalHours(_totalHours!)
                  : '00h 00',
              label: 'HEURES TOTALES',
              icon: Icons.watch_later_outlined,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildStatTile(
              value: '$missionCount',
              label: missionCount > 1 ? 'MISSIONS' : 'MISSION',
              icon: Icons.assignment_turned_in_outlined,
              color: AppColors.secondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatTile({
    required String value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 21,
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
              fontSize: 10.5,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPdfButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.secondary,
          side: BorderSide(color: AppColors.secondary.withOpacity(0.6)),
          backgroundColor: AppColors.secondary.withOpacity(0.06),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onPressed: _isLoading ? null : _generatePdf,
        icon: _isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.secondary),
              )
            : const Icon(Icons.picture_as_pdf_outlined),
        label: Text(
          _isLoading ? 'G\u00e9n\u00e9ration du PDF...' : 'T\u00e9l\u00e9charger le rapport PDF',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------- missions

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  String _hhmm(String? raw) {
    if (raw == null || raw.isEmpty) return '--:--';
    return raw.length >= 5 ? raw.substring(0, 5) : raw;
  }

  Widget _buildMissionCard(Mission mission) {
    final month = DateFormat('MMM', 'fr_FR').format(mission.date);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  DateFormat('dd').format(mission.date),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 19,
                    height: 1.1,
                  ),
                ),
                Text(
                  month.replaceAll('.', '').toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 10,
                    letterSpacing: 0.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mission.etabli,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                _buildInfoLine(
                  Icons.access_time,
                  '${_hhmm(mission.heureDebut)} - ${_hhmm(mission.heureFin)}',
                ),
                if (mission.moment.isNotEmpty)
                  _buildInfoLine(Icons.wb_sunny_outlined, mission.moment),
                if (mission.lieu.isNotEmpty)
                  _buildInfoLine(Icons.location_on_outlined, mission.lieu),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.secondary.withOpacity(0.10),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _hhmm(mission.duree),
              style: const TextStyle(
                color: AppColors.secondary,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                  color: AppColors.textMuted, fontSize: 12.5),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    final bool empty = _hasSearched;
    final Color color = empty ? AppColors.secondary : AppColors.primary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      decoration: _cardDecoration,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              empty ? Icons.search_off : Icons.date_range_outlined,
              color: color,
              size: 30,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            empty
                ? 'Aucune mission sur cette p\u00e9riode'
                : 'Choisissez une p\u00e9riode',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            empty
                ? 'Essayez d\'\u00e9largir les dates de recherche.'
                : 'S\u00e9lectionnez des dates puis lancez la recherche pour voir vos missions effectu\u00e9es.',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- donnees

  String formatTotalHours(String totalHours) {
    List<String> parts = totalHours.split(':');
    if (parts.length < 2) return totalHours;
    String hours = parts[0].padLeft(2, '0');
    String minutes = parts[1].padLeft(2, '0');
    return '${hours}h ${minutes}';
  }

  Future<void> _pickDate(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStart ? (_startDate ?? DateTime.now()) : (_endDate ?? DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
      locale: const Locale('fr', 'FR'),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && picked != (isStart ? _startDate : _endDate)) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          // garde une periode coherente
          if (_endDate != null && _endDate!.isBefore(picked)) _endDate = picked;
        } else {
          _endDate = picked;
          if (_startDate != null && _startDate!.isAfter(picked)) _startDate = picked;
        }
      });
    }
  }

  void showToast(String message) {
    final snackBar = SnackBar(
      content: Text(message),
      backgroundColor: AppColors.primary,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(12),
    );
    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  Future<void> _fetchMissions() async {
    if (_startDate != null && _endDate != null) {
      setState(() => _isSearching = true);
      String formattedStartDate = DateFormat('yyyy-MM-dd').format(_startDate!);
      String formattedEndDate = DateFormat('yyyy-MM-dd').format(_endDate!);
      MissionEffUserResult? result =
          await AuthApi.getMissionsEffectuees(formattedStartDate, formattedEndDate);
      if (!mounted) return;
      if (result != null) {
        setState(() {
          _missions = result.missions ?? [];
          _totalHours = result.totalHours;
          _hasSearched = true; // Indiquer que la recherche a ete effectuee
          _isSearching = false;
        });
      } else {
        setState(() {
          _missions = [];
          _totalHours = null;
          _hasSearched = true;
          _isSearching = false;
        });
      }
    } else {
      showToast("Choisissez une date de debut et une date de fin.");
    }
  }

  // --------------------------------------------------------------------- PDF

  Future<String?> returnName() async {
    final user = await AuthApi.getLocalUserData();
    if (user != null) return user.name;
    return null;
  }

  Future<void> _generatePdf() async {
    if (_startDate == null || _endDate == null) {
      showToast('Choisissez une date de debut et une date de fin.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final bytes = await ReleveHeuresPdf.build(
        missions: _missions ?? const <Mission>[],
        nom: (await returnName()) ?? 'Nom non trouve',
        debut: _startDate!,
        fin: _endDate!,
        totalHeures: _totalHours,
      );

      final directory = await getApplicationDocumentsDirectory();
      final fileName =
          'releve-heures-${DateFormat('yyyyMMdd').format(_startDate!)}-${DateFormat('yyyyMMdd').format(_endDate!)}.pdf';
      final file = File('${directory.path}/$fileName');
      await file.writeAsBytes(bytes);

      if (!mounted) return;
      if (Theme.of(context).platform == TargetPlatform.android ||
          Theme.of(context).platform == TargetPlatform.iOS) {
        await Printing.layoutPdf(
          onLayout: (PdfPageFormat format) async => bytes,
          name: fileName,
        );
      } else {
        showToast('PDF généré et disponible dans les fichiers de l\'application.');
      }
    } catch (e) {
      if (mounted) showToast('Impossible de générer le PDF : $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final missions = _missions ?? const <Mission>[];
    final bool hasResults = _hasSearched && missions.isNotEmpty;

    return Container(
      color: AppColors.background,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          if (_hasSearched) await _fetchMissions();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            _buildFilterCard(),
            const SizedBox(height: 16),
            if (hasResults) ...[
              _buildSummaryRow(missions.length),
              const SizedBox(height: 12),
              _buildPdfButton(),
              const SizedBox(height: 22),
              _buildSectionLabel('D\u00e9tail des missions (${missions.length})'),
              ...missions.map(_buildMissionCard),
            ] else
              _buildPlaceholder(),
          ],
        ),
      ),
    );
  }
}
