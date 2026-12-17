import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/apihelper.dart';

class ProfileImgEditing extends StatefulWidget {
  const ProfileImgEditing({
    super.key,
  });

  @override
  ProfileImgEditingState createState() => ProfileImgEditingState();
}

class ProfileImgEditingState extends State<ProfileImgEditing> {
  String imagePath = "";
  final ImagePicker _picker = ImagePicker();

  String _profileImageUrl(String imageFileName) {
    return "https://appariteur.com/appa/admins/user_images/$imageFileName";
  }

  ImageProvider? _getProfileImageProvider(String? networkUrl) {
    if (imagePath.isNotEmpty) {
      return FileImage(File(imagePath));
    }
    if (networkUrl != null) {
      return NetworkImage(networkUrl);
    }
    return null;
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
      );
      if (picked == null) return; // annulation
      setState(() {
        imagePath = picked.path;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'ouvrir l'appareil photo/la galerie.")),
      );
    }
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
                  "Changer la photo",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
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
                if (imagePath.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: const Text("Annuler la photo choisie"),
                    onTap: () {
                      Navigator.pop(context);
                      setState(() => imagePath = "");
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: AuthApi.getLocalUserData(),
      builder: (context, snapshot) {
        final user = snapshot.data;
        final networkUrl = (user?.image != null && user!.image!.trim().isNotEmpty)
            ? _profileImageUrl(user.image!)
            : null;

        return SizedBox(
          height: 120,
          width: 120,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircleAvatar(
                radius: 60,
                backgroundColor: Colors.transparent,
                backgroundImage: _getProfileImageProvider(networkUrl),
                child: (imagePath.isEmpty && networkUrl == null)
                    ? const Icon(Icons.person, size: 48)
                    : null,
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: SizedBox(
                  height: 46,
                  width: 46,
                  child: TextButton(
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(50),
                        side: const BorderSide(color: Colors.blueGrey),
                      ),
                      backgroundColor: const Color(0xFFF5F6F9),
                    ),
                    onPressed: _showPhotoOptions,
                    child: const Icon(Icons.camera_alt, color: Colors.black87),
                  ),
                ),
              )
            ],
          ),
        );
      },
    );
  }
}