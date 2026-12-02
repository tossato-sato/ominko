import 'package:file_selector/file_selector.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Tipo de recorte: foto de perfil (quadrada/círculo) ou banner (3:1).
enum CropKind { avatar, banner }

/// Escolhe uma imagem e abre o editor de recorte.
/// Devolve o caminho do arquivo recortado, ou null se o usuário cancelou.
Future<String?> pickAndCrop(
  BuildContext context,
  ImageSource source,
  CropKind kind,
) async {
  final file = await ImagePicker().pickImage(source: source);
  if (file == null || !context.mounted) return null;
  return cropImage(context, file.path, kind);
}

/// Tipos de imagem aceitos ao procurar nos arquivos.
const _imageTypes = XTypeGroup(
  label: 'Imagens',
  extensions: ['jpg', 'jpeg', 'jfif', 'png', 'webp', 'gif', 'bmp', 'heic'],
  mimeTypes: ['image/*'],
);

/// Abre o gerenciador de arquivos do sistema (mostra Downloads, etc.)
/// e depois o editor de recorte.
Future<String?> pickFileAndCrop(BuildContext context, CropKind kind) async {
  final file = await openFile(acceptedTypeGroups: const [_imageTypes]);
  if (file == null || !context.mounted) return null;
  return cropImage(context, file.path, kind);
}

/// Abre o editor de recorte (zoom, mover, girar) para uma imagem existente.
Future<String?> cropImage(
  BuildContext context,
  String path,
  CropKind kind,
) async {
  final p = AppPalette.of(context);
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final isAvatar = kind == CropKind.avatar;

  final cropped = await ImageCropper().cropImage(
    sourcePath: path,
    aspectRatio: isAvatar
        ? const CropAspectRatio(ratioX: 1, ratioY: 1)
        : const CropAspectRatio(ratioX: 3, ratioY: 1),
    maxWidth: isAvatar ? 800 : 1500,
    maxHeight: isAvatar ? 800 : 500,
    compressQuality: 88,
    uiSettings: [
      AndroidUiSettings(
        toolbarTitle: isAvatar ? 'Ajustar foto' : 'Ajustar banner',
        toolbarColor: p.background,
        toolbarWidgetColor: p.text,
        statusBarLight: !isDark,
        navBarLight: !isDark,
        backgroundColor: Colors.black,
        activeControlsWidgetColor: AppColors.accent,
        cropStyle: isAvatar ? CropStyle.circle : CropStyle.rectangle,
        lockAspectRatio: true,
        hideBottomControls: false,
      ),
      IOSUiSettings(
        title: isAvatar ? 'Ajustar foto' : 'Ajustar banner',
        cropStyle: isAvatar ? CropStyle.circle : CropStyle.rectangle,
        aspectRatioLockEnabled: true,
        resetAspectRatioEnabled: false,
      ),
    ],
  );
  return cropped?.path;
}
