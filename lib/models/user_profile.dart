import '../utils/text.dart';

/// Perfil do usuário do app.
class UserProfile {
  const UserProfile({
    this.name = '',
    this.nickname = '',
    this.bio = '',
    this.favoritePlatform = '',
    this.favoriteGenre = '',
    this.photoPath,
    this.bannerPath,
    this.borderColor,
    this.borderItem,
    this.accentItem,
    this.badgeItem,
    this.frameItem,
    this.themeItem,
  });

  final String name;
  final String nickname;
  final String bio;
  final String favoritePlatform;
  final String favoriteGenre;

  /// Caminhos locais das imagens (dentro da pasta do app).
  final String? photoPath;
  final String? bannerPath;

  /// Cor da borda da foto (ARGB). Nulo = cor padrão do tema.
  final int? borderColor;

  /// Personalizações equipadas (ids da loja). Nulo = nenhuma.
  final String? borderItem;
  final String? accentItem;
  final String? badgeItem;
  final String? frameItem;
  final String? themeItem;

  String get displayName => name.isNotEmpty ? name : 'Jogador';

  String get initials {
    final parts = displayName.trim().split(RegExp(r'\s+'));
    // firstChar não quebra letras acentuadas nem emojis (ex.: "Élvis", "🎮").
    final first = firstChar(parts.first);
    final last = parts.length > 1 ? firstChar(parts.last) : '';
    return (first + last).toUpperCase();
  }

  UserProfile copyWith({
    String? name,
    String? nickname,
    String? bio,
    String? favoritePlatform,
    String? favoriteGenre,
    String? photoPath,
    bool clearPhoto = false,
    String? bannerPath,
    bool clearBanner = false,
    int? borderColor,
    bool clearBorderColor = false,
  }) {
    return UserProfile(
      name: name ?? this.name,
      nickname: nickname ?? this.nickname,
      bio: bio ?? this.bio,
      favoritePlatform: favoritePlatform ?? this.favoritePlatform,
      favoriteGenre: favoriteGenre ?? this.favoriteGenre,
      photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
      bannerPath: clearBanner ? null : (bannerPath ?? this.bannerPath),
      borderColor: clearBorderColor ? null : (borderColor ?? this.borderColor),
      borderItem: borderItem,
      accentItem: accentItem,
      badgeItem: badgeItem,
      frameItem: frameItem,
      themeItem: themeItem,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'nickname': nickname,
    'bio': bio,
    'favoritePlatform': favoritePlatform,
    'favoriteGenre': favoriteGenre,
    'photoPath': photoPath,
    'bannerPath': bannerPath,
    'borderColor': borderColor,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    name: json['name'] as String? ?? '',
    nickname: json['nickname'] as String? ?? '',
    bio: json['bio'] as String? ?? '',
    favoritePlatform: json['favoritePlatform'] as String? ?? '',
    favoriteGenre: json['favoriteGenre'] as String? ?? '',
    photoPath: json['photoPath'] as String?,
    bannerPath: json['bannerPath'] as String?,
    borderColor: json['borderColor'] as int?,
  );
}
