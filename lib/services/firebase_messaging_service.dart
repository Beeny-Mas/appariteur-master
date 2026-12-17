import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:io' show Platform;
import '../data/apihelper.dart';
import '../util/app_log.dart';
import 'app_events.dart';
import 'notification_router.dart';

/// Les 6 derniers caracteres d'un jeton, pour le reconnaitre dans le journal
/// sans jamais l'ecrire en entier.
String _fin(String token) =>
    token.length <= 6 ? '******' : token.substring(token.length - 6);

/// Handler pour les messages en arrière-plan (top-level function requise)
/// 
/// Quand l'app est en ARRIÈRE-PLAN ou DÉTRUITE:
/// - FCM affiche automatiquement la notification via le canal 'appariteur_notifications'
/// - L'icône utilisée est celle définie dans AndroidManifest: @drawable/ic_notification (logo.png)
/// - Ce handler est appelé pour traiter les données, mais pas pour afficher la notification
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print('📱 Message reçu en ARRIÈRE-PLAN/DÉTRUIT: ${message.messageId}');
  print('Titre: ${message.notification?.title}');
  print('Corps: ${message.notification?.body}');
  print('Data: ${message.data}');
  print('ℹ️  FCM affichera automatiquement la notification avec l\'icône personnalisée');
  
  // Ici vous pouvez traiter les données du message si nécessaire
  // Par exemple: sauvegarder dans une base de données locale
}

class FirebaseMessagingService {
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const String _fcmTokenKey = 'fcm_token';

  /// Initialise le service Firebase Messaging
  Future<void> initialize() async {
    // Demander les permissions de notification
    await _requestPermissions();

    // Configurer les canaux de notification Android
    await _setupNotificationChannels();

    // Initialiser les notifications locales
    await _initializeLocalNotifications();

    // Configurer les handlers de messages
    _setupMessageHandlers();

    // Récupérer et sauvegarder le token FCM
    await _getAndSaveToken();

    // Badge initial de la messagerie (pas de websocket : on interroge l'API).
    await refreshChatUnreadCount();

    // Écouter les changements de token
    _firebaseMessaging.onTokenRefresh.listen(_saveToken);
  }

  /// Demande les permissions de notification
  Future<void> _requestPermissions() async {
    NotificationSettings settings = await _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    print('Permission de notification: ${settings.authorizationStatus}');

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      print('Utilisateur a accordé la permission');
    } else if (settings.authorizationStatus == AuthorizationStatus.provisional) {
      print('Utilisateur a accordé la permission provisoire');
    } else {
      print('Utilisateur a refusé ou n\'a pas accepté la permission');
    }
  }

  /// Configure les canaux de notification Android
  Future<void> _setupNotificationChannels() async {
    // Canal personnalisé pour les notifications Appariteur
    // Utilise l'icône ic_notification (générée depuis logo.png)
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'appariteur_notifications', // id - doit correspondre à celui dans AndroidManifest
      'Appariteur Notifications', // nom
      description: 'Notifications de l\'application Appariteur',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
      showBadge: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
    
    print('✓ Canal de notification personnalisé créé: ${channel.id}');
  }

  /// Initialise les notifications locales
  Future<void> _initializeLocalNotifications() async {
    // Utilise l'icône de notification personnalisée (logo.png converti)
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@drawable/ic_notification');

    const DarwinInitializationSettings initializationSettingsiOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsiOS,
    );

    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
    
    print('✓ Notifications locales initialisées avec l\'icône personnalisée');
  }

  /// Callback quand une notification est tapée
  void _onNotificationTapped(NotificationResponse response) {
    print('Notification tapée: ${response.payload}');
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        NotificationRouter.handleTap(Map<String, dynamic>.from(decoded));
      }
    } catch (e) {
      print('Payload de notification illisible: $e');
    }
  }

  /// Configure les handlers de messages Firebase
  void _setupMessageHandlers() {
    // Handler pour les messages en premier plan
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handler pour les messages quand l'app est ouverte depuis une notification
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageOpenedApp);

    // Vérifier si l'app a été ouverte depuis une notification (app terminée)
    _checkInitialMessage();
  }

  /// Gère les messages reçus en premier plan
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    print('📱 Message reçu en PREMIER PLAN: ${message.messageId}');
    print('Titre: ${message.notification?.title}');
    print('Corps: ${message.notification?.body}');
    print('Data: ${message.data}');

    // Sans websocket, c'est la notification qui indique qu'il faut recharger :
    // on previent les ecrans ouverts (chat, missions confiees).
    NotificationRouter.notifyDataArrived(message.data);

    // Afficher une notification locale quand l'app est au premier plan
    // Cela permet de contrôler l'apparence de la notification avec notre icône personnalisée
    if (message.notification != null) {
      await _showLocalNotification(message);
    }
  }

  /// Affiche une notification locale avec l'icône personnalisée
  /// Utilisé quand l'app est en PREMIER PLAN
  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;

    if (notification != null) {
      await _localNotifications.show(
        notification.hashCode,
        notification.title,
        notification.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            'appariteur_notifications', // Utilise le canal personnalisé
            'Appariteur Notifications',
            channelDescription:
                'Notifications de l\'application Appariteur',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@drawable/ic_notification', // Icône personnalisée (logo.png)
            playSound: true,
            enableVibration: true,
            channelShowBadge: true,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: message.data.isNotEmpty ? jsonEncode(message.data) : null,
      );
      
      print('✓ Notification locale affichée avec l\'icône personnalisée');
    }
  }

  /// Gère les messages quand l'app est ouverte depuis une notification
  void _handleMessageOpenedApp(RemoteMessage message) {
    print('App ouverte depuis une notification: ${message.messageId}');
    print('Data: ${message.data}');
    NotificationRouter.handleTap(message.data);
  }

  /// Vérifie si l'app a été ouverte depuis une notification (app terminée)
  Future<void> _checkInitialMessage() async {
    RemoteMessage? initialMessage =
        await _firebaseMessaging.getInitialMessage();

    if (initialMessage != null) {
      print('App lancée depuis une notification: ${initialMessage.messageId}');
      print('Data: ${initialMessage.data}');
      // Le Navigator n'existe pas encore : la cible est memorisee puis
      // rejouee par NotificationRouter.flushPending() apres la 1re frame.
      NotificationRouter.handleTap(initialMessage.data);
    }
  }

  /// Met a jour le compteur de messages non lus (badge de la messagerie).
  Future<void> refreshChatUnreadCount() async {
    try {
      AppEvents.chatUnread.value = await AuthApi.getChatUnreadCount();
    } catch (e) {
      print('Impossible de recuperer le nombre de messages non lus: $e');
    }
  }

  /// Récupère et sauvegarde le token FCM
  Future<void> _getAndSaveToken() async {
    await syncFcmToken();
  }

  /// Synchronise le token FCM avec l'API backend
  Future<void> syncFcmToken() async {
    try {
      String? token = await _firebaseMessaging.getToken();
      token ??= await getSavedToken();
      if (token != null) {
        // Le jeton FCM permet d'envoyer des notifications a l'appareil : on
        // n'en journalise que la fin, jamais la valeur complete.
        AppLog.info('FCM', 'Jeton a synchroniser : …${_fin(token)}');
        await _saveToken(token);
      }
    } catch (e) {
      AppLog.error('FCM', 'Erreur lors de la synchronisation du jeton : $e');
    }
  }


  /// Sauvegarde le token FCM dans SharedPreferences
  Future<void> _saveToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_fcmTokenKey, token);
      AppLog.success('FCM', 'Jeton enregistre localement : …${_fin(token)}');

      // Envoyer le token au serveur backend
      String platform = Platform.isIOS ? 'ios' : 'android';
      await AuthApi.sendFcmToken(token, platform);
    } catch (e) {
      AppLog.error('FCM', 'Erreur lors de la sauvegarde du jeton : $e');
    }
  }


  /// Récupère le token FCM sauvegardé
  Future<String?> getSavedToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_fcmTokenKey);
    } catch (e) {
      print('Erreur lors de la récupération du token sauvegardé: $e');
      return null;
    }
  }

  /// Supprime le token FCM
  Future<void> deleteToken() async {
    try {
      await _firebaseMessaging.deleteToken();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_fcmTokenKey);
      print('Token FCM supprimé');
    } catch (e) {
      print('Erreur lors de la suppression du token: $e');
    }
  }

  /// S'abonner à un topic
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _firebaseMessaging.subscribeToTopic(topic);
      print('Abonné au topic: $topic');
    } catch (e) {
      print('Erreur lors de l\'abonnement au topic: $e');
    }
  }

  /// Se désabonner d'un topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _firebaseMessaging.unsubscribeFromTopic(topic);
      print('Désabonné du topic: $topic');
    } catch (e) {
      print('Erreur lors du désabonnement du topic: $e');
    }
  }
}
