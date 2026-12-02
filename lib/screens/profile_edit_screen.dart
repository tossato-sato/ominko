import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/profile_repository.dart';
import '../state/auth_store.dart';
import '../state/profile_store.dart';
import '../utils/username.dart';
import '../theme/app_theme.dart';
import '../widgets/form_fields.dart';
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
  late final _platform = TextEditingController(
    text: _original.favoritePlatform,
  );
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

  Future<void> _run(
    Future<String?> Function() action,
    _ImageDraft draft,
  ) async {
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
              leading: Icon(icon, color: AppPalette.of(context).accent),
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
                  _run(
                    () => pickAndCrop(context, ImageSource.gallery, kind),
                    draft,
                  );
                }),
                option(Icons.folder_open, 'Procurar nos arquivos', () {
                  _run(() => pickFileAndCrop(context, kind), draft);
                }),
                option(Icons.photo_camera, 'Tirar foto', () {
                  _run(
                    () => pickAndCrop(context, ImageSource.camera, kind),
                    draft,
                  );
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
    try {
      await context.read<ProfileStore>().save(
        _original.copyWith(
          name: _name.text.trim(),
          nickname: cleanUsername(_nickname.text),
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
    } on UsernameTakenException {
      _showError('Esse @apelido já está em uso. Escolha outro.');
    } catch (_) {
      _showError('Não foi possível salvar. Verifique sua internet.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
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
              borderItem: _original.borderItem,
              frameItem: _original.frameItem,
              onTapAvatar: () => _showImageOptions(_photo, CropKind.avatar),
              onTapBanner: () => _showImageOptions(_banner, CropKind.banner),
            ),
            const SizedBox(height: 28),
            const FormSectionTitle('Aparência'),
            LabeledField(
              label: 'Cor da borda',
              child: _BorderColorPicker(
                selected: _borderColor,
                onChanged: (c) => setState(() => _borderColor = c),
              ),
            ),
            const SizedBox(height: 8),
            const FormSectionTitle('Informações'),
            LabeledTextField(
              label: 'Nome',
              controller: _name,
              hint: 'Como você quer ser chamado',
              capitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Informe seu nome' : null,
            ),
            LabeledTextField(
              label: 'Apelido',
              controller: _nickname,
              prefix: '@',
              hint: 'seu_apelido',
              capitalization: TextCapitalization.none,
              // Na nuvem o @apelido é obrigatório e único (usado por amigos).
              validator: context.read<AuthStore>().cloudEnabled
                  ? validateUsername
                  : null,
            ),
            LabeledTextField(
              label: 'Sobre você',
              controller: _bio,
              hint: 'Uma frase sobre você como jogador',
              maxLines: 3,
            ),
            LabeledTextField(
              label: 'Plataforma favorita',
              controller: _platform,
              hint: 'Ex.: PC, Nintendo Switch',
            ),
            LabeledTextField(
              label: 'Gênero favorito',
              controller: _genre,
              hint: 'Ex.: RPG, Soulslike',
            ),
            const SizedBox(height: 8),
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
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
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

/// Fileira de bolinhas coloridas (arrasta para o lado).
/// A primeira ("auto") segue o tema.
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
          width: 46,
          height: 46,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? p.text : Colors.transparent,
              width: 2,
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

    final items = [
      dot(
        value: null,
        color: p.surface,
        child: Icon(Icons.auto_awesome, size: 16, color: p.textMuted),
      ),
      for (final c in AppColors.borderOptions)
        dot(value: c.toARGB32(), color: c),
    ];

    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, i) => items[i],
      ),
    );
  }
}
