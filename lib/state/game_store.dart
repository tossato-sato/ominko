import 'package:flutter/foundation.dart';

import '../data/game_repository.dart';
import '../models/game.dart';

/// Estado global da lista de jogos.
class GameStore extends ChangeNotifier {
  GameStore(this._repo);

  GameRepository _repo;
  List<Game> _games = [];
  bool _loading = true;
  bool _syncing = false;
  bool _offline = false;

  bool get loading => _loading;
  bool get syncing => _syncing;

  /// A última sincronização falhou (sem internet?). Os dados continuam
  /// salvos no aparelho e sobem na próxima vez.
  bool get offline => _offline;

  /// Todos os jogos (mais recentes primeiro).
  List<Game> get allGames => List.unmodifiable(_games);

  /// Jogos de um status específico.
  List<Game> byStatus(GameStatus status) =>
      _games.where((g) => g.status == status).toList();

  /// Troca de conta: passa a usar a lista de jogos de [repo].
  Future<void> switchTo(GameRepository repo) async {
    _repo = repo;
    _games = [];
    _loading = true;
    _offline = false;
    notifyListeners();
    await load();
  }

  /// Mostra a cópia do aparelho na hora e sincroniza em seguida.
  Future<void> load() async {
    _games = await _repo.loadAll();
    _loading = false;
    notifyListeners();
    sync();
  }

  Future<void> sync() async {
    if (_syncing) return;
    final repo = _repo;
    _syncing = true;
    notifyListeners();
    try {
      final fresh = await repo.sync();
      if (fresh != null && identical(repo, _repo)) _games = fresh;
      _offline = false;
    } catch (e) {
      debugPrint('Falha ao sincronizar os jogos: $e');
      _offline = true;
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  Future<void> upsert(Game game) async {
    final i = _games.indexWhere((g) => g.id == game.id);
    if (i >= 0) {
      _games[i] = game;
    } else {
      _games.insert(0, game);
    }
    notifyListeners();
    await _repo.upsert(game);
  }

  Future<void> remove(String id) async {
    _games.removeWhere((g) => g.id == id);
    notifyListeners();
    await _repo.delete(id);
  }
}
