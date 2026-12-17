import 'package:flutter/material.dart';

import '../../dashboard/dashboard_view.dart';
import '../../planning/planingvue.dart';
import '../../planning/missions_confiees.dart';
import '../../chat/chat_view.dart';
import '../../../services/app_events.dart';
import '../../carte/cartevue.dart';
import '../../disponibilite/dispovue.dart';
class MyBottomNav extends StatefulWidget {
  const MyBottomNav({super.key});

  @override
  State<MyBottomNav> createState() => MyBottomNavState();
}

class MyBottomNavState extends State<MyBottomNav> {
  int _currentIndex = 0;
  static const Color _selectedColor = Color(0xFFD42F27);
  static const Color _indicatorColor = Color(0xFFE6E8EE);

  @override
  Widget build(BuildContext context) {
    final items = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(
        icon: Icon(Icons.dashboard_outlined),
        activeIcon: Icon(Icons.dashboard_rounded),
        label: 'Dashboard',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.calendar_month_outlined),
        activeIcon: Icon(Icons.calendar_month),
        label: 'Planning',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.assignment_turned_in_outlined),
        activeIcon: Icon(Icons.assignment_turned_in),
        label: 'Missions',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.event_available_outlined),
        activeIcon: Icon(Icons.event_available),
        label: 'Dispo',
      ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.credit_card_outlined),
        activeIcon: Icon(Icons.credit_card),
        label: 'Carte',
      ),
      BottomNavigationBarItem(
        icon: _ChatIcon(icon: Icons.chat_bubble_outline),
        activeIcon: _ChatIcon(icon: Icons.chat_bubble),
        label: 'Chat',
      ),
    ];
    return Scaffold(
      body: getSelectedWidget(index: _currentIndex),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: _selectedColor,
        unselectedItemColor: Colors.black87,
        selectedFontSize: 13,
        unselectedFontSize: 13,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
        showUnselectedLabels: true,
        backgroundColor: Colors.white,
        onTap: (selected) {
          setState(() {
            _currentIndex = selected;
          });
        },
        items: items,
      ),
    );
  }

  Widget getSelectedWidget({required int index}) {
    switch (index) {
      case 1:
        return PlanningScreen();
      case 2:
        return const MissionsConfieesScreen(showBackButton: false);
      case 3:
        return DispoScreen();
      case 4:
        return const CarteVue();
      case 5:
        return const ChatView();
      default:
        return const DashboardView();
    }
  }
}

/// Icone de l'onglet Chat avec la pastille des messages non lus.
///
/// L'API n'a pas de websocket : le compteur est alimente au demarrage puis
/// par les notifications Firebase (voir [AppEvents.chatUnread]).
class _ChatIcon extends StatelessWidget {
  final IconData icon;

  const _ChatIcon({required this.icon});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppEvents.chatUnread,
      builder: (context, unread, _) {
        if (unread <= 0) return Icon(icon);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(icon),
            Positioned(
              right: -6,
              top: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                constraints: const BoxConstraints(minWidth: 16),
                decoration: BoxDecoration(
                  color: MyBottomNavState._selectedColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  unread > 99 ? '99+' : unread.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
