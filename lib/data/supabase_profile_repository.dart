import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';
import 'profile_repository.dart';

/// Perfil guardado no Supabase (tabela `profiles` + bucket `profile-images`).
/// Veja `supabase/schema.sql`.
class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;
  static const _bucket = 'profile-images';

  String get _uid {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Nenhum usuário logado.');
    return user.id;
  }

  @override
  Future<UserProfile> load() async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', _uid)
        .maybeSingle();
    if (row == null) return const UserProfile();
    return profileFromRow(row);
  }

  /// Converte uma linha da tabela `profiles` (meu perfil ou de outra pessoa).
  static UserProfile profileFromRow(Map<String, dynamic> row) => UserProfile(
    nickname: row['username'] as String? ?? '',
    name: row['name'] as String? ?? '',
    bio: row['bio'] as String? ?? '',
    favoritePlatform: row['favorite_platform'] as String? ?? '',
    favoriteGenre: row['favorite_genre'] as String? ?? '',
    borderColor: (row['border_color'] as num?)?.toInt(),
    photoPath: row['avatar_url'] as String?,
    bannerPath: row['banner_url'] as String?,
    borderItem: row['border_item'] as String?,
    accentItem: row['accent_item'] as String?,
    badgeItem: row['badge_item'] as String?,
    frameItem: row['frame_item'] as String?,
    themeItem: row['theme_item'] as String?,
  );

  @override
  Future<void> save(UserProfile profile) async {
    try {
      await _client
          .from('profiles')
          .update({
            'username': profile.nickname,
            'name': profile.name,
            'bio': profile.bio,
            'favorite_platform': profile.favoritePlatform,
            'favorite_genre': profile.favoriteGenre,
            'border_color': profile.borderColor,
            'avatar_url': profile.photoPath,
            'banner_url': profile.bannerPath,
          })
          .eq('id', _uid);
    } on PostgrestException catch (e) {
      // 23505 = valor repetido em coluna única (o @apelido).
      if (e.code == '23505') throw const UsernameTakenException();
      rethrow;
    }
  }

  @override
  Future<String> storePhoto(
    String sourcePath, {
    String prefix = 'avatar',
  }) async {
    final ext = sourcePath.contains('.')
        ? sourcePath.split('.').last.toLowerCase()
        : 'jpg';
    // Nome único: evita que o celular mostre a imagem antiga do cache.
    final path =
        '$_uid/${prefix}_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _client.storage.from(_bucket).upload(path, File(sourcePath));
    return _client.storage.from(_bucket).getPublicUrl(path);
  }

  @override
  Future<void> deletePhoto(String pathOrUrl) async {
    final marker = '/$_bucket/';
    final i = pathOrUrl.indexOf(marker);
    if (i >= 0) {
      final path = pathOrUrl.substring(i + marker.length);
      await _client.storage.from(_bucket).remove([path]);
    } else {
      // Sobra de antes da migração: arquivo que estava só no aparelho.
      final file = File(pathOrUrl);
      if (await file.exists()) await file.delete();
    }
  }
}
