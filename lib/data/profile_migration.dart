import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';
import 'legacy_data.dart';
import 'profile_repository.dart';

/// Leva o perfil que estava só no aparelho para a conta na nuvem.
///
/// Roda uma vez por conta. Só preenche o que estiver vazio na nuvem —
/// nunca sobrescreve dados que a conta já tenha.
class ProfileMigration {
  ProfileMigration({required this.local, required this.remote});

  final ProfileRepository local;
  final ProfileRepository remote;

  static String _flag(String userId) => 'profile_migrated_$userId';

  Future<void> runIfNeeded(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_flag(userId)) ?? false) return;

    // Só a conta dona dos dados antigos recebe o perfil do aparelho.
    if (!await LegacyData.claim(userId)) {
      await prefs.setBool(_flag(userId), true);
      return;
    }

    final old = await local.load();
    final cloud = await remote.load();

    String pick(String cloudValue, String localValue) =>
        cloudValue.isNotEmpty ? cloudValue : localValue;

    Future<String?> upload(
      String? cloudUrl,
      String? localPath,
      String prefix,
    ) async {
      if (cloudUrl != null) return cloudUrl;
      if (localPath == null || !File(localPath).existsSync()) return null;
      return remote.storePhoto(localPath, prefix: prefix);
    }

    final merged = UserProfile(
      // O @apelido vem do cadastro (já validado e único).
      nickname: cloud.nickname,
      name: pick(cloud.name, old.name),
      bio: pick(cloud.bio, old.bio),
      favoritePlatform: pick(cloud.favoritePlatform, old.favoritePlatform),
      favoriteGenre: pick(cloud.favoriteGenre, old.favoriteGenre),
      borderColor: cloud.borderColor ?? old.borderColor,
      photoPath: await upload(cloud.photoPath, old.photoPath, 'avatar'),
      bannerPath: await upload(cloud.bannerPath, old.bannerPath, 'banner'),
    );

    await remote.save(merged);
    // Os arquivos locais ficam como cópia de segurança; só marcamos como feito.
    await prefs.setBool(_flag(userId), true);
  }
}
