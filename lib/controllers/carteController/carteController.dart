import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../data/apihelper.dart';
import '../../models/user.dart';
import '../../util/profile_format.dart';

class CarteController extends StatefulWidget {
  const CarteController({Key? key}) : super(key: key);

  @override
  _CarteControllerState createState() => _CarteControllerState();
}

class _CarteControllerState extends State<CarteController> {
  Map<String, dynamic>? carteData;
  UserData? localUserData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _preventScreenshots();
  }

  Future<void> _loadUserData() async {
    try {
      final user = await AuthApi.getLocalUserData();
      final data = await AuthApi.getCarteData();
      if (mounted) {
        setState(() {
          localUserData = user;
          carteData = data;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void _preventScreenshots() {
    try {
      if (Platform.isAndroid) {
        SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
      }
    } catch (e) {
      // noop
    }
  }

  @override
  void dispose() {
    try {
      if (Platform.isAndroid) {
        SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.manual,
          overlays: SystemUiOverlay.values,
        );
        const MethodChannel('flutter/platform_channel')
            .invokeMethod('enableScreenshots');
      }
      if (Platform.isIOS) {
        const MethodChannel('flutter/platform_channel')
            .invokeMethod('enableScreenshots');
      }
    } catch (e) {
      print('Warning: enableScreenshots failed $e');
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    Map<String, dynamic>? profil = carteData?['profil'];
    if (profil == null && localUserData != null) {
      profil = {
        'nom_complet': localUserData!.name ?? '',
        'appariteur_id': localUserData!.appariteurId ?? 'N/A',
        'tel': localUserData!.tel ?? '',
        'email': localUserData!.email ?? '',
        'photo_url': localUserData!.image,
        'verification_url': 'https://appariteur.com',
        'date_creation': '',
      };
    }

    if (profil == null) {
      return const Center(
        child: Text(
          'Impossible de charger les données de la carte',
          style: TextStyle(color: Colors.black87),
        ),
      );
    }

    final nomComplet = (profil['nom_complet'] ?? '').toString();
    final nom = profil['nom'] ?? _splitName(nomComplet).$1;
    final prenom = profil['prenom'] ?? _splitName(nomComplet).$2;
    final idValue = (profil['id_formate'] ?? profil['appariteur_id']?.toString() ?? 'N/A').toString();
    final phone = (profil['tel'] ?? '').toString().isEmpty ? 'N/A' : profil['tel'].toString();
    final email = (profil['email'] ?? '').toString().isEmpty
        ? 'info@appariteur.com'
        : profil['email'].toString();
    final verificationUrl = (profil['verification_url'] ?? 'https://appariteur.com').toString();
    final dateCreation = (profil['date_creation'] ?? '24/12/2021').toString();

    // Resolving photoUrl from profile or local user data
    final String? rawPhoto = (profil['photo_url'] != null && profil['photo_url'].toString().trim().isNotEmpty)
        ? profil['photo_url'].toString().trim()
        : (profil['image'] != null && profil['image'].toString().trim().isNotEmpty)
            ? profil['image'].toString().trim()
            : (profil['photo'] != null && profil['photo'].toString().trim().isNotEmpty)
                ? profil['photo'].toString().trim()
                : localUserData?.image;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxW = constraints.maxWidth.clamp(300.0, 900.0);
            return SizedBox(
              width: maxW,
              child: AspectRatio(
                aspectRatio: 1.66,
                child: _ProfessionalCard(
                  nom: nom,
                  prenom: prenom,
                  appariteurId: idValue,
                  phone: phone,
                  email: email,
                  photoUrl: rawPhoto,
                  verificationUrl: verificationUrl,
                  dateCreation: dateCreation,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  (String, String) _splitName(String value) {
    // Meme regle que l'ecran profil et l'inscription : dernier mot = nom.
    final (nom, prenom) = ProfileFormat.splitName(value);
    if (nom.isEmpty) return ('N/A', '');
    return (nom.toUpperCase(), prenom.toUpperCase());
  }
}

class _ProfessionalCard extends StatelessWidget {
  final String nom;
  final String prenom;
  final String appariteurId;
  final String phone;
  final String email;
  final String? photoUrl;
  final String verificationUrl;
  final String dateCreation;

  const _ProfessionalCard({
    required this.nom,
    required this.prenom,
    required this.appariteurId,
    required this.phone,
    required this.email,
    required this.photoUrl,
    required this.verificationUrl,
    required this.dateCreation,
  });

  static const _red = Color(0xFFD8161F);
  static const _blue = Color(0xFF10235A);
  static const _grey = Color(0xFFB0B0B0);

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;
          const textScale = 0.84;
          double fs(double ratio) => w * ratio * textScale;
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(w * 0.022),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(w * 0.022),
              child: Stack(
                children: [
                  // Background texture
                  Positioned.fill(
                    child: CustomPaint(painter: _DiagonalLinesPainter()),
                  ),

                  // ===== HEADER =====
                  // White background left
                  Positioned(
                    left: 0,
                    top: 0,
                    width: w * 0.36,
                    height: h * 0.165,
                    child: const ColoredBox(color: Colors.white),
                  ),
                  // Red background right
                  Positioned(
                    left: w * 0.36,
                    top: 0,
                    right: 0,
                    height: h * 0.165,
                    child: const ColoredBox(color: _red),
                  ),
                  // Diagonal stripe 1
                  Positioned(
                    left: w * 0.295,
                    top: -h * 0.03,
                    child: Transform.rotate(
                      angle: 0.14,
                      child: Container(
                        width: w * 0.016,
                        height: h * 0.22,
                        color: _red,
                      ),
                    ),
                  ),
                  // Diagonal stripe 2
                  Positioned(
                    left: w * 0.335,
                    top: -h * 0.03,
                    child: Transform.rotate(
                      angle: 0.14,
                      child: Container(
                        width: w * 0.016,
                        height: h * 0.22,
                        color: _red,
                      ),
                    ),
                  ),
                  // Logo
                  Positioned(
                    left: w * 0.032,
                    top: h * 0.045,
                    child: Image.asset(
                      'assets/images/logo 2.jpg',
                      height: h * 0.09,
                      errorBuilder: (_, __, ___) => SizedBox(height: h * 0.09),
                    ),
                  ),
                  // "CARTE PROFESSIONNELLE"
                  Positioned(
                    right: w * 0.035,
                    top: h * 0.055,
                    child: Text(
                      'CARTE PROFESSIONNELLE',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: fs(0.038),
                        letterSpacing: 2.5,
                      ),
                    ),
                  ),

                  // ===== PHOTO =====
                  Positioned(
                    left: w * 0.032,
                    top: h * 0.21,
                    width: w * 0.195,
                    height: h * 0.52,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5F5F5),
                        borderRadius: BorderRadius.circular(w * 0.012),
                        border: Border.all(
                          color: const Color(0xFFDDDDDD),
                          width: 1.5,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(w * 0.01),
                        child: _buildPhoto(),
                      ),
                    ),
                  ),

                  // ===== MAIN CONTENT =====
                  // "SURVEILLANT D'EXAMENS"
                  Positioned(
                    left: w * 0.26,
                    top: h * 0.195,
                    child: Text(
                      "SURVEILLANT\nD'EXAMENS",
                      style: TextStyle(
                        color: _blue,
                        fontWeight: FontWeight.w800,
                        fontSize: fs(0.054),
                        height: 1.0,
                      ),
                    ),
                  ),
                  // Red underline
                  Positioned(
                    left: w * 0.26,
                    top: h * 0.40,
                    child: Container(
                      width: w * 0.07,
                      height: h * 0.012,
                      color: _red,
                    ),
                  ),
                  // NOM
                  Positioned(
                    left: w * 0.26,
                    top: h * 0.45,
                    child: _buildLabelValue('NOM', nom, w, fs(0.032)),
                  ),
                  // PRÉNOM
                  Positioned(
                    left: w * 0.26,
                    top: h * 0.52,
                    child: _buildLabelValue('PRÉNOM', prenom, w, fs(0.032)),
                  ),
                  // ID APPARITEUR
                  Positioned(
                    left: w * 0.26,
                    top: h * 0.595,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'ID APPARITEUR',
                          style: TextStyle(
                            color: _red,
                            fontWeight: FontWeight.w800,
                            fontSize: fs(0.032),
                          ),
                        ),
                        SizedBox(width: w * 0.012),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: w * 0.012,
                            vertical: h * 0.008,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8EBF5),
                            borderRadius: BorderRadius.circular(w * 0.008),
                          ),
                          child: Text(
                            appariteurId,
                            style: TextStyle(
                              color: _blue,
                              fontWeight: FontWeight.w800,
                              fontSize: fs(0.028),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Phone
                  Positioned(
                    left: w * 0.26,
                    top: h * 0.72,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.phone_outlined,
                            size: fs(0.028), color: _red),
                        SizedBox(width: w * 0.01),
                        Text(
                          phone,
                          style: TextStyle(
                            color: _blue,
                            fontWeight: FontWeight.w600,
                            fontSize: fs(0.034),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Email
                  Positioned(
                    left: w * 0.26,
                    top: h * 0.80,
                    right: w * 0.26,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.mail_outline, size: fs(0.028), color: _red),
                        SizedBox(width: w * 0.01),
                        Flexible(
                          child: Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _blue,
                              fontWeight: FontWeight.w600,
                              fontSize: fs(0.034),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ===== RIGHT COLUMN =====
                  // "POUR PLUS D'INFO"
                  Positioned(
                    right: w * 0.07,
                    top: h * 0.20,
                    child: Text(
                      "POUR PLUS\nD'INFO",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _red,
                        fontWeight: FontWeight.w700,
                        fontSize: fs(0.032),
                        height: 1.1,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  // QR Code
                  Positioned(
                    right: w * 0.05,
                    top: h * 0.34,
                    child: QrImageView(
                      data: verificationUrl,
                      version: QrVersions.auto,
                      size: w * 0.15,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: _blue,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: _blue,
                      ),
                    ),
                  ),
                  // "DATE DE CRÉATION"
                  Positioned(
                    right: w * 0.06,
                    top: h * 0.72,
                    child: Text(
                      'DATE DE CRÉATION',
                      style: TextStyle(
                        color: _grey,
                        fontSize: fs(0.018),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  // Date value
                  Positioned(
                    right: w * 0.082,
                    top: h * 0.77,
                    child: Text(
                      dateCreation,
                      style: TextStyle(
                        color: _blue,
                        fontWeight: FontWeight.w700,
                        fontSize: fs(0.032),
                      ),
                    ),
                  ),

                  // ===== FOOTER =====
                  // "APPARITEUR SAS"
                  Positioned(
                    left: w * 0.032,
                    bottom: h * 0.028,
                    child: Text(
                      'APPARITEUR SAS',
                      style: TextStyle(
                        color: _blue,
                        fontWeight: FontWeight.w800,
                        fontSize: fs(0.042),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  // Website
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: h * 0.035,
                    child: Center(
                      child: Text(
                        'www.appariteur.com',
                        style: TextStyle(
                          color: _grey,
                          fontSize: fs(0.024),
                        ),
                      ),
                    ),
                  ),
                  // SIRET
                  Positioned(
                    right: w * 0.032,
                    bottom: h * 0.028,
                    child: Text(
                      'SIRET : 123 456 789 00012',
                      style: TextStyle(
                        color: _grey,
                        fontSize: fs(0.02),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLabelValue(
      String label, String value, double w, double fontSize) {
    return SizedBox(
      width: w * 0.42,
      child: Row(
        children: [
          Text(
            '$label  ',
            style: TextStyle(
              color: _red,
              fontWeight: FontWeight.w800,
              fontSize: fontSize,
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _blue,
                fontWeight: FontWeight.w700,
                fontSize: fontSize,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoto() {
    if (photoUrl != null && photoUrl!.trim().isNotEmpty) {
      final raw = photoUrl!.trim();
      final primaryUrl = _formatImageUrl(raw, 'admin/user_images');
      final secondaryUrl = _formatImageUrl(raw, 'appa/admins/user_images');

      return Image.network(
        primaryUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          if (secondaryUrl != primaryUrl) {
            return Image.network(
              secondaryUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallbackPhoto(),
            );
          }
          return _fallbackPhoto();
        },
      );
    }
    return _fallbackPhoto();
  }

  String _formatImageUrl(String raw, String defaultPath) {
    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }
    if (raw.startsWith('/')) {
      return 'https://appariteur.com$raw';
    }
    if (raw.startsWith('admin/') || raw.startsWith('appa/')) {
      return 'https://appariteur.com/$raw';
    }
    return 'https://appariteur.com/$defaultPath/$raw';
  }

  Widget _fallbackPhoto() {
    return Container(
      color: const Color(0xFFF0F0F0),
      alignment: Alignment.center,
      child: const Icon(
        Icons.person_outline_rounded,
        size: 48,
        color: Color(0xFFBBBBBB),
      ),
    );
  }
}

class _DiagonalLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFF0F2F5)
      ..strokeWidth = 1.0;

    const spacing = 18.0;
    final diagonal =
        math.sqrt(size.width * size.width + size.height * size.height);

    for (double i = -diagonal; i < diagonal * 2; i += spacing) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i - size.height, size.height),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
