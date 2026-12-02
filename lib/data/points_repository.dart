import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/shop.dart';

/// Uma linha do extrato de pontos.
class PointsEntry {
  const PointsEntry({
    required this.amount,
    required this.reason,
    required this.createdAt,
  });

  final int amount;
  final String reason;
  final DateTime createdAt;

  String get label => switch (reason) {
    'game_added' => 'Jogo cadastrado',
    'game_finished' => 'Jogo zerado',
    'friend' => 'Nova amizade',
    'daily' => 'Entrou no app',
    'purchase' => 'Compra na loja',
    'bonus' => 'Bônus',
    _ => 'Pontos',
  };
}

/// Erros de compra com mensagem para o usuário.
class PurchaseException implements Exception {
  const PurchaseException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Pontos e loja no Supabase. Veja `supabase/04_points.sql`.
/// Todo cálculo de pontos acontece no servidor; aqui só lemos e pedimos.
class PointsRepository {
  PointsRepository(this._client);

  final SupabaseClient _client;

  String get _uid {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Nenhum usuário logado.');
    return user.id;
  }

  Future<int> balance() async =>
      ((await _client.rpc('my_points')) as num?)?.toInt() ?? 0;

  /// +10 uma vez por dia. Devolve quanto ganhou agora (0 se já tinha).
  Future<int> dailyCheckin() async =>
      ((await _client.rpc('daily_checkin')) as num?)?.toInt() ?? 0;

  Future<List<PointsEntry>> history({int limit = 30}) async {
    final rows = await _client
        .from('points_ledger')
        .select('amount, reason, created_at')
        .eq('user_id', _uid)
        .order('created_at', ascending: false)
        .limit(limit);
    return [
      for (final r in rows)
        PointsEntry(
          amount: (r['amount'] as num).toInt(),
          reason: r['reason'] as String,
          createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
        ),
    ];
  }

  Future<List<ShopItem>> items() async {
    final rows = await _client
        .from('shop_items')
        .select()
        .order('kind')
        .order('sort');
    final kinds = ItemKind.values.asNameMap();
    return [
      for (final r in rows)
        if (kinds[r['kind']] != null)
          ShopItem(
            id: r['id'] as String,
            kind: kinds[r['kind']]!,
            name: r['name'] as String,
            price: (r['price'] as num).toInt(),
          ),
    ];
  }

  Future<Set<String>> owned() async {
    final rows = await _client
        .from('user_items')
        .select('item_id')
        .eq('user_id', _uid);
    return {for (final r in rows) r['item_id'] as String};
  }

  /// Compra e devolve o novo saldo.
  Future<int> buy(String itemId) async {
    try {
      final result = await _client.rpc('buy_item', params: {'item': itemId});
      return (result as num).toInt();
    } on PostgrestException catch (e) {
      if (e.message.contains('not_enough_points')) {
        throw const PurchaseException('Pontos insuficientes.');
      }
      if (e.message.contains('already_owned')) {
        throw const PurchaseException('Você já tem este item.');
      }
      rethrow;
    }
  }

  /// Equipa [itemId] (ou tira, se nulo) no perfil.
  Future<void> equip(ItemKind kind, String? itemId) =>
      _client.from('profiles').update({kind.column: itemId}).eq('id', _uid);
}
