import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'image_source.dart';
import 'profile_avatar.dart';

/// Proporção do banner (largura : altura).
const kBannerAspectRatio = 3.0;

/// Banner de fundo com a foto de perfil sobreposta na parte de baixo.
class ProfileHeader extends StatelessWidget {
  const ProfileHeader({
    super.key,
    required this.initials,
    this.photoPath,
    this.bannerPath,
    this.borderColor,
    this.avatarSize = 128,
    this.onTapBanner,
    this.onTapAvatar,
  });

  final String initials;
  final String? photoPath;
  final String? bannerPath;
  final Color? borderColor;
  final double avatarSize;
  final VoidCallback? onTapBanner;
  final VoidCallback? onTapAvatar;

  @override
  Widget build(BuildContext context) {
    final banner = imageFromPath(bannerPath);
    final hasBanner = banner != null;
    final editable = onTapBanner != null || onTapAvatar != null;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        // Banner + espaço para metade do avatar.
        Padding(
          padding: EdgeInsets.only(bottom: avatarSize / 2),
          child: GestureDetector(
            onTap: onTapBanner,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radius),
              child: AspectRatio(
                aspectRatio: kBannerAspectRatio,
                child: hasBanner
                    ? Image(image: banner, fit: BoxFit.cover)
                    : const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [AppColors.accent, Color(0xFFFF6A3D)],
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
        if (onTapBanner != null)
          Positioned(
            top: 10,
            right: 10,
            child: _EditBadge(icon: Icons.image, onTap: onTapBanner!),
          ),
        Positioned(
          bottom: 0,
          child: GestureDetector(
            onTap: onTapAvatar,
            child: Stack(
              children: [
                ProfileAvatar(
                  initials: initials,
                  photoPath: photoPath,
                  borderColor: borderColor,
                  size: avatarSize,
                ),
                if (editable && onTapAvatar != null)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: _EditBadge(
                        icon: Icons.photo_camera, onTap: onTapAvatar!),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EditBadge extends StatelessWidget {
  const _EditBadge({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      );
}
