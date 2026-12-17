import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/apihelper.dart';
import '../../services/app_events.dart';
import '../../util/app_theme.dart';
import '../notif/notifScreen.dart';
import '../widgets/addonglobal/app_drawer.dart';
import '../widgets/addonglobal/topbar.dart';
import 'chat_thread_view.dart';

/// Liste des discussions.
///
/// L'API (api/users/tchat.php) n'expose qu'un seul fil par appariteur, celui
/// avec l'administration : la liste contient donc aujourd'hui une entree. Elle
/// existe quand meme pour retrouver le fil, sa date et sa pastille de non-lus
/// sans entrer dedans, et pour accueillir d'autres fils si l'API en ajoute.
///
/// L'apercu du dernier message vient du cache local ([AuthApi.getCachedChatPreview]) :
/// le GET du fil marque les messages comme lus cote serveur, l'appeler ici
/// effacerait la pastille avant meme d'ouvrir la discussion.
class ChatView extends StatefulWidget {
  static String routeName = '/chat';

  /// false quand l'ecran est un onglet de la bottom bar (pas de pile a depiler)
  final bool showBackButton;

  const ChatView({super.key, this.showBackButton = false});

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  String _preview = '';
  DateTime? _previewAt;
  int _unread = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    AppEvents.chatRefresh.addListener(_load);
  }

  @override
  void dispose() {
    AppEvents.chatRefresh.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final preview = await AuthApi.getCachedChatPreview();
    final unread = await AuthApi.getChatUnreadCount();
    if (!mounted) return;
    AppEvents.chatUnread.value = unread;
    setState(() {
      _loading = false;
      _preview = preview.message;
      _previewAt = preview.sentAt;
      _unread = unread;
    });
  }

  Future<void> _openThread() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ChatThreadView()),
    );
    // Au retour : le fil vient d'etre lu, l'apercu et la pastille changent.
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(selectedRoute: 'chat'),
      backgroundColor: AppColors.background,
      appBar: TopBarS(
        showBackButton: widget.showBackButton,
        onNotificationPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => NotifScreen()),
          );
        },
        PageName: 'Messagerie',
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(6, 0, 6, 10),
              child: Text(
                'Discussions',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            _conversationTile(),
            const SizedBox(height: 14),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                'Vos échanges passent par ce fil unique avec l\'administration.',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _conversationTile() {
    final subtitle = _loading
        ? 'Chargement…'
        : _preview.trim().isEmpty
            ? 'Aucun message — appuyez pour écrire à l\'administration'
            : _preview.replaceAll('\n', ' ').trim();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _openThread,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(Icons.support_agent,
                    color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Administration',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: _unread > 0
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                        fontWeight:
                            _unread > 0 ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _previewAt == null ? '' : _formatDate(_previewAt!),
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 6),
                  if (_unread > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _unread > 99 ? '99+' : '$_unread',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  else
                    const Icon(Icons.chevron_right,
                        size: 18, color: AppColors.textMuted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// "14:32" aujourd'hui, "hier", sinon "12/03".
  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final jour = DateTime(d.year, d.month, d.day);
    final aujourdhui = DateTime(now.year, now.month, now.day);
    final diff = aujourdhui.difference(jour).inDays;
    if (diff == 0) return DateFormat('HH:mm', 'fr_FR').format(d);
    if (diff == 1) return 'hier';
    return DateFormat('dd/MM', 'fr_FR').format(d);
  }
}
