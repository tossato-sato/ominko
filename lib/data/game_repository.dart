import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/game.dart';

/// Contrato de persistência. Troque a implementação (ex.: sqflite, Hive,
/// Firebase) sem mexer no resto do app.
abstract class GameRepository {
  Future<List<Game>> loadAll();
  Future<void> saveAll(List<Game> games);
}

/// Implementação simples usando SharedPreferences (JSON).
class LocalGameRepository implements GameRepository {
  static const _key = 'games';

  @override
  Future<List<Game>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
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
