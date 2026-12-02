import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/activity.dart';
import '../state/notifications_store.dart';
import '../theme/app_theme.dart';
import '../widgets/activity_card.dart';
import 'activity_detail_screen.dart';
import 'friends_screen.dart';

/// "Atividades de Amigos": o que os amigos (e você) andam jogando.
class ActivityFeedScreen extends StatefulWidget {
  const ActivityFeedScreen({super.key});

  @override
  State<ActivityFeedScreen> createState() => _ActivityFeedScreenState();
}

class _ActivityFeedScreenState extends State<ActivityFeedScreen> {
  static const _pageSize = 20;

  final _scroll = ScrollController();
  List<Activity> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 600) _loadMore();
    });
    _refresh();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final repo = context.read<NotificationsStore>().repo;
    if (repo == null) return;
    try {
      final items = await repo.feed(limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _items = items;
        _hasMore = items.length == _pageSize;
        _error = null;
      });
    } catch (e) {
      debugPrint('Falha ao carregar o feed: $e');
      if (mounted) {
        setState(() => _error = 'Não foi possível carregar as atividades.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _items.isEmpty) return;
    final repo = context.read<NotificationsStore>().repo!;
    setState(() => _loadingMore = true);
    try {
      final more = await repo.feed(
        before: _items.last.createdAt,
        limit: _pageSize,
      );
      if (!mounted) return;
      setState(() {
        _items = [..._items, ...more];
        _hasMore = more.length == _pageSize;
      });
    } catch (e) {
      debugPrint('Falha ao carregar mais atividades: $e');
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _replace(Activity updated) {
    setState(() {
      _items = [for (final a in _items) a.id == updated.id ? updated : a];
    });
  }

  Future<void> _open(Activity activity) async {
    final updated = await Navigator.of(context).push<Activity>(
      MaterialPageRoute(
        builder: (_) =>
            ActivityDetailScreen(activityId: activity.id, initial: activity),
      ),
    );
    if (updated != null && mounted) _replace(updated);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error != null && _items.isEmpty) {
      body = _Message(icon: Icons.cloud_off, text: _error!);
    } else if (_items.isEmpty) {
      body = _Message(
        icon: Icons.dynamic_feed,
        text:
            'Nada por aqui ainda. Quando você ou seus amigos adicionarem, '
            'começarem ou zerarem um jogo, aparece aqui.',
        action: FilledButton.icon(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const FriendsScreen())),
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Encontrar amigos'),
        ),
      );
    } else {
      body = ListView.separated(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        itemCount: _items.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (i == _items.length) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: _loadingMore
                    ? const CircularProgressIndicator()
                    : Text(
                        _hasMore ? '' : 'Isso é tudo por enquanto.',
                        style: TextStyle(color: p.textMuted),
                      ),
              ),
            );
          }
          final a = _items[i];
          return ActivityCard(
            activity: a,
            onChanged: _replace,
            onOpen: () => _open(a),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Atividades de Amigos')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: body is ListView
            ? body
            : LayoutBuilder(
                builder: (context, c) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(height: c.maxHeight, child: body),
                ),
              ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.action});
  final IconData icon;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: p.textMuted),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textMuted, height: 1.4),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
