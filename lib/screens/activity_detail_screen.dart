import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/activity.dart';
import '../state/auth_store.dart';
import '../state/notifications_store.dart';
import '../theme/app_theme.dart';
import '../utils/time_ago.dart';
import '../widgets/activity_card.dart';
import '../widgets/profile_avatar.dart';
import 'friend_profile_screen.dart';

/// Uma publicação com os comentários e o campo para comentar.
/// Ao voltar, devolve a versão atualizada (reações / nº de comentários).
class ActivityDetailScreen extends StatefulWidget {
  const ActivityDetailScreen({
    super.key,
    required this.activityId,
    this.initial,
  });

  final int activityId;
  final Activity? initial;

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  late Activity? _activity = widget.initial;
  List<ActivityComment> _comments = [];
  bool _loading = true;
  bool _sending = false;
  bool _notFound = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = context.read<NotificationsStore>().repo!;
    try {
      final results = await Future.wait([
        repo.activity(widget.activityId),
        repo.comments(widget.activityId),
      ]);
      if (!mounted) return;
      final activity = results[0] as Activity?;
      setState(() {
        _activity = activity;
        _notFound = activity == null;
        _comments = results[1] as List<ActivityComment>;
      });
    } catch (e) {
      debugPrint('Falha ao carregar a publicação: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    final repo = context.read<NotificationsStore>().repo!;
    setState(() => _sending = true);
    try {
      await repo.addComment(widget.activityId, text);
      _input.clear();
      final comments = await repo.comments(widget.activityId);
      if (!mounted) return;
      setState(() {
        _comments = comments;
        _activity = _activity?.copyWith(commentCount: comments.length);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      debugPrint('Falha ao comentar: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Não foi possível enviar.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(ActivityComment c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Apagar comentário?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<NotificationsStore>().repo!.deleteComment(c.id);
      if (!mounted) return;
      setState(() {
        _comments = _comments.where((x) => x.id != c.id).toList();
        _activity = _activity?.copyWith(commentCount: _comments.length);
      });
    } catch (e) {
      debugPrint('Falha ao apagar comentário: $e');
    }
  }

  void _replaceComment(ActivityComment updated) {
    setState(() {
      _comments = [for (final c in _comments) c.id == updated.id ? updated : c];
    });
  }

  /// Reage a um comentário: muda na hora e desfaz se der erro.
  Future<void> _reactToComment(ActivityComment c, Reaction r) async {
    final after = c.toggled(r);
    _replaceComment(after);
    try {
      await context.read<NotificationsStore>().repo!.setCommentReaction(
        c.id,
        r,
        after.myReactions.contains(r),
      );
    } catch (e) {
      debugPrint('Falha ao reagir ao comentário: $e');
      if (!mounted) return;
      _replaceComment(c);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível reagir agora.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final me = context.read<AuthStore>().user?.id;
    final activity = _activity;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_activity);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Publicação')),
        body: _notFound
            ? Center(
                child: Text(
                  'Esta publicação não está mais disponível.',
                  style: TextStyle(color: p.textMuted),
                ),
              )
            : Column(
                children: [
                  Expanded(
                    child: ListView(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      children: [
                        if (activity != null)
                          ActivityCard(
                            activity: activity,
                            onChanged: (a) => setState(() => _activity = a),
                          ),
                        const SizedBox(height: 16),
                        if (_loading)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_comments.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              'Nenhum comentário ainda. Seja o primeiro!',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: p.textMuted),
                            ),
                          )
                        else
                          for (final c in _comments)
                            _CommentTile(
                              comment: c,
                              canDelete:
                                  c.author.id == me ||
                                  activity?.author.id == me,
                              onDelete: () => _delete(c),
                              isMe: c.author.id == me,
                              onReact: (r) => _reactToComment(c, r),
                            ),
                      ],
                    ),
                  ),
                  _Composer(
                    controller: _input,
                    sending: _sending,
                    onSend: _send,
                  ),
                ],
              ),
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.canDelete,
    required this.onDelete,
    required this.isMe,
    required this.onReact,
  });

  final ActivityComment comment;
  final bool canDelete;
  final VoidCallback onDelete;
  final bool isMe;
  final ValueChanged<Reaction> onReact;

  /// Seletor de reação (toque no "+😊" abaixo do comentário).
  Future<void> _pickReaction(BuildContext context) async {
    final p = AppPalette.of(context);
    final picked = await showModalBottomSheet<Reaction>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final r in Reaction.values)
                InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(sheet, r),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: comment.myReactions.contains(r)
                          ? p.accent.withValues(alpha: 0.18)
                          : null,
                    ),
                    child: Text(r.emoji, style: const TextStyle(fontSize: 30)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) onReact(picked);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final author = comment.author.profile;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: isMe
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          FriendProfileScreen(person: comment.author),
                    ),
                  ),
            child: ProfileAvatar(
              initials: author.initials,
              photoPath: author.photoPath,
              borderColor: author.borderColor == null
                  ? null
                  : Color(author.borderColor!),
              borderItem: author.borderItem,
              size: 34,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onLongPress: canDelete ? onDelete : null,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                author.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: p.text,
                                ),
                              ),
                            ),
                            Text(
                              timeAgo(comment.createdAt),
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          comment.body,
                          style: TextStyle(color: p.text, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ),
                // Reações do comentário + botão para reagir.
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final r in Reaction.values)
                        if ((comment.reactions[r] ?? 0) > 0)
                          _MiniReaction(
                            reaction: r,
                            count: comment.reactions[r]!,
                            selected: comment.myReactions.contains(r),
                            onTap: () => onReact(r),
                          ),
                      InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => _pickReaction(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Icon(
                            Icons.add_reaction_outlined,
                            size: 18,
                            color: p.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Reação pequena abaixo de um comentário (toque liga/desliga a minha).
class _MiniReaction extends StatelessWidget {
  const _MiniReaction({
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
    return Material(
      color: selected ? p.accent.withValues(alpha: 0.16) : p.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? p.accent : Colors.transparent,
          width: 1.2,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Text(
            '${reaction.emoji} $count',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? p.accent : p.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        decoration: BoxDecoration(
          color: p.background,
          border: Border(top: BorderSide(color: p.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Escreva um comentário...',
                  counterText: '',
                  isDense: true,
                ),
                onSubmitted: (_) => onSend(),
              ),
            ),
            const SizedBox(width: 6),
            sending
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton.filled(
                    tooltip: 'Enviar',
                    onPressed: onSend,
                    icon: const Icon(Icons.send),
                  ),
          ],
        ),
      ),
    );
  }
}
