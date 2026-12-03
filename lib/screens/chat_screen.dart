import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/friends_repository.dart';
import '../models/message.dart';
import '../state/chat_store.dart';
import '../theme/app_theme.dart';
import '../widgets/profile_avatar.dart';
import 'friend_profile_screen.dart';

/// Conversa com um amigo. Mensagens novas chegam em tempo real.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.person});
  final PublicProfile person;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  /// Da mais nova para a mais antiga (a lista é desenhada de baixo para cima).
  List<ChatMessage> _messages = [];
  bool _loading = true;
  bool _loadingOlder = false;
  bool _hasOlder = true;
  bool _sending = false;
  String? _error;
  StreamSubscription<ChatMessage>? _sub;
  late final ChatStore _chat = context.read<ChatStore>();

  String get _other => widget.person.id;

  @override
  void initState() {
    super.initState();
    _chat.openWith = _other;
    _sub = _chat.incoming.where((m) => m.sender == _other).listen((m) {
      if (_messages.any((x) => x.id == m.id)) return;
      setState(() => _messages = [m, ..._messages]);
      _chat.markRead(_other);
    });
    _scroll.addListener(_onScroll);
    _input.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    if (_chat.openWith == _other) _chat.openWith = null;
    _sub?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final list = await _chat.repo!.messages(_other);
      if (!mounted) return;
      setState(() {
        _messages = list;
        _hasOlder = list.length == 50;
        _error = null;
      });
      _chat.markRead(_other);
    } catch (e) {
      debugPrint('Falha ao carregar mensagens: $e');
      if (mounted) {
        setState(() => _error = 'Não foi possível carregar a conversa.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Perto do topo (fim da lista invertida): carrega as anteriores.
  void _onScroll() {
    if (_scroll.position.extentAfter < 300) _loadOlder();
  }

  Future<void> _loadOlder() async {
    if (_loadingOlder || !_hasOlder || _messages.isEmpty) return;
    _loadingOlder = true;
    try {
      final older = await _chat.repo!.messages(
        _other,
        beforeId: _messages.last.id,
      );
      if (!mounted) return;
      setState(() {
        _messages = [..._messages, ...older];
        _hasOlder = older.length == 50;
      });
    } catch (e) {
      debugPrint('Falha ao carregar mensagens antigas: $e');
    } finally {
      _loadingOlder = false;
    }
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final sent = await _chat.repo!.send(_other, text);
      if (!mounted) return;
      _input.clear();
      setState(() => _messages = [sent, ..._messages]);
      _chat.refresh();
      if (_scroll.hasClients) {
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    } catch (e) {
      debugPrint('Falha ao enviar mensagem: $e');
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Não foi possível enviar. Verifique a internet.',
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final profile = widget.person.profile;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FriendProfileScreen(person: widget.person),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Row(
              children: [
                ProfileAvatar(
                  initials: profile.initials,
                  photoPath: profile.photoPath,
                  borderColor: profile.borderColor == null
                      ? null
                      : Color(profile.borderColor!),
                  borderItem: profile.borderItem,
                  size: 38,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                      Text(
                        '@${profile.nickname}',
                        style: TextStyle(fontSize: 13, color: p.textMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(child: _buildList(p)),
          _Composer(
            controller: _input,
            sending: _sending,
            onSend: _send,
          ),
        ],
      ),
    );
  }

  Widget _buildList(AppPalette p) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Text(_error!, style: TextStyle(color: p.textMuted)),
      );
    }
    if (_messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            'Diga oi para @${widget.person.profile.nickname}! 👋',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textMuted, fontSize: 15),
          ),
        ),
      );
    }

    final me = _chat.repo!.uid;
    return ListView.builder(
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      itemCount: _messages.length,
      itemBuilder: (context, i) {
        final m = _messages[i];
        // Lista invertida: o "anterior" na tela é o próximo do array.
        final older = i + 1 < _messages.length ? _messages[i + 1] : null;
        final newer = i > 0 ? _messages[i - 1] : null;
        final newDay = older == null || !_sameDay(older.createdAt, m.createdAt);
        // Agrupa mensagens seguidas da mesma pessoa.
        final lastOfGroup =
            newer == null ||
            newer.sender != m.sender ||
            !_sameDay(newer.createdAt, m.createdAt);
        return Column(
          children: [
            if (newDay) _DayLabel(date: m.createdAt),
            _Bubble(
              message: m,
              mine: m.sender == me,
              lastOfGroup: lastOfGroup,
            ),
          ],
        );
      },
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DayLabel extends StatelessWidget {
  const _DayLabel({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = today.difference(day).inDays;
    String two(int n) => n.toString().padLeft(2, '0');
    final text = switch (diff) {
      0 => 'Hoje',
      1 => 'Ontem',
      _ => '${two(date.day)}/${two(date.month)}/${date.year}',
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: p.textMuted,
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.message,
    required this.mine,
    required this.lastOfGroup,
  });

  final ChatMessage message;
  final bool mine;
  final bool lastOfGroup;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final bg = mine ? p.accent : p.surface;
    final fg = mine ? Colors.white : p.text;
    final d = message.createdAt;
    String two(int n) => n.toString().padLeft(2, '0');
    const r = Radius.circular(18);
    const tail = Radius.circular(4);

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.78,
        ),
        child: Container(
          margin: EdgeInsets.only(bottom: lastOfGroup ? 10 : 3),
          padding: const EdgeInsets.fromLTRB(14, 9, 14, 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.only(
              topLeft: r,
              topRight: r,
              bottomLeft: !mine && lastOfGroup ? tail : r,
              bottomRight: mine && lastOfGroup ? tail : r,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              SelectableText(
                message.body,
                style: TextStyle(color: fg, fontSize: 15, height: 1.35),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${two(d.hour)}:${two(d.minute)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: fg.withValues(alpha: 0.7),
                    ),
                  ),
                  if (mine) ...[
                    const SizedBox(width: 3),
                    Icon(
                      message.readAt == null ? Icons.done : Icons.done_all,
                      size: 14,
                      color: fg.withValues(alpha: 0.7),
                    ),
                  ],
                ],
              ),
            ],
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
    final canSend = controller.text.trim().isNotEmpty && !sending;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 5,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Mensagem',
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Enviar',
              onPressed: canSend ? onSend : null,
              icon: sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
            ),
          ],
        ),
      ),
    );
  }
}
