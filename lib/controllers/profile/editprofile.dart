import 'dart:async';
import 'dart:io';
import 'package:appariteur/controllers/loginController/childlogin.dart';
import 'package:appariteur/views/widgets/addonglobal/topbar.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/apihelper.dart';
import '../../models/user.dart';
import '../../util/profile_format.dart';

class ProfilePageEdit extends StatefulWidget {
  final UserData? userData;

  const ProfilePageEdit({Key? key, this.userData}) : super(key: key);

  @override
  _ProfilePageEditState createState() => _ProfilePageEditState();
}

class _ProfilePageEditState extends State<ProfilePageEdit> {
  final ImagePicker _picker = ImagePicker();
  File? _imageFile;
  bool _isSaving = false;
  // Seuls les champs de l'espace web sont modifiables ici. Les autres
  // (sexe, naissance, adresse...) sont renvoyes tels quels a l'enregistrement.
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _prenomController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telController = TextEditingController();

  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _emailController.dispose();
    _telController.dispose();
    super.dispose();
  }

  UserData? userData;

  Future<void> getUserData() async {
    try {
      UserData? fetchedUserData = await AuthApi.getLocalUserData();
      if (fetchedUserData == null || fetchedUserData.userId == null || fetchedUserData.appariteurId == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Echec de récupération des données utilisateur')));
        return;
      }
      setState(() {
        userData = fetchedUserData;
        _initializeControllers(fetchedUserData);
      });
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Echec de récupération des données utilisateur')));
    }
  }

  @override
  void initState() {
    super.initState();
    getUserData();
  }

  void _initializeControllers(UserData fetchedUserData) {
    final (nomDeduit, prenomDeduit) = ProfileFormat.splitName(fetchedUserData.name);
    final nom = (fetchedUserData.nom ?? '').trim();
    final prenom = (fetchedUserData.prenom ?? '').trim();
    _nomController.text = nom.isNotEmpty ? nom : nomDeduit;
    _prenomController.text = prenom.isNotEmpty ? prenom : prenomDeduit;
    _emailController.text = (fetchedUserData.email ?? '').trim();
    _telController.text = ProfileFormat.normalizePhone(fetchedUserData.tel);
  }

  String? _networkProfileImageUrl() {
    final img = userData?.image;
    if (img == null || img.trim().isEmpty) return null;
    return "https://appariteur.com/appa/admins/user_images/$img";
  }

  ImageProvider? _getProfileImageProvider() {
    if (_imageFile != null) {
      return FileImage(_imageFile!);
    }
    final url = _networkProfileImageUrl();
    if (url != null) {
      return NetworkImage(url);
    }
    return null;
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
      );
      if (pickedFile == null) return; // l'utilisateur a annulé
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'ouvrir l'appareil photo/la galerie.")),
      );
    }
  }

  void _removeSelectedPhoto() {
    setState(() => _imageFile = null);
  }

  Future<void> _showPhotoOptions() async {
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  "Photo de profil",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                const Text("Choisissez une option."),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.photo_camera),
                  title: const Text("Prendre une photo"),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text("Choisir dans la galerie"),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                if (_imageFile != null)
                  ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: const Text("Annuler la photo choisie"),
                    onTap: () {
                      Navigator.pop(context);
                      _removeSelectedPhoto();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _updateProfile() async {
    if (userData == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Echec de récupération des données utilisateur')));
      return;
    }
    if (_isSaving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final nom = _nomController.text.trim();
    final prenom = _prenomController.text.trim();
    final tel = ProfileFormat.normalizePhone(_telController.text);
    _telController.text = tel;

    final actuel = userData!;
    UserData updatedUserData = UserData(
      userId: actuel.userId,
      appariteurId: actuel.appariteurId,
      // Le serveur garde un nom complet : "Prenom Nom", comme a l'inscription.
      name: ProfileFormat.fullName(nom, prenom),
      nom: nom,
      prenom: prenom,
      email: _emailController.text.trim(),
      tel: tel,
      // Champs non affiches : valeurs actuelles, inchangees.
      sexe: actuel.sexe,
      datenais: actuel.datenais,
      lieunais: actuel.lieunais,
      adresse: actuel.adresse,
      codepostal: actuel.codepostal,
      pays: actuel.pays,
    );

    setState(() => _isSaving = true);
    try {
      final bool? success = await AuthApi.updateProfile(updatedUserData, _imageFile);
      if (!mounted) return;

      if (success == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profil mis à jour.")),
        );
        Navigator.of(context).pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Échec de la mise à jour. Réessayez.")),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: TopBarS(onNotificationPressed: (){}, PageName: "Modifier le profil",showBackButton: true,),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(10.0),
          child: Column(
            children: <Widget>[
              const SizedBox(height: 8),
              Semantics(
                button: true,
                label: 'Changer la photo de profil',
                child: SizedBox(
                  width: 138,
                  height: 138,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _isSaving ? null : _showPhotoOptions,
                          child: CircleAvatar(
                            radius: 65,
                            backgroundColor: Colors.grey.shade300,
                            backgroundImage: _getProfileImageProvider(),
                            child: (_imageFile == null && _networkProfileImageUrl() == null)
                                ? Icon(Icons.person, size: 64, color: Colors.grey.shade600)
                                : null,
                          ),
                        ),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Material(
                          color: Theme.of(context).colorScheme.primary,
                          elevation: 3,
                          shadowColor: Colors.black45,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _isSaving ? null : _showPhotoOptions,
                            child: SizedBox(
                              width: 34,
                              height: 34,
                              child: Icon(
                                Icons.camera_alt,
                                size: 16,
                                color: Theme.of(context).colorScheme.onPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Touchez la photo pour la modifier',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey.shade700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _nomController,
                      decoration: const InputDecoration(labelText: "Nom *"),
                      textCapitalization: TextCapitalization.words,
                      validator: (v) => (v ?? '').trim().isEmpty ? 'Le nom est obligatoire' : null,
                    ),
                    TextFormField(
                      controller: _prenomController,
                      decoration: const InputDecoration(labelText: "Prénom *"),
                      textCapitalization: TextCapitalization.words,
                      validator: (v) => (v ?? '').trim().isEmpty ? 'Le prénom est obligatoire' : null,
                    ),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(labelText: "Email *"),
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      validator: (v) => ProfileFormat.isValidEmail(v ?? '') ? null : 'Email invalide',
                    ),
                    TextFormField(
                      controller: _telController,
                      decoration: const InputDecoration(
                        labelText: "Téléphone",
                        hintText: "+33 6 12 34 56 78",
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (v) => ProfileFormat.isValidPhone(ProfileFormat.normalizePhone(v))
                          ? null
                          : 'Numéro invalide (ex. 06 12 34 56 78 ou +33612345678)',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _updateProfile,
                  child: _isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Enregistrer', style: TextStyle(color: Colors.blue)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
