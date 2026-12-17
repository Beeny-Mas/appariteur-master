import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../models/pv.dart';
import '../../../data/apihelper.dart';

class PvModal extends StatefulWidget {
  final PvItem pvItem;
  final VoidCallback onSaved;

  const PvModal({Key? key, required this.pvItem, required this.onSaved}) : super(key: key);

  @override
  State<PvModal> createState() => _PvModalState();
}

class _PvModalState extends State<PvModal> {
  final List<String> _examTypes = [
    'BAC',
    'BTS',
    'Université — Partiel',
    'Concours national',
    'Certification professionnelle',
    'Autre'
  ];

  String? _selectedExamType;
  final TextEditingController _candidatsCtrl = TextEditingController();
  final TextEditingController _presentsCtrl = TextEditingController();
  final TextEditingController _copiesCtrl = TextEditingController();
  final TextEditingController _observationCtrl = TextEditingController();

  bool _isSignedLocally = false;
  String _initials = '';
  String _signatureDate = '';
  bool _isLoading = false;
  int? _myAid;

  @override
  void initState() {
    super.initState();
    _populateFields();
    _loadCurrentUser();
  }

  /// Identifie l'appariteur connecte pour marquer la bonne ligne "(vous)"
  /// et afficher SES initiales dans le bloc signature.
  Future<void> _loadCurrentUser() async {
    final user = await AuthApi.getLocalUserData();
    if (!mounted || user == null) return;
    final me = widget.pvItem.coSurveillants
        .where((s) => s.aid != null && s.aid == user.appariteurId)
        .toList();
    setState(() {
      _myAid = user.appariteurId;
      if (me.isNotEmpty) {
        _initials = me.first.initials ?? _initials;
      } else if (_initials.isEmpty) {
        _initials = _initialsFrom(user.name);
      }
    });
  }

  static String _initialsFrom(String? fullName) {
    final parts = (fullName ?? '')
        .trim()
        .split(RegExp(r'[\s-]+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'XX';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1))
        .toUpperCase();
  }

  void _populateFields() {
    if (widget.pvItem.pv != null) {
      final detail = widget.pvItem.pv!;
      // Only set the dropdown value if it exists in the list, otherwise add it dynamically
      if (detail.typeExamen != null && detail.typeExamen!.isNotEmpty) {
        if (!_examTypes.contains(detail.typeExamen)) {
          _examTypes.add(detail.typeExamen!);
        }
        _selectedExamType = detail.typeExamen;
      } else {
        _selectedExamType = null;
      }
      _candidatsCtrl.text = detail.nbCandidats?.toString() ?? '';
      _presentsCtrl.text = detail.nbPresents?.toString() ?? '';
      _copiesCtrl.text = detail.nbCopiesRemises?.toString() ?? '';
      _observationCtrl.text = detail.myObservation ?? '';
    } else {
      _observationCtrl.text = widget.pvItem.myObs ?? '';
    }

    // Valeur d'attente : remplacee par _loadCurrentUser() des que l'appariteur
    // connecte est identifie (comparaison sur son appariteurId).
    if (widget.pvItem.coSurveillants.isNotEmpty) {
      _initials = widget.pvItem.coSurveillants.first.initials ?? 'XX';
    }

    _isSignedLocally = widget.pvItem.isSigned ?? false;
    if (_isSignedLocally) {
      _signatureDate = widget.pvItem.signedAt != null 
        ? DateFormat('dd/MM/yyyy').format(DateTime.parse(widget.pvItem.signedAt!))
        : DateFormat('dd/MM/yyyy').format(DateTime.now());
    }
  }

  @override
  void dispose() {
    _candidatsCtrl.dispose();
    _presentsCtrl.dispose();
    _copiesCtrl.dispose();
    _observationCtrl.dispose();
    super.dispose();
  }

  Future<void> _savePv() async {
    setState(() => _isLoading = true);
    
    int? nbCand = int.tryParse(_candidatsCtrl.text);
    int? nbPres = int.tryParse(_presentsCtrl.text);
    int? nbCop = int.tryParse(_copiesCtrl.text);

    bool success = await AuthApi.savePV(
      ligneCmdId: widget.pvItem.ligneCmdId ?? 0,
      typeExamen: _selectedExamType ?? '',
      nbCandidats: nbCand ?? 0,
      nbPresents: nbPres,
      nbCopiesRemises: nbCop,
      myObs: _observationCtrl.text,
      hasSigned: _isSignedLocally,
    );

    setState(() => _isLoading = false);

    if (success) {
      widget.onSaved();
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur lors de l\'enregistrement du PV')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    String formattedDate = '';
    if (widget.pvItem.date != null) {
      try {
        DateTime parsedDate = DateTime.parse(widget.pvItem.date!);
        formattedDate = DateFormat('dd/MM/yyyy').format(parsedDate);
      } catch (e) {
        formattedDate = widget.pvItem.dateRaw ?? '';
      }
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PV — ${widget.pvItem.salle ?? ''}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 18),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$formattedDate • ${widget.pvItem.hDebut ?? ''}–${widget.pvItem.hFin ?? ''} • ${widget.pvItem.client ?? ''}',
                        style: TextStyle(
                            color: Colors.grey.shade600, fontSize: 13),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                )
              ],
            ),
          ),
          const Divider(height: 1),
          
          // Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('DÉTAILS DE L\'EXAMEN', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 12),
                  
                  Row(
                    children: [
                      Expanded(
                        child: _buildDropdown('TYPE D\'EXAMEN'),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildTextField('NOMBRE DE CANDIDATS', _candidatsCtrl, TextInputType.number),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField('NOMBRE D\'ÉLÈVES PRÉSENTS\n(FACULTATIF)', _presentsCtrl, TextInputType.number),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildTextField('NOMBRE DE COPIES REMISES\n(FACULTATIF)', _copiesCtrl, TextInputType.number),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  const Text('SURVEILLANTS DE CETTE SALLE', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 12),
                  ...widget.pvItem.coSurveillants.map((surv) {
                    final bool isMe = _myAid != null && surv.aid == _myAid;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${surv.nomComplet} ${isMe ? "(vous)" : ""}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            surv.hasSigned == true ? 'Signé' : '— Non signé',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    );
                  }).toList(),

                  const SizedBox(height: 24),
                  const Text('OBSERVATIONS', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 4),
                  if (widget.pvItem.pv != null && widget.pvItem.pv!.observations.isNotEmpty) ...[
                    ...widget.pvItem.pv!.observations.map((obs) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text('${obs.nom}: ${obs.text}', style: TextStyle(color: Colors.grey.shade700)),
                    ))
                  ] else ...[
                    Text('Aucune observation des co-surveillants.', style: TextStyle(color: Colors.grey.shade500)),
                  ],
                  const SizedBox(height: 12),
                  const Text('VOTRE OBSERVATION', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _observationCtrl,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Saisissez votre observation ou incident...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),

                  const SizedBox(height: 24),
                  const Text('VOTRE SIGNATURE NUMÉRIQUE', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 12),
                  
                  _isSignedLocally
                    ? Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade100, style: BorderStyle.solid),
                        ),
                        child: Column(
                          children: [
                            Text(_initials, style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Color(0xFF0D253F))),
                            Container(width: 60, height: 2, color: const Color(0xFF0D253F), margin: const EdgeInsets.symmetric(vertical: 8)),
                            Text(_signatureDate, style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      )
                    : Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid), // Dashed normally, but solid is fine for now
                        ),
                        child: const Center(
                          child: Text('— Non signé —', style: TextStyle(color: Colors.grey)),
                        ),
                      ),
                      
                  const SizedBox(height: 16),
                  if (_isSignedLocally)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _isSignedLocally = false;
                          });
                        },
                        child: const Text('Effacer'),
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _isSignedLocally = true;
                          _signatureDate = DateFormat('dd/MM/yyyy').format(DateTime.now());
                        });
                      },
                      icon: const Icon(Icons.edit),
                      label: const Text('Signer avec mes initiales'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D253F),
                        foregroundColor: Colors.white,
                      ),
                    )
                ],
              ),
            ),
          ),
          
          // Footer
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 12,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Annuler'),
                ),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _savePv,
                  icon: _isLoading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save),
                  label: const Text('Enregistrer le PV'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    foregroundColor: Colors.white,
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildDropdown(String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(8),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              hint: const Text('— Sélectionner —'),
              value: _selectedExamType,
              items: _examTypes.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (val) {
                setState(() {
                  _selectedExamType = val;
                });
              },
            ),
          ),
        )
      ],
    );
  }

  Widget _buildTextField(String label, TextEditingController ctrl, TextInputType type) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12)),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          keyboardType: type,
          decoration: InputDecoration(
            hintText: 'Ex: 45',
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: Colors.grey.shade300),
            ),
          ),
        ),
      ],
    );
  }
}
