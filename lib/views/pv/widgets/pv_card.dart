import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/pv.dart';

class PvCard extends StatelessWidget {
  final PvItem pv;
  final VoidCallback onRemplir;

  const PvCard({Key? key, required this.pv, required this.onRemplir}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    int surveillantsCount = pv.coSurveillants.length;
    bool isSigned = pv.isSigned ?? false;
    bool hasPvData = pv.pv != null;

    String statusText = 'À CRÉER';
    Color statusColor = Colors.grey.shade200;
    Color statusTextColor = Colors.black87;

    if (isSigned) {
      statusText = 'SIGNÉ';
      statusColor = Colors.green.shade50;
      statusTextColor = Colors.green.shade800;
    } else if (hasPvData || (pv.myObs != null && pv.myObs!.isNotEmpty)) {
      statusText = 'EN COURS';
      statusColor = Colors.orange.shade50;
      statusTextColor = Colors.orange.shade800;
    }

    String formattedDate = '';
    if (pv.date != null) {
      try {
        DateTime parsedDate = DateTime.parse(pv.date!);
        formattedDate = DateFormat('dd/MM/yyyy').format(parsedDate);
      } catch (e) {
        formattedDate = pv.dateRaw ?? '';
      }
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.description, color: Colors.red.shade400),
            ),
            const SizedBox(width: 16),
            
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${pv.salle ?? ''} — ${pv.client ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$formattedDate • ${pv.hDebut ?? ''}–${pv.hFin ?? ''} • ${pv.titre ?? ''}',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '$surveillantsCount surveillant${surveillantsCount > 1 ? 's' : ''}',
                      style: TextStyle(color: Colors.blue.shade700, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Right Actions
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(color: statusTextColor, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: onRemplir,
                  icon: const Icon(Icons.edit, size: 16, color: Colors.redAccent),
                  label: const Text(
                    'Remplir',
                    style: TextStyle(color: Colors.redAccent),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    backgroundColor: Colors.red.shade50,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}
