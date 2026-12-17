import 'package:appariteur/controllers/loginController/childlogin.dart';
import 'package:flutter/material.dart';

import '../../../data/apihelper.dart';
import '../../../util/app_theme.dart';
import '../../contrat/contrabody.dart';
import '../../document/documentbody.dart';
import '../../fiche paie/fichevue.dart';
import '../../mission/missionvue.dart';
import '../../profil/profile_menu_placeholder.dart';
import '../../profil/profilevue.dart';
import '../../pv/pv_page.dart';

class AppDrawer extends StatelessWidget {
  final String selectedRoute;

  const AppDrawer({super.key, required this.selectedRoute});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      // Material et non Container : un fond pose par un Container (ColoredBox)
      // masque les effets d'appui des ListTile du menu. Material sert de
      // surface aux encres et supprime l'avertissement Flutter.
      child: Material(
        color: AppColors.primary,
        child: SafeArea(
          child: Column(
            children: [
              const _DrawerHeader(),
              Expanded(
                child: ListView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  children: [
                    const _SectionTitle('MENU PRINCIPAL'),
                    // Ex-"Missions effectuees" : renomme Reporting et deplace
                    // ici, l'onglet de la bottom bar est desormais
                    // "Missions confiees".
                    _item(context, 'reporting', Icons.bar_chart_outlined,
                        'Reporting', const MissionScreen()),
                    _item(
                        context,
                        'pv',
                        Icons.description_outlined,
                        'Proces verbal',
                        const PvPage()),
                    _item(context, 'documents', Icons.folder_outlined,
                        'Documents', const DocumentShild()),
                    _item(context, 'fiche', Icons.payments_outlined,
                        'Fiche de paie', const FicheVue()),
                    const SizedBox(height: 8),
                    const _SectionTitle('SUPPORT'),
                    _item(
                        context,
                        'contact',
                        Icons.support_agent_outlined,
                        'Nous contacter',
                        const ProfileMenuPlaceholder(
                            title: 'Nous contacter',
                            description:
                                'Cette section sera bientot disponible.',
                            icon: Icons.support_agent_outlined)),
                    const SizedBox(height: 8),
                    _item(context, 'contrats', Icons.assignment_outlined,
                        'Contrats', const ContratVue()),
                  ],
                ),
              ),
              const Divider(height: 1, color: Colors.white24),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.white),
                title: const Text('Deconnexion',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, color: Colors.white)),
                onTap: () async {
                  await AuthApi.logout();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => SignInScreen()),
                    (route) => false,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, String route, IconData icon, String label,
      Widget destination) {
    final isSelected = selectedRoute == route;
    // Le fond de l'element selectionne est porte par un Material local, pas par
    // `tileColor` : le Drawer est enveloppe dans un Container colore, et
    // `tileColor` y perd ses effets d'appui (avertissement Flutter).
    return Material(
      color: isSelected ? Colors.white24 : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(icon, color: isSelected ? Colors.white : Colors.white70),
        title: Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        onTap: () {
          Navigator.of(context).pop(); // ferme le drawer
          if (isSelected) return;
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => destination),
          );
        },
      ),
    );
  }
}

class _DrawerHeader extends StatefulWidget {
  const _DrawerHeader();

  @override
  State<_DrawerHeader> createState() => _DrawerHeaderState();
}

class _DrawerHeaderState extends State<_DrawerHeader> {
  String _initial = '';
  String _name = 'Espace Appariteur';

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await AuthApi.getLocalUserData();
    if (!mounted) return;
    final name = (user?.name ?? '').trim();
    setState(() {
      _name = name.isNotEmpty ? name : 'Espace Appariteur';
      _initial = name.isNotEmpty ? name[0].toUpperCase() : '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.of(context).pop(); // ferme le drawer
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ProfileVue()),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
        decoration: const BoxDecoration(
          color: AppColors.primary,
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.secondary,
              child: Text(
                _initial,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Surveillant',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white54, size: 18),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white70,
          letterSpacing: 1.0,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
