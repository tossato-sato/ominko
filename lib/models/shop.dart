import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Tipos de personalização da loja.
enum ItemKind {
  border('Bordas da foto', 'border_item'),
  theme('Temas', 'theme_item'),
  accent('Cor do app', 'accent_item'),
  badge('Selos', 'badge_item'),
  frame('Molduras do banner', 'frame_item');

  const ItemKind(this.label, this.column);
  final String label;

  /// Coluna do perfil onde o item equipado fica salvo.
  final String column;
}

/// Item da loja (preço e nome vêm do servidor).
class ShopItem {
  const ShopItem({
    required this.id,
    required this.kind,
    required this.name,
    required this.price,
  });

  final String id;
  final ItemKind kind;
  final String name;
  final int price;
}

/// Selo exibido no perfil.
class BadgeStyle {
  const BadgeStyle(this.icon, this.color, this.label);
  final IconData icon;
  final Color color;
  final String label;
}

/// Moldura do banner.
class FrameStyle {
  const FrameStyle(this.colors, {this.glow = false});
  final List<Color> colors;
  final bool glow;
}

/// Aparência de cada item. O id é o mesmo da tabela `shop_items`.
/// Itens desconhecidos (ex.: criados depois no servidor) são ignorados.
class ShopVisuals {
  static const _borders = <String, List<Color>>{
    'border_sunset': [Color(0xFFFF7A00), Color(0xFFFF4FA3)],
    'border_ocean': [Color(0xFF00B8D9), Color(0xFF2962FF)],
    'border_aurora': [Color(0xFF2ECC40), Color(0xFF00B8D9), Color(0xFF9C27B0)],
    'border_gold': [Color(0xFFFFE082), Color(0xFFFFB300), Color(0xFFFFF3C4)],
    'border_rainbow': [
      Color(0xFFE60023),
      Color(0xFFFF7A00),
      Color(0xFFFFC400),
      Color(0xFF2ECC40),
      Color(0xFF2962FF),
      Color(0xFF9C27B0),
    ],
  };

  static const _accents = <String, Color>{
    'accent_blue': Color(0xFF2962FF),
    'accent_green': Color(0xFF1E9E3A),
    'accent_purple': Color(0xFF8E24AA),
    'accent_orange': Color(0xFFF26B00),
    'accent_teal': Color(0xFF2A9D8F),
  };

  static const _badges = <String, BadgeStyle>{
    'badge_cockatiel': BadgeStyle(
      Icons.flutter_dash,
      Color(0xFFFFB300),
      'Calopsita',
    ),
    'badge_controller': BadgeStyle(
      Icons.sports_esports,
      Color(0xFF2962FF),
      'Gamer raiz',
    ),
    'badge_trophy': BadgeStyle(
      Icons.emoji_events,
      Color(0xFFFFA000),
      'Caçador de troféus',
    ),
    'badge_star': BadgeStyle(Icons.star_rounded, Color(0xFFFFC400), 'Estrela'),
    'badge_fire': BadgeStyle(
      Icons.local_fire_department,
      Color(0xFFFF5722),
      'Em chamas',
    ),
  };

  static const _frames = <String, FrameStyle>{
    'frame_neon': FrameStyle([
      Color(0xFFFF4FA3),
      Color(0xFF00E5FF),
    ], glow: true),
    'frame_ice': FrameStyle([
      Color(0xFFE0F7FA),
      Color(0xFF80DEEA),
      Color(0xFFB3E5FC),
    ]),
    'frame_gold': FrameStyle([
      Color(0xFFFFE082),
      Color(0xFFFFB300),
      Color(0xFFFFF3C4),
    ]),
  };

  // Molduras das capas de cada tema.
  static const _psCover = CoverStyle(
    radius: 10,
    borderWidth: 2,
    borderColors: [Color(0xFF5DB2FF), Color(0xFF0050A8)],
  );
  static const _xboxCover = CoverStyle(
    radius: 4,
    borderWidth: 2.5,
    borderColors: [Color(0xFF52D25A), Color(0xFF0B5E0B)],
  );
  static const _aeroCover = CoverStyle(
    radius: 22,
    borderWidth: 3,
    borderColors: [Color(0xFFFFFFFF), Color(0xFF9BE7FF), Color(0xFFB8F5C8)],
    gloss: true,
  );
  static const _n64Cover = CoverStyle(
    radius: 4,
    borderWidth: 4,
    borderColors: [
      Color(0xFFE4002B),
      Color(0xFFF2B705),
      Color(0xFF009A57),
      Color(0xFF1E4FC1),
    ],
  );

  /// Temas completos. O padrão (cinza + vermelho) é "sem tema equipado".
  static const _themes = <String, AppThemeStyle>{
    'theme_playstation': AppThemeStyle(
      light: AppPalette(
        background: Color(0xFFE6ECF5),
        surface: Colors.white,
        text: Color(0xFF14213A),
        textMuted: Color(0xFF6B7A93),
        border: Color(0xFFC9D4E5),
        accent: Color(0xFF0070D1),
        backgroundGradient: [Color(0xFFEBF0F8), Color(0xFFE3EAF5)],
        cardRadius: 12,
        cover: _psCover,
      ),
      dark: AppPalette(
        background: Color(0xFF0A1630),
        surface: Color(0xFF132649),
        text: Color(0xFFEAF1FB),
        textMuted: Color(0xFF8FA3C0),
        border: Color(0xFF24406B),
        accent: Color(0xFF1F8BFF),
        backgroundGradient: [Color(0xFF0A1630), Color(0xFF0B1C3C)],
        cardRadius: 12,
        cover: _psCover,
      ),
    ),
    'theme_xbox': AppThemeStyle(
      light: AppPalette(
        background: Color(0xFFE9EDE9),
        surface: Colors.white,
        text: Color(0xFF1A1F1A),
        textMuted: Color(0xFF6F786F),
        border: Color(0xFFCDD5CD),
        accent: Color(0xFF107C10),
        backgroundGradient: [Color(0xFFEDF1ED), Color(0xFFE5ECE5)],
        cardRadius: 6,
        cover: _xboxCover,
      ),
      dark: AppPalette(
        background: Color(0xFF101210),
        surface: Color(0xFF1D211D),
        text: Color(0xFFEEF2EE),
        textMuted: Color(0xFF98A298),
        border: Color(0xFF323832),
        accent: Color(0xFF2EA043),
        backgroundGradient: [Color(0xFF101210), Color(0xFF101910)],
        cardRadius: 6,
        cover: _xboxCover,
      ),
    ),
    'theme_aero': AppThemeStyle(
      light: AppPalette(
        background: Color(0xFFD8F0FA),
        surface: Color(0xFFF6FCFF),
        text: Color(0xFF0E3550),
        textMuted: Color(0xFF5A86A2),
        border: Color(0xFFAFDAEE),
        accent: Color(0xFF1593D6),
        backgroundGradient: [
          Color(0xFFD3EEFC),
          Color(0xFFE0F3FC),
          Color(0xFFDAF2E8),
        ],
        cardRadius: 22,
        cover: _aeroCover,
      ),
      dark: AppPalette(
        background: Color(0xFF072536),
        surface: Color(0xFF0E3A52),
        text: Color(0xFFE4F6FF),
        textMuted: Color(0xFF8ABAD4),
        border: Color(0xFF1C5574),
        accent: Color(0xFF2FB36B),
        backgroundGradient: [
          Color(0xFF0A2C42),
          Color(0xFF072536),
          Color(0xFF092B34),
        ],
        cardRadius: 22,
        cover: _aeroCover,
      ),
    ),
    'theme_n64': AppThemeStyle(
      light: AppPalette(
        background: Color(0xFFE2E2E6),
        surface: Color(0xFFF6F6F8),
        text: Color(0xFF26262B),
        textMuted: Color(0xFF7A7A84),
        border: Color(0xFFC8C8D0),
        accent: Color(0xFF009A57),
        backgroundGradient: [Color(0xFFE5E5E9), Color(0xFFDEDEE3)],
        cardRadius: 6,
        cover: _n64Cover,
      ),
      dark: AppPalette(
        background: Color(0xFF1C1C21),
        surface: Color(0xFF2A2A31),
        text: Color(0xFFEDEDF0),
        textMuted: Color(0xFFA0A0AA),
        border: Color(0xFF42424C),
        accent: Color(0xFF1E9E5A),
        backgroundGradient: [Color(0xFF1F1F25), Color(0xFF1B1B20)],
        cardRadius: 6,
        cover: _n64Cover,
      ),
    ),
  };

  static AppThemeStyle? theme(String? id) => _themes[id];
  static List<Color>? border(String? id) => _borders[id];
  static Color? accent(String? id) => _accents[id];
  static BadgeStyle? badge(String? id) => _badges[id];
  static FrameStyle? frame(String? id) => _frames[id];
}
