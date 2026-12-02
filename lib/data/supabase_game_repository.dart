import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/game.dart';
import 'game_repository.dart';

/// Jogos na nuvem (tabela `games`), com cópia no aparelho.
///
/// - Lê e grava primeiro na cópia local: o app abre na hora e funciona
///   sem internet.
/// - Cada mudança entra numa fila de pendentes (ids salvos/apagados),
///   enviada à nuvem assim que possível.
/// - [sync] envia os pendentes e baixa a lista da nuvem. O que ainda
///   estiver pendente prevalece sobre a versão da nuvem.
/// - Na primeira sincronização da conta, os jogos que já estavam no
///   aparelho entram como pendentes (sobem para a nuvem).
class SupabaseGameRepository extends GameRepository {
  SupabaseGameRepository(this._client, {required this.userId})
      : _local = LocalGameRepository(userId: userId);

  final SupabaseClient _client;
  final String userId;
  final LocalGameRepository _local;

  String get _pendingKey => 'games_pending_$userId';
  String get _uploadedKey => 'games_uploaded_$userId';

  // ---------- fila de pendentes ----------

  Future<({Set<String> upserts, Set<String> deletes})> _pending() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingKey);
    if (raw == null) return (upserts: <String>{}, deletes: <String>{});
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return (
      upserts: {...(json['upserts'] as List).cast<String>()},
      deletes: {...(json['deletes'] as List).cast<String>()},
    );
  }

  Future<void> _savePending(Set<String> upserts, Set<String> deletes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _pendingKey,
      jsonEncode({'upserts': upserts.toList(), 'deletes': deletes.toList()}),
    );
  }

  // ---------- operações ----------

  @override
  Future<List<Game>> loadAll() => _local.loadAll();

  @override
  Future<void> upsert(Game game) async {
    await _local.upsert(game);
    final p = await _pending();
    p.deletes.remove(game.id);
    await _savePending(p.upserts..add(game.id), p.deletes);
    _pushInBackground();
  }

  @override
  Future<void> delete(String id) async {
    await _local.delete(id);
    final p = await _pending();
    p.upserts.remove(id);
    await _savePending(p.upserts, p.deletes..add(id));
    _pushInBackground();
  }

  void _pushInBackground() {
    _push().catchError((Object e) {
      debugPrint('Jogos ficaram pendentes (sem conexão?): $e');
    });
  }

  Future<void>? _pushing;

  /// Envia os pendentes. Uma execução por vez.
  Future<void> _push() {
    return _pushing ??= _doPush().whenComplete(() => _pushing = null);
  }

  Future<void> _doPush() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_uploadedKey) ?? false)) {
      // Primeira vez desta conta: tudo que está no aparelho sobe.
      final p = await _pending();
      final all = await _local.loadAll();
      await _savePending({...p.upserts, ...all.map((g) => g.id)}, p.deletes);
      await prefs.setBool(_uploadedKey, true);
    }

    final p = await _pending();
    if (p.upserts.isEmpty && p.deletes.isEmpty) return;

    final games = await _local.loadAll();
    final toSend = games.where((g) => p.upserts.contains(g.id)).toList();
    if (toSend.isNotEmpty) {
      await _client.from('games').upsert(
            toSend.map(_toRow).toList(),
            onConflict: 'user_id,id',
          );
    }
    if (p.deletes.isNotEmpty) {
      await _client
          .from('games')
          .delete()
          .eq('user_id', userId)
          .inFilter('id', p.deletes.toList());
    }

    // Tira da fila só o que foi enviado (pode ter mudado algo no meio).
    // Um jogo editado durante o envio continua pendente.
    final sentIds = toSend.map((g) => g.id).toSet();
    final latest = {for (final g in await _local.loadAll()) g.id: g};
    final unchanged = sentIds.where((id) {
      final before = toSend.firstWhere((g) => g.id == id);
      final now = latest[id];
      return now != null &&
          jsonEncode(now.toJson()) == jsonEncode(before.toJson());
    }).toSet();
    final now = await _pending();
    await _savePending(
      now.upserts.difference(unchanged),
      now.deletes.difference(p.deletes),
    );
  }

  @override
  Future<List<Game>?> sync() async {
    await _push();

    final rows = await _client
        .from('games')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: false);
    final remote = rows.map(_fromRow).toList();

    // O que ainda está pendente no aparelho vence a versão da nuvem.
    final p = await _pending();
    final local = await _local.loadAll();
    final merged = [
      ...local.where((g) => p.upserts.contains(g.id)),
      ...remote.where(
          (g) => !p.upserts.contains(g.id) && !p.deletes.contains(g.id)),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    await _local.saveAll(merged);
    return merged;
  }

  // ---------- conversão ----------

  Map<String, dynamic> _toRow(Game g) => {
        'user_id': userId,
        'id': g.id,
        'title': g.title,
        'platform': g.platform,
        'status': g.status.name,
        'rating': g.rating,
        'notes': g.notes,
        'cover_url': g.coverUrl,
        'rawg_id': g.rawgId,
        'created_at': g.createdAt.toUtc().toIso8601String(),
      };

  static Game _fromRow(Map<String, dynamic> r) => Game(
        id: r['id'] as String,
        title: r['title'] as String,
        platform: r['platform'] as String? ?? '',
        status:
            GameStatus.values.asNameMap()[r['status']] ?? GameStatus.backlog,
        rating: r['rating'] as int?,
        notes: r['notes'] as String? ?? '',
        coverUrl: r['cover_url'] as String?,
        rawgId: r['rawg_id'] as int?,
        createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
      );
}
