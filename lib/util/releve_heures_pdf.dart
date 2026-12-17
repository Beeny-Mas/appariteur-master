import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/missionuser.dart';

/// Construction du releve d'heures (recapitulatif des missions effectuees).
///
/// Mise en page : logo Appariteur, filet, titre "Releve d'heures — NOM",
/// sous-titre periode + date de generation, puis un tableau
/// Date / Etablissement / Mission / Heure debut / Heure fin / Duree / Salle-Lieu
/// termine par une ligne TOTAL.
class ReleveHeuresPdf {
  // Largeurs des colonnes (A4 = 595.28pt - 2 x 28pt de marge = 539.28pt)
  static const double _colDate = 60;
  static const double _colEtab = 108;
  static const double _colMission = 74;
  static const double _colDebut = 46;
  static const double _colFin = 42;
  static const double _colDuree = 42;
  static const double _colLieu = 167;

  static const PdfColor _borderColor = PdfColors.grey600;
  static const double _borderWidth = 0.5;
  static const pw.BorderSide _side =
      pw.BorderSide(color: _borderColor, width: _borderWidth);

  /// "08:45:00" / "8:45" -> "08h45"
  static String hhmm(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '--h--';
    final parts = raw.trim().split(':');
    if (parts.length < 2) return raw.trim();
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return '${h.toString().padLeft(2, '0')}h${m.toString().padLeft(2, '0')}';
  }

  /// "04:30:00" / "21:05" -> "4h30" / "21h05"
  static String duree(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '--';
    final parts = raw.trim().split(':');
    if (parts.length < 2) return raw.trim();
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return '${h}h${m.toString().padLeft(2, '0')}';
  }

  /// Polices embarquees dans l'app : le PDF reste identique hors connexion et
  /// les accents / tirets cadratins sont toujours rendus (Helvetica ne les gere pas).
  static Future<pw.Font> _loadFont(String asset) async {
    return pw.Font.ttf(await rootBundle.load(asset));
  }

  static Future<pw.ImageProvider?> _loadLogo() async {
    try {
      final data = await rootBundle.load('assets/images/logo2sansfond.png');
      return pw.MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }

  static pw.Widget _headerCell(String label) {
    return pw.Container(
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: pw.Text(
        label,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8.5),
      ),
    );
  }

  static pw.Widget _cell(
    String text, {
    bool left = false,
    bool bold = false,
    double size = 8,
    PdfColor color = PdfColors.black,
  }) {
    return pw.Container(
      alignment: left ? pw.Alignment.centerLeft : pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
      child: pw.Text(
        text,
        textAlign: left ? pw.TextAlign.left : pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: size,
          color: color,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  /// Cellule "Date" : la date, puis le moment (Matinee / Soiree) en petit gris.
  static pw.Widget _dateCell(Mission mission) {
    return pw.Container(
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(
            DateFormat('dd/MM/yyyy').format(mission.date),
            style: const pw.TextStyle(fontSize: 8),
          ),
          if (mission.moment.trim().isNotEmpty)
            pw.Text(
              mission.moment.trim(),
              style: const pw.TextStyle(fontSize: 6.5, color: PdfColors.grey600),
            ),
        ],
      ),
    );
  }

  static Future<Uint8List> build({
    required List<Mission> missions,
    required String nom,
    required DateTime debut,
    required DateTime fin,
    String? totalHeures,
    DateTime? generatedAt,
  }) async {
    final font = await _loadFont('assets/fonts/Roboto-Regular.ttf');
    final fontBold = await _loadFont('assets/fonts/Roboto-Bold.ttf');
    final logo = await _loadLogo();

    final debutTxt = DateFormat('dd/MM/yyyy').format(debut);
    final finTxt = DateFormat('dd/MM/yyyy').format(fin);
    final genereTxt =
        DateFormat("dd-MM-yyyy 'à' HH:mm").format(generatedAt ?? DateTime.now());

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: fontBold),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        build: (pw.Context context) => [
          if (logo != null)
            pw.Row(children: [pw.Image(logo, width: 56)]),
          pw.SizedBox(height: 10),
          pw.Divider(color: _borderColor, thickness: 0.8, height: 1),
          pw.SizedBox(height: 20),
          pw.Center(
            child: pw.Text(
              'Relevé d\'heures — $nom',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 15),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Center(
            child: pw.Text(
              'Du $debutTxt au $finTxt · Généré le $genereTxt',
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Table(
            border: pw.TableBorder.all(color: _borderColor, width: _borderWidth),
            columnWidths: const {
              0: pw.FixedColumnWidth(_colDate),
              1: pw.FixedColumnWidth(_colEtab),
              2: pw.FixedColumnWidth(_colMission),
              3: pw.FixedColumnWidth(_colDebut),
              4: pw.FixedColumnWidth(_colFin),
              5: pw.FixedColumnWidth(_colDuree),
              6: pw.FixedColumnWidth(_colLieu),
            },
            children: [
              pw.TableRow(
                children: [
                  _headerCell('Date'),
                  _headerCell('Établissement'),
                  _headerCell('Mission'),
                  _headerCell('Heure début'),
                  _headerCell('Heure fin'),
                  _headerCell('Durée'),
                  _headerCell('Salle / Lieu'),
                ],
              ),
              ...missions.map(
                (mission) => pw.TableRow(
                  children: [
                    _dateCell(mission),
                    _cell(mission.etabli),
                    _cell(mission.numCmd),
                    _cell(hhmm(mission.heureDebut)),
                    _cell(hhmm(mission.heureFin)),
                    _cell(duree(mission.duree)),
                    _cell(mission.lieu, left: true),
                  ],
                ),
              ),
              if (missions.isEmpty)
                pw.TableRow(
                  children: [
                    _cell('—'),
                    _cell('Aucune mission sur cette période'),
                    _cell('—'),
                    _cell('—'),
                    _cell('—'),
                    _cell('—'),
                    _cell('', left: true),
                  ],
                ),
            ],
          ),
          // Ligne TOTAL, alignee sur les colonnes du tableau ci-dessus.
          pw.Table(
            border: const pw.TableBorder(
              left: _side,
              right: _side,
              bottom: _side,
              verticalInside: _side,
            ),
            columnWidths: const {
              0: pw.FixedColumnWidth(
                  _colDate + _colEtab + _colMission + _colDebut + _colFin),
              1: pw.FixedColumnWidth(_colDuree),
              2: pw.FixedColumnWidth(_colLieu),
            },
            children: [
              pw.TableRow(
                children: [
                  _cell(
                    'TOTAL — ${missions.length} mission${missions.length > 1 ? 's' : ''}',
                    left: true,
                    bold: true,
                    size: 8.5,
                  ),
                  _cell(duree(totalHeures), bold: true, size: 8.5),
                  _cell('', left: true),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    return pdf.save();
  }
}
