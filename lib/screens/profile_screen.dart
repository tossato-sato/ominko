import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../state/auth_store.dart';
import '../state/game_store.dart';
import '../state/points_store.dart';
import '../state/profile_store.dart';
import '../state/settings_store.dart';
import '../theme/app_theme.dart';
import '../widgets/form_fields.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/profile_header.dart';
import 'profile_edit_screen.dart';
import 'shop_screen.dart';

/// Tela de perfil: banner, foto, nome, estatísticas, informações e tema.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final profile = context.watch<ProfileStore>().profile;
    final games = context.watch<GameStore>().allGames;

    int count(GameStatus s) => games.where((g) => g.status == s).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton.filledTonal(
              tooltip: 'Editar perfil',
              icon: const Icon(Icons.edit),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileEditScreen()),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          ProfileHeader(
            initials: profile.initials,
            photoPath: profile.photoPath,
            bannerPath: profile.bannerPath,
            borderColor: profile.borderColor == null
                ? null
                : Color(profile.borderColor!),
            borderItem: profile.borderItem,
            frameItem: profile.frameItem,
          ),
          const SizedBox(height: 12),
          Text(
            profile.displayName,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: p.text,
            ),
          ),
          if (profile.nickname.isNotEmpty)
            Text(
              '@${profile.nickname}',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: p.textMuted),
            ),
          if (profile.badgeItem != null) ...[
            const SizedBox(height: 10),
            Center(child: ProfileBadge(itemId: profile.badgeItem)),
          ],
          if (profile.bio.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              profile.bio,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, height: 1.4, color: p.text),
            ),
          ],
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _Stat(label: 'Jogos', value: games.length),
                    VerticalDivider(width: 1, color: p.border),
                    _Stat(label: 'Jogando', value: count(GameStatus.playing)),
                    VerticalDivider(width: 1, color: p.border),
                    _Stat(label: 'Zerados', value: count(GameStatus.finished)),
                  ],
                ),
              ),
            ),
          ),
          if (context.watch<PointsStore>().available &&
              context.watch<AuthStore>().isSignedIn) ...[
            const SizedBox(height: 12),
            PointsBalanceCard(
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const ShopScreen())),
            ),
          ],
          const SizedBox(height: 24),
          const FormSectionTitle('Favoritos'),
          Card(
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.sports_esports_outlined,
                  label: 'Plataforma',
                  value: profile.favoritePlatform,
                ),
                Divider(height: 1, indent: 56, color: p.border),
                _InfoRow(
                  icon: Icons.category_outlined,
                  label: 'Gênero',
                  value: profile.favoriteGenre,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const FormSectionTitle('Aparência'),
          const _ThemeSelector(),
          if (context.watch<AuthStore>().isSignedIn) ...[
            const SizedBox(height: 24),
            const FormSectionTitle('Conta'),
            const _AccountCard(),
          ],
        ],
      ),
    );
  }
}

/// E-mail da conta e botão de sair.
class _AccountCard extends StatelessWidget {
  const _AccountCard();

  Future<void> _confirmSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text(
          'Seu perfil continua salvo na nuvem. É só entrar de novo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final auth = context.read<AuthStore>();
    // Volta para a raiz antes de sair, para a tela de login aparecer limpa.
    Navigator.of(context).popUntil((route) => route.isFirst);
    await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final email = context.watch<AuthStore>().user?.email ?? '';

    return Card(
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.mail_outline, color: p.textMuted),
            title: Text(
              'E-mail',
              style: TextStyle(fontSize: 13, color: p.textMuted),
            ),
            subtitle: Text(
              email,
              style: TextStyle(fontSize: 16, color: p.text),
            ),
          ),
          Divider(height: 1, indent: 56, color: p.border),
          ListTile(
            leading: Icon(Icons.logout, color: AppPalette.of(context).accent),
            title: Text(
              'Sair da conta',
              style: TextStyle(
                color: AppPalette.of(context).accent,
                fontWeight: FontWeight.w600,
              ),
            ),
            onTap: () => _confirmSignOut(context),
          ),
        ],
      ),
    );
  }
}

/// Escolha de tema em pílulas (Claro / Escuro / Sistema).
class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final settings = context.watch<SettingsStore>();

    Widget option(ThemeMode mode, IconData icon, String label) {
      final selected = settings.themeMode == mode;
      return Expanded(
        child: GestureDetector(
          onTap: () => settings.setThemeMode(mode),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: ShapeDecoration(
              color: selected
                  ? AppPalette.of(context).accent
                  : Colors.transparent,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: selected ? Colors.white : p.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : p.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        color: p.surface,
        shape: const StadiumBorder(),
      ),
      child: Row(
        children: [
          option(ThemeMode.light, Icons.light_mode_outlined, 'Claro'),
          option(ThemeMode.dark, Icons.dark_mode_outlined, 'Escuro'),
          option(ThemeMode.system, Icons.phone_android, 'Sistema'),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: p.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 13, color: p.textMuted)),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return ListTile(
      leading: Icon(icon, color: p.textMuted),
      title: Text(label, style: TextStyle(fontSize: 13, color: p.textMuted)),
      subtitle: Text(
        value.isEmpty ? 'Não informado' : value,
        style: TextStyle(
          fontSize: 16,
          color: value.isEmpty ? p.textMuted : p.text,
        ),
      ),
    );
  }
}
