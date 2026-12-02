import 'package:shared_preferences/shared_preferences.dart';

/// Dados que existiam no aparelho antes das contas (perfil e jogos antigos)
/// pertencem a UMA conta só: a primeira que entrar neste aparelho.
///
/// Sem isso, toda conta nova herdaria uma cópia dos dados antigos.
class LegacyData {
  static const _ownerKey = 'legacy_data_owner';

  /// Dono dos dados antigos, ou null se ninguém entrou ainda.
  static Future<String?> owner() async =>
      (await SharedPreferences.getInstance()).getString(_ownerKey);

  /// Marca [userId] como dono se ainda não houver um.
  /// Devolve true se [userId] é (ou acabou de virar) o dono.
  static Future<bool> claim(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getString(_ownerKey);
    if (current == null) {
      await prefs.setString(_ownerKey, userId);
      return true;
    }
    return current == userId;
  }
}
