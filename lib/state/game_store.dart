import 'package:flutter/foundation.dart';

import '../data/game_repository.dart';
import '../models/game.dart';

/// Estado global da lista de jogos.
class GameStore extends ChangeNotifier {
  GameStore(this._repo);

  final GameRepository _repo;
  List<Game> _games = [];
  bool _loading = true;
  GameStatus? _filter;

  bool get loading => _loading;
  GameStatus? get filter => _filter;

  /// Todos os jogos, ignorando o filtro.
  List<Game> get allGames => List.unmodifiable(_games);

  List<Game> get games => _filter == null
      ? List.unmodifiable(_games)
      : _games.where((g) => g.status == _filter).toList();

  Future<void> load() async {
    _games = await _repo.loadAll();
    _loading = false;
    notifyListeners();
  }

  void setFilter(GameStatus? status) {
    _filter = status;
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
