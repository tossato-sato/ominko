import 'package:flutter/foundation.dart';

import '../data/points_repository.dart';
import '../models/shop.dart';

/// Saldo, loja, itens comprados e extrato da conta logada.
class PointsStore extends ChangeNotifier {
  PointsStore(this._repo);

  /// Nulo no modo local (sem Supabase): não há pontos.
  final PointsRepository? _repo;

  bool get available => _repo != null;

  int _balance = 0;
  List<ShopItem> _items = [];
  Set<String> _owned = {};
  List<PointsEntry> _history = [];
  bool _loading = false;
  String? _error;

  int get balance => _balance;
  List<ShopItem> get items => _items;
  List<PointsEntry> get history => _history;
  bool get loading => _loading;
  String? get error => _error;

  bool owns(String itemId) => _owned.contains(itemId);
  List<ShopItem> itemsOf(ItemKind kind) =>
      _items.where((i) => i.kind == kind).toList();

  void reset() {
    _balance = 0;
    _items = [];
    _owned = {};
    _history = [];
    _error = null;
    notifyListeners();
  }

  /// Ao entrar: ganha os pontos do dia e atualiza o saldo.
  Future<void> checkin() async {
    final repo = _repo;
    if (repo == null) return;
    try {
      await repo.dailyCheckin();
      _balance = await repo.balance();
      notifyListeners();
    } catch (e) {
      debugPrint('Falha no check-in de pontos: $e');
    }
  }

  Future<void> refresh() async {
    final repo = _repo;
    if (repo == null) return;
    _loading = true;
    notifyListeners();
    try {
      final results = await Future.wait([
        repo.balance(),
        repo.items(),
        repo.owned(),
        repo.history(),
      ]);
      _balance = results[0] as int;
      _items = results[1] as List<ShopItem>;
      _owned = results[2] as Set<String>;
      _history = results[3] as List<PointsEntry>;
      _error = null;
    } catch (e) {
      debugPrint('Falha ao carregar pontos: $e');
      _error = 'Não foi possível carregar a loja. Verifique a internet.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Compra; erros de regra chegam como [PurchaseException].
  Future<void> buy(ShopItem item) async {
    _balance = await _repo!.buy(item.id);
    _owned = {..._owned, item.id};
    notifyListeners();
    _history = await _repo.history();
    notifyListeners();
  }

  Future<void> equip(ItemKind kind, String? itemId) =>
      _repo!.equip(kind, itemId);
}
