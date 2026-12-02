import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../state/profile_store.dart';
import '../theme/app_theme.dart';
import '../widgets/image_tools.dart';
import '../widgets/profile_header.dart';

/// Edição do perfil: banner, foto (com recorte), cor da borda e informações.
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

/// Estado local de uma imagem durante a edição (ainda não salva).
class _ImageDraft {
  _ImageDraft(this.original);
  final String? original;
  String? newPath;
  bool removed = false;

  String? get preview => newPath ?? (removed ? null : original);

  ImageChange get change => newPath != null
      ? ImageChange.replace(newPath!)
      : removed
          ? const ImageChange.remove()
          : const ImageChange.keep();

  void set(String path) {
    newPath = path;
    removed = false;
  }

  void remove() {
    newPath = null;
    removed = true;
  }
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _original = context.read<ProfileStore>().profile;
  late final _name = TextEditingController(text: _original.name);
  late final _nickname = TextEditingController(text: _original.nickname);
  late final _bio = TextEditingController(text: _original.bio);
  late final _platform =
      TextEditingController(text: _original.favoritePlatform);
  late final _genre = TextEditingController(text: _original.favoriteGenre);

  late final _photo = _ImageDraft(_original.photoPath);
  late final _banner = _ImageDraft(_original.bannerPath);
  late int? _borderColor = _original.borderColor;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _nickname, _bio, _platform, _genre]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<String?> Function() action, _ImageDraft draft) async {
    try {
      final path = await action();
      if (path != null && mounted) setState(() => draft.set(path));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível abrir a imagem: $e')),
      );
    }
  }

  void _showImageOptions(_ImageDraft draft, CropKind kind) {
    final isAvatar = kind == CropKind.avatar;
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) {
        Widget option(IconData icon, String text, VoidCallback onTap) =>
            ListTile(
              leading: Icon(icon, color: AppColors.accent),
              title: Text(text),
              onTap: () {
                Navigator.pop(sheet);
                onTap();
              },
            );

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                option(Icons.photo_library, 'Escolher da galeria', () {
                  _run(() => pickAndCrop(context, ImageSource.gallery, kind),
                      draft);
                }),
                option(Icons.folder_open, 'Procurar nos arquivos', () {
                  _run(() => pickFileAndCrop(context, kind), draft);
                }),
                option(Icons.photo_camera, 'Tirar foto', () {
                  _run(() => pickAndCrop(context, ImageSource.camera, kind),
                      draft);
                }),
                if (draft.preview != null) ...[
                  option(Icons.crop, 'Ajustar enquadramento', () {
                    _run(() => cropImage(context, draft.preview!, kind), draft);
                  }),
                  option(
                    Icons.delete_outline,
                    isAvatar ? 'Remover foto' : 'Remover banner',
                    () => setState(draft.remove),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    await context.read<ProfileStore>().save(
          _original.copyWith(
            name: _name.text.trim(),
            nickname: _nickname.text.trim().replaceFirst(RegExp('^@'), ''),
            bio: _bio.text.trim(),
            favoritePlatform: _platform.text.trim(),
            favoriteGenre: _genre.text.trim(),
            borderColor: _borderColor,
            clearBorderColor: _borderColor == null,
          ),
          photo: _photo.change,
          banner: _banner.change,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final initials = _name.text.trim().isEmpty
        ? '?'
        : _original.copyWith(name: _name.text).initials;

    return Scaffold(
      appBar: AppBar(title: const Text('Editar perfil')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            ProfileHeader(
              initials: initials,
              photoPath: _photo.preview,
              bannerPath: _banner.preview,
              borderColor: _borderColor == null ? null : Color(_borderColor!),
              onTapAvatar: () => _showImageOptions(_photo, CropKind.avatar),
              onTapBanner: () => _showImageOptions(_banner, CropKind.banner),
            ),
            const SizedBox(height: 8),
            Text(
              'Toque na foto ou no banner para alterar',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textMuted),
            ),
            const SizedBox(height: 20),
            _SectionLabel('Cor da borda'),
            _BorderColorPicker(
              selected: _borderColor,
              onChanged: (c) => setState(() => _borderColor = c),
            ),
            const SizedBox(height: 20),
            _SectionLabel('Informações'),
            _Field(
              controller: _name,
              label: 'Nome',
              onChanged: (_) => setState(() {}),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Informe seu nome' : null,
            ),
            _Field(controller: _nickname, label: 'Apelido', prefix: '@'),
            _Field(controller: _bio, label: 'Sobre você', maxLines: 3),
            _Field(controller: _platform, label: 'Plataforma favorita'),
            _Field(controller: _genre, label: 'Gênero favorito'),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Salvar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppPalette.of(context).text,
          ),
        ),
      );
}

/// Fileira de bolinhas coloridas. A primeira ("auto") segue o tema.
class _BorderColorPicker extends StatelessWidget {
  const _BorderColorPicker({required this.selected, required this.onChanged});
  final int? selected;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    Widget dot({required int? value, required Color color, Widget? child}) {
      final isSelected = selected == value;
      return GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? AppColors.accent : Colors.transparent,
              width: 3,
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: p.border),
            ),
            alignment: Alignment.center,
            child: child,
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            dot(
              value: null,
              color: p.surface,
              child: Icon(Icons.auto_awesome, size: 16, color: p.textMuted),
            ),
            for (final c in AppColors.borderOptions)
              dot(value: c.toARGB32(), color: c),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.prefix,
    this.maxLines = 1,
    this.validator,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? prefix;
  final int maxLines;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: controller,
          maxLines: maxLines,
          validator: validator,
          onChanged: onChanged,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: label, prefixText: prefix),
        ),
      );
}
