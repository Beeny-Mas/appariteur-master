import 'package:flutter/material.dart';
import '../../controllers/planingcontroler/child.dart';
import '../notif/notifScreen.dart';
import '../widgets/addonglobal/app_drawer.dart';
import '../widgets/addonglobal/topbar.dart';
import '../../util/app_theme.dart';

class PlanningScreen extends StatefulWidget {
  static String routeName = "/planning";

  PlanningScreen({Key? key}) : super(key: key);

  @override
  State<PlanningScreen> createState() => _PlanningScreenState();
}

class _PlanningScreenState extends State<PlanningScreen> {
  // Par défaut: vue liste (capture: "vue liste planning")
  bool isCalendarView = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(selectedRoute: 'planning'),
      appBar: TopBarS(
        showBackButton: false,
        onNotificationPressed: () {
          Navigator.push(
              context, MaterialPageRoute(builder: (context) => NotifScreen()));
        },
        PageName: "Mon planning",
      ),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Calendrier',
                  onPressed: () => setState(() => isCalendarView = true),
                  icon: Icon(
                    Icons.calendar_month_outlined,
                    color: isCalendarView ? AppColors.primary : Colors.grey,
                  ),
                ),
                IconButton(
                  tooltip: 'Liste',
                  onPressed: () => setState(() => isCalendarView = false),
                  icon: Icon(
                    Icons.list_alt_outlined,
                    color: !isCalendarView ? AppColors.primary : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: CalendarPage(isListView: !isCalendarView),
          ),
        ],
      ),
    );
  }
}
