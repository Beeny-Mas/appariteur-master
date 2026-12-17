import 'package:appariteur/controllers/loginController/childlogin.dart';
import 'package:appariteur/controllers/profile/profile_photo_avatar.dart';
import 'package:appariteur/views/widgets/addonglobal/topbar.dart';
import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/user.dart';
import '../../data/apihelper.dart';
import 'editprofile.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../util/responsive.dart';
import '../../util/profile_format.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({Key? key}) : super(key: key);

  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // Les memes informations que la page "Mon profil" de l'espace web.
  String _nom = '';
  String _prenom = '';
  String _email = '';
  String _tel = '';
  String _idAppariteur = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  /// Affiche d'abord les donnees locales, puis les remplace par celles du
  /// serveur (profil + carte) pour coller a ce que montre l'espace web.
  Future<void> _loadProfile() async {
    final local = await AuthApi.getLocalUserData();
    if (local != null) _apply(local, null);
    if (mounted) setState(() => _loading = local == null);

    final results = await Future.wait<dynamic>([
      AuthApi.getOnlineUserData(),
      AuthApi.getCarteData(),
    ]);
    final online = results[0] as UserData? ?? await AuthApi.getLocalUserData();
    final carte = results[1] as Map<String, dynamic>?;
    if (!mounted) return;
    setState(() {
      if (online != null) _apply(online, carte?['profil'] as Map<String, dynamic>?);
      _loading = false;
    });
  }

  void _apply(UserData user, Map<String, dynamic>? carteProfil) {
    String txt(dynamic v) => (v ?? '').toString().trim();

    final (nomDeduit, prenomDeduit) = ProfileFormat.splitName(user.name);
    final nom = txt(user.nom).isNotEmpty ? txt(user.nom) : txt(carteProfil?['nom']);
    final prenom = txt(user.prenom).isNotEmpty ? txt(user.prenom) : txt(carteProfil?['prenom']);
    // La carte renvoie le nom en majuscules : on ne la prend que si le profil
    // ne donne rien, et on prefere alors la casse du nom complet.
    _nom = nom.isNotEmpty && nom.toUpperCase() != nomDeduit.toUpperCase() ? nom : nomDeduit;
    _prenom = prenom.isNotEmpty && prenom.toUpperCase() != prenomDeduit.toUpperCase() ? prenom : prenomDeduit;

    _email = txt(user.email);
    _tel = ProfileFormat.normalizePhone(user.tel);

    final idFormate = txt(carteProfil?['id_formate']);
    _idAppariteur = idFormate.isNotEmpty ? idFormate : txt(user.appariteurId);
  }

  Future<void> _openEdit() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const ProfilePageEdit()),
    );
    // Au retour, recharger pour afficher ce qui vient d'etre enregistre.
    if (mounted) _loadProfile();
  }

  void _showEditConfirmationDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Modifier le profil"),
          content: Text("Vous allez pouvoir modifier vos informations. Rien n'est envoyé avant de valider. Voulez-vous continuer ?"),
          actions: <Widget>[
            TextButton(
              child: Text("Non"),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text("Oui"),
              onPressed: () {
                Navigator.of(context).pop();
                _openEdit();
              },
            ),
          ],
        );
      },
    );
  }

  void _showDeleteAccountDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("ATTENTION", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red, size: 50),
              SizedBox(height: 20),
              Text(
                "Vous êtes sur le point de supprimer votre compte.",
                style: TextStyle(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 10),
              Text(
                "Cette action est IRRÉVERSIBLE !",
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 20),
              Text(
                "Êtes-vous absolument sûr de vouloir continuer ?",
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: Text("Annuler", style: TextStyle(color: Colors.grey)),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text("Oui, supprimer mon compte", style: TextStyle(color: Colors.red)),
              onPressed: () {
                Navigator.of(context).pop();
                _confirmAccountDeactivation();
              },
            ),
          ],
        );
      },
    );
  }

  void _confirmAccountDeactivation() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("DERNIÈRE CHANCE", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, color: Colors.red, size: 50),
              SizedBox(height: 20),
              Text(
                "Êtes-vous vraiment sûr de vouloir supprimer votre compte ?",
                style: TextStyle(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 10),
              Text(
                "Cette action ne peut pas être annulée !",
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: Text('Non, annuler', style: TextStyle(color: Colors.grey)),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: Text('Oui, je suis sûr', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              onPressed: () async {
                Navigator.of(context).pop(); // Ferme le dialogue

                // Vérifier la connexion internet
                var connectivityResult = await (Connectivity().checkConnectivity());
                if (connectivityResult == ConnectivityResult.none) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Pas de connexion internet. Veuillez réessayer plus tard.')),
                  );
                  return;
                }


                _showDeletionSuccessDialog();

                bool success = await AuthApi.deleteAccount();
                if (success) {
                  await AuthApi.logout();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Échec de la suppression du compte')),
                  );
                }
              },
            ),
          ],
        );
      },
    );
  }

  void _showDeletionSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        Future.delayed(Duration(seconds: 3), () {
          Navigator.of(context).pop(true); // Ferme le dialogue après 2 secondes
          Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => SignInScreen()),
                (Route<dynamic> route) => false,
          );
        });
        return AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Expanded(child: Text("Compte supprimé, redirection en cours...")),
            ],
          ),
        );
      },
    );
  }


  Widget _field(String label, String value, {bool required = false}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              text: label.toUpperCase(),
              children: [
                if (required)
                  const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
              ],
            ),
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 4),
          SelectableText(
            value.isEmpty ? '—' : value,
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = refWidth(context);
    final theme = Theme.of(context);
    final nomComplet = ProfileFormat.fullName(_nom, _prenom);

    return Scaffold(
      appBar: TopBarS(onNotificationPressed: () {}, PageName: "Mon compte", showBackButton: true),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProfile,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(w / 30),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const SizedBox(height: 8),
                    const Center(child: ProfilePhotoAvatar()),
                    const SizedBox(height: 12),
                    if (nomComplet.isNotEmpty)
                      Text(
                        nomComplet,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    if (_idAppariteur.isNotEmpty)
                      Text(
                        'ID appariteur : $_idAppariteur',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey.shade700),
                      ),
                    const SizedBox(height: 16),
                    Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.0)),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text('Informations personnelles',
                                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                            const Divider(height: 24),
                            _field('Nom', _nom, required: true),
                            _field('Prénom', _prenom, required: true),
                            _field('Email', _email, required: true),
                            _field('Téléphone', _tel),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _showEditConfirmationDialog,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Modifier le profil'),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _showDeleteAccountDialog,
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text('Suppression de compte', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
