import 'package:appariteur/controllers/loginController/childlogin.dart';
import 'package:appariteur/controllers/profile/profile_photo_avatar.dart';
import 'package:appariteur/controllers/profile/profilpage.dart';
import 'package:flutter/material.dart';
import '../../data/apihelper.dart';
import '../../views/carte/cartevue.dart';
import '../../views/contrat/contrabody.dart';
import '../../views/dashboard/dashboard_view.dart';
import '../../views/disponibilite/dispovue.dart';
import '../../views/document/documentbody.dart';
import '../../views/fiche paie/fichevue.dart';
import '../../views/mission/missionvue.dart';
import '../../views/planning/planingvue.dart';
import '../../views/profil/profile_menu_placeholder.dart';
import '../../views/pv/pv_page.dart';
import 'firscontaint.dart';
import '../../util/responsive.dart';

class ProfileChild extends StatelessWidget {
  const ProfileChild({Key? key});

  @override
  Widget build(BuildContext context) {
    double _w = refWidth(context);
    return SingleChildScrollView(
      padding:  EdgeInsets.symmetric(vertical: _w / 40),
      child: Column(
        children: [
          Align(
            alignment: Alignment.center,
            child: const ProfilePhotoAvatar(),
          ),
           SizedBox(height: _w /20),
          FirsContentPro(
            text: "Mon Compte",
            icon: "assets/icons/User Icon.svg",
            press: () => {
              Navigator.push(context, SlideTransition1(const ProfilePage())),
            },
          ),



          FirsContentPro(
            text: "Nous contacter",
            iconData: Icons.support_agent_outlined,
            press: () => {
              Navigator.push(
                context,
                SlideTransition1(
                  const ProfileMenuPlaceholder(
                    title: "Nous contacter",
                    description: "A venir.",
                    icon: Icons.support_agent_outlined,
                  ),
                ),
              ),
            },
          ),
          FirsContentPro(
            text: "Déconnexion",
            iconData: Icons.logout,
            press: () async {
              await AuthApi.logout();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) =>  SignInScreen()),
              );
            },
          ),

        ],
      ),
    );
  }
}

class SlideTransition1 extends PageRouteBuilder {
  final Widget page;
  SlideTransition1(this.page)
      : super(
    pageBuilder: (context, animation, anotherAnimation) => page,
    transitionDuration: const Duration(milliseconds: 1000),
    reverseTransitionDuration: const Duration(milliseconds: 500),
    transitionsBuilder: (context, animation, anotherAnimation, child) {
      animation = CurvedAnimation(
        curve: Curves.fastLinearToSlowEaseIn,
        parent: animation,
        reverseCurve: Curves.fastOutSlowIn,
      );
      return SlideTransition(
        position: Tween(
          begin: const Offset(1.0, 0.0),
          end: const Offset(0.0, 0.0),
        ).animate(animation),
        child: page,
      );
    },
  );
}
