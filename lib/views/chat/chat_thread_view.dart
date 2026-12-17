import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/apihelper.dart';
import '../../models/chat.dart';
import '../../services/app_events.dart';
import '../../util/app_theme.dart';
import '../notif/notifScreen.dart';
import '../widgets/addonglobal/app_drawer.dart';
import '../widgets/addonglobal/topbar.dart';

/// Fil de discussion avec l'administration (api/users/tchat.php).
///
/// Sans websocket, le fil est recharge : au montage, au pull-to-refresh,
/// apres chaque envoi, et quand une notification Firebase de type "chat"
/// incremente [AppEvents.chatRefresh].
///
/// Cet ecran s'ouvre depuis la liste des discussions ([ChatView]).
class ChatThreadView extends StatefulWidget {
  static String routeName = '/chat/thread';

  /// Titre affiche dans la barre : le nom de l'interlocuteur.
  final String title;

  /// false quand l'ecran est un onglet de la bottom bar (pas de pile a depiler)
  final bool showBackButton;

  const ChatThreadView({
    super.key,
    this.title = 'Administration',
    this.showBackButton = true,
  });

  @override
  State<ChatThreadView> createState() => _ChatThreadViewState();
}

class _ChatThreadViewState extends State<ChatThreadView> {
  final TextEditingController _composer = TextEditingController();
  final ScrollController _scroll = ScrollController();

  List<ChatMessage>? _messages;
  bool _loadFailed = false;
  bool _sending = false;
  int? _userId;
  int? _appariteurId;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _load();
    AppEvents.chatRefresh.addListener(_onExternalRefresh);
  }

  @override
  void dispose() {
    AppEvents.chatRefresh.removeListener(_onExternalRefresh);
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Une notification "chat" est arrivee : on recharge le fil.
  void _onExternalRefresh() {
    if (mounted) _load();
  }

  Future<void> _loadUser() async {
    final user = await AuthApi.getLocalUserData();
    if (!mounted || user == null) return;
    setState(() {
      _userId = user.userId;
      _appariteurId = user.appariteurId;
    });
  }

  Future<void> _load() async {
    final thread = await AuthApi.getChatMessages();
    if (!mounted) return;
    setState(() {
      _loadFailed = thread == null;
      _messages = thread?.messages ?? _messages ?? const <ChatMessage>[];
    });
    // Le GET marque le fil comme lu cote serveur : le badge repart a zero.
    if (thread != null) AppEvents.chatUnread.value = 0;
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    final ok = await AuthApi.sendChatMessage(text);
    if (!mounted) return;

    if (ok) {
      _composer.clear();
      await _load();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Message non envoyé. Vérifiez votre connexion.'),
        ),
      );
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: widget.showBackButton
          ? null
          : const AppDrawer(selectedRoute: 'chat'),
      backgroundColor: AppColors.background,
      appBar: TopBarS(
        showBackButton: widget.showBackButton,
        onNotificationPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => NotifScreen()),
          );
        },
        PageName: widget.title,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(child: _buildThread()),
            _buildComposer(),
          ],
        ),
      ),
    );
  }

  Widget _buildThread() {
    final messages = _messages;
    if (messages == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (messages.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
          children: [
            Icon(
              _loadFailed ? Icons.wifi_off_outlined : Icons.forum_outlined,
              size: 56,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 14),
            Text(
              _loadFailed
                  ? 'Discussion indisponible'
                  : 'Aucun message pour le moment',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _loadFailed
                  ? 'Tirez vers le bas pour réessayer.'
                  : 'Écrivez à l\'administration : votre message ouvrira la discussion.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        itemCount: messages.length,
        itemBuilder: (context, index) => _bubble(messages[index]),
      ),
    );
  }

  Widget _bubble(ChatMessage m) {
    final mine = m.isMine(userId: _userId, appariteurId: _appariteurId);
    final time = m.sentAt == null
        ? null
        : DateFormat('dd/MM HH:mm', 'fr_FR').format(m.sentAt!);

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
          border: mine ? null : Border.all(color: const Color(0xFFE6E8EE)),
        ),
        child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!mine && (m.senderName ?? '').trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  m.senderName!.trim(),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            Text(
              m.message,
              style: TextStyle(
                color: mine ? Colors.white : AppColors.textPrimary,
                fontSize: 14.5,
                height: 1.3,
              ),
            ),
            if (time != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  time,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: mine ? Colors.white70 : AppColors.textMuted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildComposer() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE6E8EE))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: _composer,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.newline,
              keyboardType: TextInputType.multiline,
              decoration: InputDecoration(
                hintText: 'Votre message…',
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 44,
            width: 44,
            child: ElevatedButton(
              onPressed: _sending ? null : _send,
              style: ElevatedButton.styleFrom(
                shape: const CircleBorder(),
                padding: EdgeInsets.zero,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: _sending
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.send, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
