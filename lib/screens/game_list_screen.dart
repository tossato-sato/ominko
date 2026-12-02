import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../state/game_store.dart';
import '../state/profile_store.dart';
import '../widgets/profile_avatar.dart';
import 'game_form_screen.dart';
import 'profile_screen.dart';

class GameListScreen extends StatelessWidget {
  const GameListScreen({super.key});

  void _openForm(BuildContext context, [Game? game]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GameFormScreen(game: game)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<GameStore>();
    final profile = context.watch<ProfileStore>().profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meu Backlog'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              ),
              child: ProfileAvatar(
                initials: profile.initials,
                photoPath: profile.photoPath,
                borderColor: profile.borderColor == null
                    ? null
                    : Color(profile.borderColor!),
                size: 40,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                _FilterChip(label: 'Todos', selected: store.filter == null,
                    onTap: () => store.setFilter(null)),
                for (final s in GameStatus.values)
                  _FilterChip(label: s.label, selected: store.filter == s,
                      onTap: () => store.setFilter(s)),
              ],
            ),
          ),
          Expanded(
            child: store.loading
                ? const Center(child: CircularProgressIndicator())
                : store.games.isEmpty
                    ? const Center(child: Text('Nenhum jogo por aqui ainda.'))
                    : ListView.builder(
                        itemCount: store.games.length,
                        itemBuilder: (context, i) {
                          final game = store.games[i];
                          return Dismissible(
                            key: ValueKey(game.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: Colors.red,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 16),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            onDismissed: (_) => store.remove(game.id),
                            child: ListTile(
                              leading: const Icon(Icons.videogame_asset),
                              title: Text(game.title),
                              subtitle: Text([
                                if (game.platform.isNotEmpty) game.platform,
                                game.status.label,
                              ].join(' • ')),
                              trailing: game.rating == null
                                  ? null
                                  : Text('★' * game.rating!),
                              onTap: () => _openForm(context, game),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(context),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: FilterChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
      );
}
