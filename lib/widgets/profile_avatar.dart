import 'package:material_ui/material_ui.dart';

import '../models/shop.dart';
import '../theme/app_theme.dart';
import 'image_source.dart';

/// Avatar redondo com borda colorida. Mostra a foto, ou as iniciais.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.initials,
    this.photoPath,
    this.borderColor,
    this.borderItem,
    this.size = 120,
  });

  final String initials;
  final String? photoPath;

  /// Nulo = cor de superfície do tema (branco no claro, cinza no escuro).
  final Color? borderColor;

  /// Borda especial da loja (degradê). Tem prioridade sobre [borderColor].
  final String? borderItem;
  final double size;

  @override
  Widget build(BuildContext context) {
    final image = imageFromPath(photoPath);
    final hasPhoto = image != null;
    final gradient = ShopVisuals.border(borderItem);
    final ring = size * 0.05;

    final inner = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppPalette.of(context).accent,
        image: hasPhoto
            ? DecorationImage(image: image, fit: BoxFit.cover)
            : null,
      ),
      alignment: Alignment.center,
      child: hasPhoto
          ? null
          : Text(
              initials.isEmpty ? '?' : initials,
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.36,
                fontWeight: FontWeight.w700,
              ),
            ),
    );

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ring),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: gradient == null
            ? (borderColor ?? AppPalette.of(context).surface)
            : null,
        gradient: gradient == null
            ? null
            : SweepGradient(colors: [...gradient, gradient.first]),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: inner,
    );
  }
}

/// Selo equipado: pílula com ícone e nome, na cor do selo.
class ProfileBadge extends StatelessWidget {
  const ProfileBadge({super.key, required this.itemId});
  final String? itemId;

  @override
  Widget build(BuildContext context) {
    final style = ShopVisuals.badge(itemId);
    if (style == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: ShapeDecoration(
        color: style.color.withValues(alpha: 0.16),
        shape: StadiumBorder(
          side: BorderSide(color: style.color.withValues(alpha: 0.6)),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 16, color: style.color),
          const SizedBox(width: 6),
          // Flexible: em espaços estreitos (ex.: card da loja) quebra a
          // linha em vez de estourar.
          Flexible(
            child: Text(
              style.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: style.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
