/// Fil de discussion avec l'administration (api/users/tchat.php).
///
/// L'API ne pousse rien : on recharge le fil au montage, au pull-to-refresh,
/// apres un envoi, et quand une notification Firebase de type "chat" arrive.
class ChatThread {
  final bool success;
  final int? convId;
  final List<ChatMessage> messages;

  ChatThread({
    required this.success,
    this.convId,
    required this.messages,
  });

  factory ChatThread.fromJson(Map<String, dynamic> json) {
    final raw = json['messages'] ?? json['data'];
    return ChatThread(
      success: json['success'] == true,
      convId: _toInt(json['conv_id'] ?? json['conversation_id']),
      messages: raw is List
          ? raw
              .whereType<Map>()
              .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const <ChatMessage>[],
    );
  }

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }
}

class ChatMessage {
  final int? id;
  final String message;

  /// Role brut renvoye par l'API ("admin", "appariteur", ...) quand il existe.
  final String? senderRole;
  final int? senderId;
  final String? senderName;
  final DateTime? sentAt;

  /// Drapeau explicite quand l'API le fournit (is_me / is_mine / from_me).
  final bool? explicitlyMine;

  ChatMessage({
    this.id,
    required this.message,
    this.senderRole,
    this.senderId,
    this.senderName,
    this.sentAt,
    this.explicitlyMine,
  });

  /// Roles qui designent l'appariteur connecte / l'administration.
  static const _mineRoles = {'appariteur', 'user', 'me', 'moi', 'client'};
  static const _adminRoles = {'admin', 'administrateur', 'support', 'gestionnaire', 'appariteur_admin'};

  /// Le message vient-il de l'utilisateur courant ?
  ///
  /// On privilegie le drapeau explicite, puis le role, puis la comparaison
  /// d'identifiants ; par defaut on considere le message comme recu.
  bool isMine({int? userId, int? appariteurId}) {
    if (explicitlyMine != null) return explicitlyMine!;

    final role = senderRole?.toLowerCase().trim();
    if (role != null && role.isNotEmpty) {
      if (_mineRoles.contains(role)) return true;
      if (_adminRoles.contains(role)) return false;
    }

    if (senderId != null) {
      if (userId != null && senderId == userId) return true;
      if (appariteurId != null && senderId == appariteurId) return true;
      return false;
    }

    return false;
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: _toInt(_pick(json, ['id', 'msg_id', 'message_id'])),
      message: _pick(json, ['message', 'content', 'texte', 'text', 'msg', 'body'])
              ?.toString() ??
          '',
      senderRole:
          _pick(json, ['sender', 'sender_type', 'expediteur', 'from', 'role', 'auteur_type'])
              ?.toString(),
      senderId: _toInt(_pick(
          json, ['sender_id', 'expediteur_id', 'from_id', 'user_id', 'auteur_id'])),
      senderName:
          _pick(json, ['sender_name', 'nom', 'name', 'auteur', 'auteur_nom'])?.toString(),
      sentAt: _toDate(_pick(
          json, ['created_at', 'date_envoi', 'sent_at', 'date', 'timestamp'])),
      explicitlyMine: _toBool(_pick(json, ['is_me', 'is_mine', 'mine', 'from_me'])),
    );
  }

  static dynamic _pick(Map<String, dynamic> json, List<String> keys) {
    for (final k in keys) {
      if (json.containsKey(k) && json[k] != null) return json[k];
    }
    return null;
  }

  static int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }

  static bool? _toBool(dynamic v) {
    if (v == null) return null;
    if (v is bool) return v;
    if (v is num) return v != 0;
    final s = v.toString().toLowerCase();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
    return null;
  }

  static DateTime? _toDate(dynamic v) {
    if (v == null) return null;
    if (v is int) {
      // timestamp unix (secondes ou millisecondes)
      return DateTime.fromMillisecondsSinceEpoch(v < 100000000000 ? v * 1000 : v);
    }
    final s = v.toString();
    return DateTime.tryParse(s) ?? DateTime.tryParse(s.replaceFirst(' ', 'T'));
  }
}
