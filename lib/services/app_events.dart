import 'package:flutter/foundation.dart';

/// Signaux applicatifs declenches par les notifications Firebase.
///
/// L'API n'expose pas de websocket : c'est l'arrivee d'une notification qui
/// indique qu'il faut recharger les donnees concernees.
class AppEvents {
  AppEvents._();

  /// Incremente a chaque notification de type "chat" : les ecrans abonnes
  /// rechargent le fil de discussion.
  static final ValueNotifier<int> chatRefresh = ValueNotifier<int>(0);

  /// Nombre de messages non lus, pour le badge de la barre de navigation.
  static final ValueNotifier<int> chatUnread = ValueNotifier<int>(0);

  /// Incremente a chaque notification d'assignation de mission.
  static final ValueNotifier<int> missionsRefresh = ValueNotifier<int>(0);

  static void bumpChat() => chatRefresh.value++;

  static void bumpMissions() => missionsRefresh.value++;
}
