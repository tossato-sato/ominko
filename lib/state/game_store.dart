import 'package:flutter/foundation.dart';

import '../data/game_repository.dart';
import '../models/game.dart';

/// Estado global da lista de jogos.
class GameStore extends ChangeNotifier {
  GameStore(this._repo);

  GameRepository _repo;

  /// Troca de conta: passa a usar a lista de jogos de [repo].
  Future<void> switchTo(GameRepository repo) async {
    _repo = repo;
    _games = [];
    _loading = true;
    notifyListeners();
    await load();
  }
  List<Game> _games = [];
  bool _loading = true;

  bool get loading => _loading;

  /// Todos os jogos (mais recentes primeiro).
  List<Game> get allGames => List.unmodifiable(_games);

  /// Jogos de um status específico.
  List<Game> byStatus(GameStatus status) =>
      _games.where((g) => g.status == status).toList();

  Future<void> load() async {
    _games = await _repo.loadAll();
    _loading = false;
    notifyListeners();
  }

  Future<void> upsert(Game game) async {
    final i = _games.indexWhere((g) => g.id == game.id);
    if (i >= 0) {
      _games[i] = game;
    } else {
      _games.insert(0, game);
    }
    await _persist();
  }

  Future<void> remove(String id) async {
    _games.removeWhere((g) => g.id == id);
    await _persist();
  }

  Future<void> _persist() async {
    notifyListeners();
    await _repo.saveAll(_games);
  }
}
