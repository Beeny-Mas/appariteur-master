import 'package:appariteur/controllers/missioncontroller/childmission.dart';
import 'package:flutter/material.dart';
import '../notif/notifScreen.dart';
import '../widgets/addonglobal/app_drawer.dart';
import '../../util/app_theme.dart';
import '../widgets/addonglobal/topbar.dart';

class MissionScreen extends StatelessWidget {
  static String routeName = "/mission";

  /// false quand l'ecran est un onglet de la bottom bar (pas de pile a depiler)
  final bool showBackButton;

  const MissionScreen({super.key, this.showBackButton = true});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(selectedRoute: 'reporting'),
      appBar: TopBarS(
        showBackButton: showBackButton,
        onNotificationPressed: () {
          Navigator.push(
              context, MaterialPageRoute(builder: (context) => NotifScreen()));
        },
        PageName: "Reporting",
      ),
      backgroundColor: AppColors.background,
      body: BodyM(),
      //bottomNavigationBar: MyBottomBar(),
    );
  }
}
