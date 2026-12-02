import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../state/game_store.dart';
import '../state/profile_store.dart';
import '../state/settings_store.dart';
import '../theme/app_theme.dart';
import '../widgets/profile_header.dart';
import 'profile_edit_screen.dart';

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
      appBar: AppBar(title: const Text('Perfil')),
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
              style: TextStyle(fontSize: 16, color: p.textMuted),
            ),
          if (profile.bio.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              profile.bio,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: p.text),
            ),
          ],
          const SizedBox(height: 20),
          Center(
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileEditScreen()),
              ),
              icon: const Icon(Icons.edit),
              label: const Text('Editar perfil'),
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              _StatTile(label: 'Jogos', value: games.length),
              const SizedBox(width: 12),
              _StatTile(label: 'Jogando', value: count(GameStatus.playing)),
              const SizedBox(width: 12),
              _StatTile(label: 'Zerados', value: count(GameStatus.finished)),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.sports_esports,
                  label: 'Plataforma favorita',
                  value: profile.favoritePlatform,
                ),
                const Divider(height: 1, indent: 56),
                _InfoRow(
                  icon: Icons.category,
                  label: 'Gênero favorito',
                  value: profile.favoriteGenre,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _ThemeCard(),
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final settings = context.watch<SettingsStore>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.palette, color: AppColors.accent),
                const SizedBox(width: 16),
                Text('Tema',
                    style: TextStyle(fontSize: 16, color: p.text)),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode),
                    label: Text('Claro'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode),
                    label: Text('Escuro'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.phone_android),
                    label: Text('Sistema'),
                  ),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (s) => settings.setThemeMode(s.first),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Column(
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 2),
                Text(label,
                    style: TextStyle(color: AppPalette.of(context).textMuted)),
              ],
            ),
          ),
        ),
      );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return ListTile(
      leading: Icon(icon, color: AppColors.accent),
      title: Text(label, style: TextStyle(fontSize: 13, color: p.textMuted)),
      subtitle: Text(
        value.isEmpty ? 'Não informado' : value,
        style: TextStyle(fontSize: 16, color: p.text),
      ),
    );
  }
}
