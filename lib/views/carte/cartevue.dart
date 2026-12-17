import 'package:appariteur/controllers/carteController/carteController.dart';
import 'package:flutter/material.dart';
import '../notif/notifScreen.dart';
import '../widgets/addonglobal/app_drawer.dart';
import '../widgets/addonglobal/topbar.dart';

class CarteVue extends StatelessWidget {
  static String routeName = "/carte";

  const CarteVue({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(selectedRoute: 'carte'),
      appBar: TopBarS(
        showBackButton: false,
        onNotificationPressed: () {
          Navigator.push(
              context, MaterialPageRoute(builder: (context) => NotifScreen()));
        },
        PageName: "Carte Professionnelle",
      ),
      backgroundColor: Color(0xFFffffff),
      body: CarteController(),
    );
  }
}
