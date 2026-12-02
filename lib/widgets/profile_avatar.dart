import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Avatar redondo com borda colorida. Mostra a foto, ou as iniciais.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.initials,
    this.photoPath,
    this.borderColor,
    this.size = 120,
  });

  final String initials;
  final String? photoPath;

  /// Nulo = cor de superfície do tema (branco no claro, cinza no escuro).
  final Color? borderColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = photoPath != null && File(photoPath!).existsSync();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.accent,
        border: Border.all(
          color: borderColor ?? AppPalette.of(context).surface,
          width: size * 0.05,
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x22000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
        image: hasPhoto
            ? DecorationImage(
                image: FileImage(File(photoPath!)),
                fit: BoxFit.cover,
              )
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
  }
}
