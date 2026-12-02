import 'package:flutter/foundation.dart';

import '../data/friends_repository.dart';

/// Amigos e pedidos da conta logada.
class FriendsStore extends ChangeNotifier {
  FriendsStore(this._repo);

  /// Nulo no modo local (sem Supabase): não há amigos.
  final FriendsRepository? _repo;

  FriendsRepository? get repo => _repo;
  bool get available => _repo != null;

  FriendLists _lists = const FriendLists();
  bool _loading = false;
  String? _error;

  FriendLists get lists => _lists;
  bool get loading => _loading;
  String? get error => _error;

  /// Quantos pedidos recebidos esperam resposta (para o aviso na tela inicial).
  int get pendingCount => _lists.incoming.length;

  FriendState stateOf(String id) => _lists.stateOf(id);

  void reset() {
    _lists = const FriendLists();
    _error = null;
    notifyListeners();
  }

  Future<void> refresh() async {
    final repo = _repo;
    if (repo == null) return;
    _loading = true;
    notifyListeners();
    try {
      _lists = await repo.lists();
      _error = null;
    } catch (e) {
      debugPrint('Falha ao carregar amigos: $e');
      _error = 'Não foi possível carregar seus amigos. Verifique a internet.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> sendRequest(String id) async {
    await _repo!.sendRequest(id);
    await refresh();
  }

  Future<void> accept(String id) async {
    await _repo!.accept(id);
    await refresh();
  }

  Future<void> remove(String id) async {
    await _repo!.remove(id);
    await refresh();
  }
}
