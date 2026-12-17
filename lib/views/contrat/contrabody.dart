import 'package:flutter/material.dart';
import '../../controllers/contratController/contratChild.dart';
import '../notif/notifScreen.dart';
import '../widgets/addonglobal/app_drawer.dart';
import '../widgets/addonglobal/topbar.dart';

class ContratVue extends StatelessWidget {
  static String routeName = "/home";
  const ContratVue({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(selectedRoute: 'contrats'),
      appBar: TopBarS(
        showBackButton: true,
        onNotificationPressed: () {
          Navigator.push(
              context, MaterialPageRoute(builder: (context) => NotifScreen()));
        },
        PageName: "Contrats",
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: ContratChild(),
      //bottomNavigationBar: MyBottomBar(),
    );
  }
}
