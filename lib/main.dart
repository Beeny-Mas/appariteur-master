import 'package:appariteur/views/splash/spash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'controllers/loginController/childlogin.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'services/firebase_messaging_service.dart';
import 'services/notification_router.dart';
import 'util/app_log.dart';
import 'util/app_theme.dart';
import 'views/widgets/addonglobal/bottombar.dart';


final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Le journal doit aussi voir les plantages, pas seulement les appels API :
  // sans ce branchement, une erreur silencieuse n'apparait nulle part.
  final erreurFlutterPrecedente = FlutterError.onError;
  FlutterError.onError = (details) {
    AppLog.error('APP', 'Erreur Flutter : ${details.exceptionAsString()}');
    erreurFlutterPrecedente?.call(details);
  };
  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    AppLog.error('APP', 'Erreur non capturee : $error');
    return false;
  };
  AppLog.info('APP', 'Demarrage de l\'application');
  
  // Initialiser Firebase
  await Firebase.initializeApp();
  
  // Configurer le handler pour les messages en arrière-plan
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  
  // Initialiser Flutter Downloader
  await FlutterDownloader.initialize();
  
  // Initialiser les notifications locales avec l'icône personnalisée (logo.png)
  const AndroidInitializationSettings initializationSettingsAndroid=AndroidInitializationSettings('@drawable/ic_notification');
  const DarwinInitializationSettings initializationSettingsiOs = DarwinInitializationSettings();
  final InitializationSettings initializationSettings = InitializationSettings(android:initializationSettingsAndroid, iOS:initializationSettingsiOs);
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);
  
  // Initialiser le service Firebase Messaging
  final fcmService = FirebaseMessagingService();
  await fcmService.initialize();
  
  SharedPreferences prefs = await SharedPreferences.getInstance();

  bool seenOnboarding = prefs.getBool('seenOnboarding') ?? false;
  String? token = prefs.getString('token');

  Widget initialScreen;
  if (!seenOnboarding) {
    initialScreen = OnboardingScreen();
  } else if (token != null && token.isNotEmpty) {
    initialScreen = const MyBottomNav();
  } else {
    initialScreen = SignInScreen();
  }

  runApp(MyApp(initialScreen: initialScreen));
}

class MyApp extends StatefulWidget {
  final Widget initialScreen;

  const MyApp({Key? key, required this.initialScreen}) : super(key: key);

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Si l'app a ete lancee en tapant une notification, la cible a ete
    // memorisee avant l'existence du Navigator : on la rejoue ici.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationRouter.flushPending();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pas de websocket : au retour au premier plan on resynchronise le badge
    // de la messagerie, au cas ou des messages soient arrives entre-temps.
    if (state == AppLifecycleState.resumed) {
      FirebaseMessagingService().refreshChatUnreadCount();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: NotificationRouter.navigatorKey,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('fr', '')],
      debugShowCheckedModeBanner: false,
      title: 'Appariteur',
      theme: buildAppTheme(),
      // Borne l'echelle de texte systeme : au-dela, les cartes / tableaux
      // compacts de l'app debordent sur les petits ecrans.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.30,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: widget.initialScreen,
    );
  }
}
