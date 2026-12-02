import 'package:material_ui/material_ui.dart';

/// Tipos de personalização da loja.
enum ItemKind {
  border('Bordas da foto', 'border_item'),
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

  static List<Color>? border(String? id) => _borders[id];
  static Color? accent(String? id) => _accents[id];
  static BadgeStyle? badge(String? id) => _badges[id];
  static FrameStyle? frame(String? id) => _frames[id];
}
