import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/chat_repository.dart';
import '../models/message.dart';

/// Conversas da conta logada. Escuta mensagens novas em tempo real.
class ChatStore extends ChangeNotifier {
  ChatStore(this._repo);

  /// Nulo no modo local (sem Supabase): não há chat.
  final ChatRepository? _repo;
  ChatRepository? get repo => _repo;
  bool get available => _repo != null;

  List<Conversation> _conversations = [];
  bool _loading = false;
  String? _error;
  RealtimeChannel? _channel;
  final _incoming = StreamController<ChatMessage>.broadcast();

  /// Conversa aberta na tela agora (não conta como não lida).
  String? openWith;

  List<Conversation> get conversations => _conversations;
  bool get loading => _loading;
  String? get error => _error;
  int get unreadTotal => _conversations.fold(0, (s, c) => s + c.unread);

  int unreadFrom(String other) => _conversations
      .where((c) => c.otherId == other)
      .fold(0, (s, c) => s + c.unread);

  /// Mensagens recebidas (a tela de conversa aberta escuta isto).
  Stream<ChatMessage> get incoming => _incoming.stream;

  Future<void> start() async {
    final repo = _repo;
    if (repo == null) return;
    await stop();
    try {
      _channel = repo.listen((m) {
        _incoming.add(m);
        refresh();
      });
    } catch (e) {
      debugPrint('Tempo real do chat indisponível: $e');
    }
    await refresh();
  }

  Future<void> stop() async {
    final channel = _channel;
    _channel = null;
    if (channel != null) await _repo?.stopListening(channel);
  }

  Future<void> reset() async {
    await stop();
    _conversations = [];
    _error = null;
    notifyListeners();
  }

  Future<void> refresh() async {
    final repo = _repo;
    if (repo == null) return;
    _loading = true;
    notifyListeners();
    try {
      final list = await repo.conversations();
      // A conversa aberta já está sendo lida.
      _conversations = [
        for (final c in list)
          c.otherId == openWith && c.unread > 0
              ? Conversation(
                  otherId: c.otherId,
                  lastBody: c.lastBody,
                  lastFromMe: c.lastFromMe,
                  lastAt: c.lastAt,
                  unread: 0,
                )
              : c,
      ];
      _error = null;
    } catch (e) {
      debugPrint('Falha ao carregar conversas: $e');
      _error = 'Não foi possível carregar as conversas. Verifique a internet.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> markRead(String other) async {
    try {
      await _repo?.markRead(other);
    } catch (e) {
      debugPrint('Falha ao marcar conversa como lida: $e');
    }
    await refresh();
  }

  @override
  void dispose() {
    _incoming.close();
    super.dispose();
  }
}
