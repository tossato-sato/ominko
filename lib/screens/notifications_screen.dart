import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/activity.dart';
import '../state/notifications_store.dart';
import '../theme/app_theme.dart';
import '../utils/time_ago.dart';
import '../widgets/profile_avatar.dart';
import 'activity_detail_screen.dart';
import 'friend_profile_screen.dart';
import 'friends_screen.dart';

/// Notificações: pedidos de amizade, amizades aceitas, reações e comentários.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationsStore _store = context.read<NotificationsStore>();

  @override
  void initState() {
    super.initState();
    _store.refresh();
  }

  @override
  void dispose() {
    // Ao sair da tela, o que foi visto deixa de contar como novo.
    _store.markAllRead();
    super.dispose();
  }

  void _open(AppNotification n) {
    final Widget screen = switch (n.kind) {
      'friend_request' => const FriendsScreen(),
      'friend_accepted' => FriendProfileScreen(person: n.actor),
      _ when n.activityId != null => ActivityDetailScreen(
        activityId: n.activityId!,
      ),
      _ => FriendProfileScreen(person: n.actor),
    };
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  IconData _icon(String kind) => switch (kind) {
    'friend_request' => Icons.person_add_alt_1,
    'friend_accepted' => Icons.people_alt,
    'reaction' => Icons.favorite,
    'comment' => Icons.chat_bubble,
    'comment_reaction' => Icons.favorite,
    _ => Icons.notifications,
  };

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final store = context.watch<NotificationsStore>();
    final items = store.items;

    return Scaffold(
      appBar: AppBar(title: const Text('Notificações')),
      body: RefreshIndicator(
        onRefresh: store.refresh,
        child: items.isEmpty
            ? LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: c.maxHeight,
                    child: Center(
                      child: store.loading
                          ? const CircularProgressIndicator()
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.notifications_none,
                                  size: 48,
                                  color: p.textMuted,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Nenhuma notificação por enquanto.',
                                  style: TextStyle(color: p.textMuted),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              )
            : ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final n = items[i];
                  final actor = n.actor.profile;
                  return Material(
                    color: n.read
                        ? p.surface
                        : p.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                      onTap: () => _open(n),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                ProfileAvatar(
                                  initials: actor.initials,
                                  photoPath: actor.photoPath,
                                  borderColor: actor.borderColor == null
                                      ? null
                                      : Color(actor.borderColor!),
                                  borderItem: actor.borderItem,
                                  size: 44,
                                ),
                                Positioned(
                                  right: -4,
                                  bottom: -4,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: p.accent,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: p.surface,
                                        width: 2,
                                      ),
                                    ),
                                    child: Icon(
                                      _icon(n.kind),
                                      size: 12,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: actor.displayName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    TextSpan(text: ' ${n.message}'),
                                  ],
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: p.text, height: 1.3),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              timeAgo(n.createdAt),
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
