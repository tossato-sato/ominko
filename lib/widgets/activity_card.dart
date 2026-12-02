import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/activity.dart';
import '../screens/friend_profile_screen.dart';
import '../state/auth_store.dart';
import '../state/notifications_store.dart';
import '../theme/app_theme.dart';
import '../utils/time_ago.dart';
import 'game_card.dart' show statusColor;
import 'game_cover.dart';
import 'profile_avatar.dart';
import '../models/game.dart';

/// Uma publicação do feed: autor, o que fez, o jogo e as reações.
class ActivityCard extends StatelessWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    required this.onChanged,
    this.onOpen,
  });

  final Activity activity;

  /// Nova versão da atividade (após reagir).
  final ValueChanged<Activity> onChanged;

  /// Abre os comentários. Nulo = já estamos na tela de comentários.
  final VoidCallback? onOpen;

  GameStatus? get _status => switch (activity.kind) {
    'added' => GameStatus.backlog,
    'playing' => GameStatus.playing,
    'finished' => GameStatus.finished,
    'dropped' => GameStatus.dropped,
    _ => null,
  };

  Future<void> _toggle(BuildContext context, Reaction r) async {
    final repo = context.read<NotificationsStore>().repo;
    if (repo == null) return;
    final before = activity;
    final after = activity.toggled(r);
    onChanged(after); // muda na hora; desfaz se der erro
    try {
      await repo.setReaction(activity.id, r, after.myReactions.contains(r));
    } catch (e) {
      debugPrint('Falha ao reagir: $e');
      onChanged(before);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível reagir agora.')),
        );
      }
    }
  }

  void _openAuthor(BuildContext context) {
    final me = context.read<AuthStore>().user?.id;
    if (activity.author.id == me) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FriendProfileScreen(person: activity.author),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final author = activity.author.profile;
    final status = _status;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Autor + o que fez
              GestureDetector(
                onTap: () => _openAuthor(context),
                child: Row(
                  children: [
                    ProfileAvatar(
                      initials: author.initials,
                      photoPath: author.photoPath,
                      borderColor: author.borderColor == null
                          ? null
                          : Color(author.borderColor!),
                      borderItem: author.borderItem,
                      size: 40,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: author.displayName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            TextSpan(
                              text: ' ${activity.verb}',
                              style: TextStyle(color: p.textMuted),
                            ),
                          ],
                        ),
                        style: TextStyle(fontSize: 15, color: p.text),
                      ),
                    ),
                    Text(
                      timeAgo(activity.createdAt),
                      style: TextStyle(fontSize: 12, color: p.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Jogo
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GameCover(
                    url: activity.coverUrl,
                    width: 72,
                    height: 108,
                    radius: 10,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          activity.gameTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: p.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (status != null)
                              _Pill(
                                text: status.label,
                                color: statusColor(status),
                              ),
                            if (activity.platform.isNotEmpty)
                              _Pill(
                                text: activity.platform,
                                color: p.textMuted,
                              ),
                          ],
                        ),
                        if (activity.kind == 'finished' &&
                            (activity.rating ?? 0) > 0) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              for (var i = 1; i <= 5; i++)
                                Icon(
                                  Icons.star_rounded,
                                  size: 18,
                                  color: activity.rating! >= i
                                      ? p.accent
                                      : p.border,
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Reações + comentários (as reações quebram a linha em
              // telas estreitas).
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      runSpacing: 6,
                      children: [
                        for (final r in Reaction.values)
                          _ReactionButton(
                            reaction: r,
                            count: activity.reactions[r] ?? 0,
                            selected: activity.myReactions.contains(r),
                            onTap: () => _toggle(context, r),
                          ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onOpen,
                    style: TextButton.styleFrom(
                      foregroundColor: p.textMuted,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline, size: 18),
                    label: Text('${activity.commentCount}'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReactionButton extends StatelessWidget {
  const _ReactionButton({
    required this.reaction,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final Reaction reaction;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: selected ? p.accent.withValues(alpha: 0.16) : p.background,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? p.accent : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(reaction.emoji, style: const TextStyle(fontSize: 16)),
                if (count > 0) ...[
                  const SizedBox(width: 4),
                  Text(
                    '$count',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected ? p.accent : p.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: ShapeDecoration(
      shape: StadiumBorder(side: BorderSide(color: color, width: 1.5)),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
    ),
  );
}
