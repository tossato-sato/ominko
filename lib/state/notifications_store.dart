import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/feed_repository.dart';
import '../models/activity.dart';

/// Notificações dentro do app (sininho) da conta logada.
/// Atualiza sozinho em tempo real enquanto o app está aberto.
class NotificationsStore extends ChangeNotifier {
  NotificationsStore(this._repo);

  /// Nulo no modo local (sem Supabase).
  final FeedRepository? _repo;
  FeedRepository? get repo => _repo;
  bool get available => _repo != null;

  List<AppNotification> _items = [];
  bool _loading = false;
  RealtimeChannel? _channel;

  /// Chamado a cada notificação nova (ex.: atualizar a lista de amigos).
  VoidCallback? onIncoming;

  List<AppNotification> get items => _items;
  bool get loading => _loading;
  int get unreadCount => _items.where((n) => !n.read).length;

  /// Ao entrar na conta: carrega e passa a escutar novidades.
  Future<void> start() async {
    final repo = _repo;
    if (repo == null) return;
    await stop();
    try {
      _channel = repo.listenNotifications(() {
        refresh();
        onIncoming?.call();
      });
    } catch (e) {
      debugPrint('Tempo real indisponível: $e');
    }
    await refresh();
  }

  Future<void> stop() async {
    final channel = _channel;
    _channel = null;
    if (channel != null) await _repo?.stopListening(channel);
  }

  /// Ao sair da conta.
  Future<void> reset() async {
    await stop();
    _items = [];
    notifyListeners();
  }

  Future<void> refresh() async {
    final repo = _repo;
    if (repo == null) return;
    _loading = true;
    notifyListeners();
    try {
      _items = await repo.notifications();
    } catch (e) {
      debugPrint('Falha ao carregar notificações: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> markAllRead() async {
    if (unreadCount == 0) return;
    _items = [for (final n in _items) n.read ? n : n.markedRead()];
    notifyListeners();
    try {
      await _repo?.markAllRead();
    } catch (e) {
      debugPrint('Falha ao marcar notificações como lidas: $e');
    }
  }
}
