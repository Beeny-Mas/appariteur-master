import 'package:flutter/material.dart';
import '../../controllers/disponibilite/child.dart';
import '../../util/app_theme.dart';
import '../notif/notifScreen.dart';
import '../widgets/addonglobal/app_drawer.dart';
import '../widgets/addonglobal/topbar.dart';

class DispoScreen extends StatelessWidget {
  static String routeName = "/dispo";

  DispoScreen({Key? key}) : super(key: key);
  // Replace with your actual notification count

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(selectedRoute: 'dispo'),
      appBar: TopBarS(
        showBackButton: false,
        onNotificationPressed: () {
          Navigator.push(
              context, MaterialPageRoute(builder: (context) => NotifScreen()));
        },
        PageName: "Mes Disponibilités",
      ),
      backgroundColor: AppColors.background,
      body: const DisponibiliteScreen(),
    );
  }
}
