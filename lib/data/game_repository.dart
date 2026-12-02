import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game.dart';
import 'legacy_data.dart';

/// Contrato de persistência dos jogos.
abstract class GameRepository {
  Future<List<Game>> loadAll();
  Future<void> upsert(Game game);
  Future<void> delete(String id);

  /// Sincroniza com a nuvem e devolve a lista atualizada.
  /// Repositórios só locais devolvem null (nada a fazer).
  Future<List<Game>?> sync() async => null;
}

/// Jogos guardados no aparelho (SharedPreferences, em JSON).
///
/// Cada conta tem a sua lista (`games_<id da conta>`). Sem conta (modo
/// local), usa a lista antiga `games`. A conta dona dos dados antigos
/// (ver [LegacyData]) recebe essa lista antiga na primeira vez.
class LocalGameRepository extends GameRepository {
  LocalGameRepository({this.userId});

  final String? userId;

  static const _legacyKey = 'games';
  String get _key => userId == null ? _legacyKey : 'games_$userId';

  @override
  Future<List<Game>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    var raw = prefs.getString(_key);

    if (raw == null && userId != null && await LegacyData.owner() == userId) {
      raw = prefs.getString(_legacyKey);
      if (raw != null) await prefs.setString(_key, raw);
    }

    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => Game.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> saveAll(List<Game> games) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(games.map((g) => g.toJson()).toList()),
    );
  }

  @override
  Future<void> upsert(Game game) async {
    final games = await loadAll();
    final i = games.indexWhere((g) => g.id == game.id);
    if (i >= 0) {
      games[i] = game;
    } else {
      games.insert(0, game);
    }
    await saveAll(games);
  }

  @override
  Future<void> delete(String id) async {
    final games = await loadAll()
      ..removeWhere((g) => g.id == id);
    await saveAll(games);
  }
}
