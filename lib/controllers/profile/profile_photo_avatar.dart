import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/apihelper.dart';
import '../../models/user.dart';

/// Photo de profil : touchez l'image ou l'icône caméra pour changer (envoi immédiat au serveur).
class ProfilePhotoAvatar extends StatefulWidget {
  const ProfilePhotoAvatar({
    super.key,
    this.radius = 65,
    this.editable = true,
    this.onPhotoUpdated,
  });

  final double radius;
  final bool editable;
  final VoidCallback? onPhotoUpdated;

  @override
  State<ProfilePhotoAvatar> createState() => _ProfilePhotoAvatarState();
}

class _ProfilePhotoAvatarState extends State<ProfilePhotoAvatar> {
  final ImagePicker _picker = ImagePicker();
  late Future<UserData?> _userFuture;
  File? _localPreview;
  bool _uploading = false;

  /// Timestamp-based cache buster pour forcer le rechargement des images réseau.
  int _cacheBuster = DateTime.now().millisecondsSinceEpoch;

  @override
  void initState() {
    super.initState();
    _userFuture = AuthApi.getLocalUserData();
  }

  String _imageUrl(String raw) {
    // Si le serveur retourne déjà une URL complète, on l'utilise directement
    if (raw.trim().startsWith('http')) {
      final sep = raw.contains('?') ? '&' : '?';
      return '${raw.trim()}${sep}v=$_cacheBuster';
    }
    return 'https://appariteur.com/appa/admins/user_images/${raw.trim()}?v=$_cacheBuster';
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
      );
      if (picked == null || !mounted) return;

      final file = File(picked.path);
      setState(() => _localPreview = file);
      await _upload(file);
    } catch (e) {
      print('ProfilePhotoAvatar _pickAndUpload error: $e');
      if (!mounted) return;
      setState(() => _localPreview = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'ouvrir l'appareil photo ou la galerie.")),
      );
    }
  }

  Future<void> _upload(File file) async {
    final user = await AuthApi.getLocalUserData();
    if (!mounted) return;
    if (user == null || user.userId == null || user.appariteurId == null) {
      setState(() => _localPreview = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible de charger le profil.')),
      );
      return;
    }

    setState(() => _uploading = true);
    try {
      // 1) Essayer d'abord l'upload photo seule (plus fiable)
      bool ok = await AuthApi.uploadProfilePhoto(file);

      // 2) Si l'upload photo seul échoue, tenter via updateProfile complet
      if (!ok) {
        print('ProfilePhotoAvatar: uploadProfilePhoto failed, trying updateProfile...');
        final payload = UserData(
          userId: user.userId,
          appariteurId: user.appariteurId,
          name: user.name ?? '',
          email: user.email ?? '',
          tel: user.tel ?? '',
          sexe: user.sexe ?? '',
          datenais: user.datenais ?? '',
          lieunais: user.lieunais ?? '',
          adresse: user.adresse ?? '',
          codepostal: user.codepostal ?? '',
          pays: user.pays ?? '',
        );
        final result = await AuthApi.updateProfile(payload, file);
        ok = result == true;
      }

      if (!mounted) return;

      if (ok) {
        // Vider le cache d'images de Flutter pour forcer le rechargement
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();

        // Rafraîchir les données depuis le serveur
        await AuthApi.getOnlineUserData();
        if (!mounted) return;

        // Rafraîchir les données locales et mettre à jour l'état
        final freshUser = await AuthApi.getLocalUserData();
        print('ProfilePhotoAvatar: After upload, image field = ${freshUser?.image}');

        setState(() {
          _localPreview = null;
          _uploading = false;
          _cacheBuster = DateTime.now().millisecondsSinceEpoch;
          _userFuture = Future.value(freshUser);
        });
        widget.onPhotoUpdated?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo mise à jour.')),
        );
        return;
      }

      // Échec
      setState(() {
        _localPreview = null;
        _uploading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Échec de l'envoi. Réessayez.")),
      );
    } catch (e) {
      print('ProfilePhotoAvatar _upload error: $e');
      if (!mounted) return;
      setState(() {
        _localPreview = null;
        _uploading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Échec de l'envoi. Réessayez.")),
      );
    }
  }

  Future<void> _showPhotoOptions() async {
    if (!widget.editable || _uploading || !mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Photo de profil',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Prendre une photo'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndUpload(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choisir dans la galerie'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickAndUpload(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _placeholder(double d) {
    return ColoredBox(
      color: Colors.grey.shade300,
      child: Icon(Icons.person, size: d * 0.45, color: Colors.grey.shade600),
    );
  }

  Widget _imageLayer(UserData? user, double d) {
    // Priorité 1 : aperçu local (pendant l'upload)
    if (_localPreview != null) {
      return Image.file(
        _localPreview!,
        width: d,
        height: d,
        fit: BoxFit.cover,
      );
    }

    // Priorité 2 : image réseau
    final name = user?.image;
    if (name != null && name.trim().isNotEmpty) {
      final url = _imageUrl(name);
      print('ProfilePhotoAvatar: Loading image from: $url');
      return Image.network(
        url,
        width: d,
        height: d,
        fit: BoxFit.cover,
        errorBuilder: (_, error, ___) {
          print('ProfilePhotoAvatar: Image.network error: $error');
          return _placeholder(d);
        },
      );
    }

    // Priorité 3 : placeholder
    return _placeholder(d);
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.radius * 2;
    final badge = widget.radius * 0.52;
    final primary = Theme.of(context).colorScheme.primary;

    return FutureBuilder<UserData?>(
      future: _userFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return SizedBox(
            width: d + 8,
            height: d + 8,
            child: Center(
              child: SizedBox(
                width: 32,
                height: 32,
                child: CircularProgressIndicator(strokeWidth: 2, color: primary),
              ),
            ),
          );
        }

        final user = snapshot.data;

        Widget avatar = ClipOval(
          child: SizedBox(
            width: d,
            height: d,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _imageLayer(user, d),
                if (_uploading)
                  Container(
                    color: Colors.black38,
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: widget.radius * 0.85,
                      height: widget.radius * 0.85,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );

        if (!widget.editable) {
          return Semantics(label: 'Photo de profil', child: avatar);
        }

        return Semantics(
          button: true,
          label: 'Changer la photo de profil',
          child: SizedBox(
            width: d + 4,
            height: d + 4,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _uploading ? null : _showPhotoOptions,
                    child: avatar,
                  ),
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Material(
                    color: primary,
                    elevation: 3,
                    shadowColor: Colors.black45,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _uploading ? null : _showPhotoOptions,
                      child: SizedBox(
                        width: badge,
                        height: badge,
                        child: Icon(
                          Icons.camera_alt,
                          size: badge * 0.48,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
