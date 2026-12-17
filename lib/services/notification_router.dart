import 'package:flutter/material.dart';

import '../data/apihelper.dart';
import '../views/chat/chat_thread_view.dart';
import '../views/planning/missions_confiees.dart';
import 'app_events.dart';

/// Destination ouverte lorsqu'on tape une notification Firebase.
enum NotificationTarget { missionsConfiees, chat, none }

/// Aiguillage des notifications Firebase vers le bon ecran.
///
/// Le payload `data` attendu (fourni par le backend) :
///   user_id, name, appariteur_id, mission_id   -> assignation de mission
/// Pour le chat, on se base sur `type` / `conv_id` / `message_id`.
///
/// Ajouter un champ `type` ("mission" | "chat") cote backend rendrait
/// l'aiguillage explicite ; a defaut on l'infere (voir [targetFor]).
class NotificationRouter {
  NotificationRouter._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// Cible memorisee quand l'app est lancee depuis une notification : le
  /// Navigator n'existe pas encore au moment ou le message est lu.
  static NotificationTarget? _pending;

  static const missionsRouteName = '/missions-confiees';
  // Une notification "chat" concerne un message : on ouvre le fil
  // directement, pas la liste des discussions.
  static const chatRouteName = '/chat/thread';

  /// Determine l'ecran a ouvrir a partir du payload `data`.
  static NotificationTarget targetFor(Map<String, dynamic> data) {
    final type = (data['type'] ?? data['kind'] ?? data['category'] ?? '')
        .toString()
        .toLowerCase()
        .trim();

    if (type.isNotEmpty) {
      if (type.contains('mission') ||
          type.contains('planning') ||
          type.contains('assign')) {
        return NotificationTarget.missionsConfiees;
      }
      if (type.contains('chat') ||
          type.contains('message') ||
          type.contains('tchat')) {
        return NotificationTarget.chat;
      }
    }

    // Pas de `type` : on infere a partir des identifiants presents.
    if (_has(data, 'mission_id')) return NotificationTarget.missionsConfiees;
    if (_has(data, 'conv_id') ||
        _has(data, 'conversation_id') ||
        _has(data, 'message_id')) {
      return NotificationTarget.chat;
    }
    return NotificationTarget.none;
  }

  static bool _has(Map<String, dynamic> data, String key) {
    final v = data[key];
    return v != null && v.toString().trim().isNotEmpty;
  }

  /// Signale aux ecrans ouverts qu'il faut recharger, sans naviguer.
  /// Appele a la reception d'un message au premier plan.
  static void notifyDataArrived(Map<String, dynamic> data) {
    switch (targetFor(data)) {
      case NotificationTarget.chat:
        AppEvents.bumpChat();
        AppEvents.chatUnread.value = AppEvents.chatUnread.value + 1;
        break;
      case NotificationTarget.missionsConfiees:
        AppEvents.bumpMissions();
        break;
      case NotificationTarget.none:
        break;
    }
  }

  /// Ouvre l'ecran correspondant au payload. Si le Navigator n'est pas encore
  /// pret (app lancee depuis la notification), la cible est memorisee et
  /// rejouee par [flushPending].
  static Future<void> handleTap(Map<String, dynamic> data) async {
    final target = targetFor(data);
    if (target == NotificationTarget.none) return;
    if (!await isForCurrentUser(data)) {
      debugPrint('Notification ignoree : elle ne concerne pas le compte connecte.');
      return;
    }

    final navigator = navigatorKey.currentState;
    if (navigator == null) {
      _pending = target;
      return;
    }
    await _navigate(navigator, target);
  }

  /// A appeler apres la premiere frame : rejoue la cible memorisee.
  static Future<void> flushPending() async {
    final target = _pending;
    if (target == null) return;
    _pending = null;

    final navigator = navigatorKey.currentState;
    if (navigator == null) {
      _pending = target; // toujours pas pret, on retentera
      return;
    }
    await _navigate(navigator, target);
  }

  /// Verifie que la notification concerne bien le compte connecte.
  ///
  /// Le backend fournit `user_id` et `appariteur_id` : si l'appareil a change
  /// de main (ou si le token FCM n'a pas encore ete revoque), une notification
  /// destinee a quelqu'un d'autre ne doit pas ouvrir les donnees du compte
  /// courant. Sans ces champs, on laisse passer.
  static Future<bool> isForCurrentUser(Map<String, dynamic> data) async {
    final payloadAppariteur = _intOf(data['appariteur_id']);
    final payloadUser = _intOf(data['user_id']);
    if (payloadAppariteur == null && payloadUser == null) return true;

    final user = await AuthApi.getLocalUserData();
    if (user == null) return false;

    if (payloadAppariteur != null && user.appariteurId != null) {
      return payloadAppariteur == user.appariteurId;
    }
    if (payloadUser != null && user.userId != null) {
      return payloadUser == user.userId;
    }
    return true;
  }

  static int? _intOf(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    // FCM transporte toujours les valeurs `data` sous forme de chaines.
    return int.tryParse(v.toString().trim());
  }

  static Future<void> _navigate(
      NavigatorState navigator, NotificationTarget target) async {
    // On ne navigue pas si la session est fermee : l'utilisateur doit d'abord
    // se reconnecter, l'ecran serait vide.
    final token = await AuthApi.getToken();
    if (token == null || token.isEmpty) return;

    final routeName =
        target == NotificationTarget.chat ? chatRouteName : missionsRouteName;

    // Evite d'empiler deux fois le meme ecran.
    if (_isCurrentRoute(navigator, routeName)) {
      target == NotificationTarget.chat
          ? AppEvents.bumpChat()
          : AppEvents.bumpMissions();
      return;
    }

    navigator.push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: routeName),
        builder: (_) => target == NotificationTarget.chat
            ? const ChatThreadView(showBackButton: true)
            : const MissionsConfieesScreen(),
      ),
    );
  }

  static bool _isCurrentRoute(NavigatorState navigator, String routeName) {
    String? current;
    // popUntil sert ici uniquement a lire la route du sommet : le predicat
    // renvoie toujours true, donc rien n'est depile.
    navigator.popUntil((route) {
      current ??= route.settings.name;
      return true;
    });
    return current == routeName;
  }
}
