import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game.dart';
import 'legacy_data.dart';

/// Contrato de persistência. Troque a implementação (ex.: sqflite, Hive,
/// Firebase) sem mexer no resto do app.
abstract class GameRepository {
  Future<List<Game>> loadAll();
  Future<void> saveAll(List<Game> games);
}

/// Jogos guardados no aparelho (SharedPreferences, em JSON).
///
/// Cada conta tem a sua lista (`games_<id da conta>`). Sem conta (modo
/// local), usa a lista antiga `games`. A conta dona dos dados antigos
/// (ver [LegacyData]) recebe essa lista antiga na primeira vez.
class LocalGameRepository implements GameRepository {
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

  @override
  Future<void> saveAll(List<Game> games) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(games.map((g) => g.toJson()).toList()));
  }
}
