import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

/// Contrato de persistência do perfil.
abstract class ProfileRepository {
  Future<UserProfile> load();

  /// Pode lançar [UsernameTakenException] se o @apelido já estiver em uso.
  Future<void> save(UserProfile profile);

  /// Guarda a imagem escolhida e devolve onde ela ficou: um caminho local
  /// ou uma URL (na nuvem). [prefix] identifica o tipo ('avatar', 'banner').
  Future<String> storePhoto(String sourcePath, {String prefix = 'avatar'});
  Future<void> deletePhoto(String pathOrUrl);
}

/// O @apelido escolhido já pertence a outra pessoa.
class UsernameTakenException implements Exception {
  const UsernameTakenException();
  @override
  String toString() => 'Esse @apelido já está em uso.';
}

class LocalProfileRepository implements ProfileRepository {
  static const _key = 'profile';

  @override
  Future<UserProfile> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const UserProfile();
    return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  @override
  Future<void> save(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(profile.toJson()));
  }

  @override
  Future<String> storePhoto(
    String sourcePath, {
    String prefix = 'avatar',
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final ext = sourcePath.contains('.') ? sourcePath.split('.').last : 'jpg';
    // Nome único para evitar que a imagem antiga fique em cache.
    final target =
        '${dir.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await File(sourcePath).copy(target);
    return target;
  }

  @override
  Future<void> deletePhoto(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }
}
