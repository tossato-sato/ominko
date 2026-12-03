import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/friends_repository.dart';
import '../models/game.dart';
import '../state/friends_store.dart';
import '../theme/app_theme.dart';
import '../widgets/game_card.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/profile_header.dart';
import 'chat_screen.dart';
import 'friends_screen.dart';
import 'game_list_screen.dart' show homeSections;

/// Perfil de outra pessoa. Os jogos aparecem só para amigos.
class FriendProfileScreen extends StatefulWidget {
  const FriendProfileScreen({super.key, required this.person});
  final PublicProfile person;

  @override
  State<FriendProfileScreen> createState() => _FriendProfileScreenState();
}

class _FriendProfileScreenState extends State<FriendProfileScreen> {
  Future<List<Game>>? _games;
  FriendState? _loadedFor;

  /// Vindo do feed/notificações chega só um resumo (sem banner, bio,
  /// favoritos, moldura). Mostra o resumo e troca pelo perfil completo.
  late PublicProfile _person = widget.person;

  @override
  void initState() {
    super.initState();
    _loadFullProfile();
  }

  Future<void> _loadFullProfile() async {
    try {
      final full = await context.read<FriendsStore>().repo?.profile(
        widget.person.id,
      );
      if (full != null && mounted) setState(() => _person = full);
    } catch (e) {
      debugPrint('Falha ao carregar o perfil completo: $e');
    }
  }

  void _loadGamesIfFriends(FriendState state) {
    if (state == _loadedFor) return;
    _loadedFor = state;
    _games = state == FriendState.friends
        ? context.read<FriendsStore>().repo!.games(widget.person.id)
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final profile = _person.profile;
    final state = context.watch<FriendsStore>().stateOf(widget.person.id);
    _loadGamesIfFriends(state);

    return Scaffold(
      appBar: AppBar(title: Text('@${profile.nickname}')),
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
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              FriendActionButton(person: widget.person, state: state),
              if (state == FriendState.friends)
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ChatScreen(person: _person),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Mensagem'),
                ),
            ],
          ),
          if (profile.favoritePlatform.isNotEmpty ||
              profile.favoriteGenre.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (profile.favoritePlatform.isNotEmpty)
                  _Chip(
                    Icons.sports_esports_outlined,
                    profile.favoritePlatform,
                  ),
                if (profile.favoriteGenre.isNotEmpty)
                  _Chip(Icons.category_outlined, profile.favoriteGenre),
              ],
            ),
          ],
          const SizedBox(height: 28),
          if (state != FriendState.friends)
            _Locked(state: state)
          else
            FutureBuilder<List<Game>>(
              future: _games,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (snap.hasError) {
                  return Text(
                    'Não foi possível carregar os jogos.',
                    style: TextStyle(color: p.textMuted),
                  );
                }
                return _FriendGames(games: snap.data!);
              },
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: p.surface,
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: p.textMuted),
          const SizedBox(width: 6),
          Text(text, style: TextStyle(color: p.text)),
        ],
      ),
    );
  }
}

/// Aviso no lugar dos jogos quando ainda não são amigos.
class _Locked extends StatelessWidget {
  const _Locked({required this.state});
  final FriendState state;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final text = switch (state) {
      FriendState.outgoing =>
        'Pedido enviado. Quando aceitarem, você verá os jogos aqui.',
      FriendState.incoming =>
        'Aceite o pedido para vocês verem os jogos um do outro.',
      _ => 'Os jogos aparecem para amigos.',
    };
    return Column(
      children: [
        Icon(Icons.lock_outline, size: 32, color: p.textMuted),
        const SizedBox(height: 8),
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(color: p.textMuted, height: 1.4),
        ),
      ],
    );
  }
}

/// Jogos do amigo, por status, em grade de 2 colunas (só leitura).
class _FriendGames extends StatelessWidget {
  const _FriendGames({required this.games});
  final List<Game> games;

  static const _gap = 14.0;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    if (games.isEmpty) {
      return Text(
        'Nenhum jogo cadastrado ainda.',
        textAlign: TextAlign.center,
        style: TextStyle(color: p.textMuted),
      );
    }
    int count(GameStatus s) => games.where((g) => g.status == s).length;

    return LayoutBuilder(
      builder: (context, c) {
        final cardWidth = (c.maxWidth - _gap) / 2;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${games.length} jogos · ${count(GameStatus.playing)} jogando · '
              '${count(GameStatus.finished)} zerados',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textMuted),
            ),
            const SizedBox(height: 20),
            for (final status in homeSections)
              if (count(status) > 0) ...[
                // Mesmo visual da tela inicial: barrinha na cor do status.
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 20,
                        decoration: BoxDecoration(
                          color: statusColor(status),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        status.label,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: statusColor(status),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${count(status)}',
                        style: TextStyle(fontSize: 16, color: p.textMuted),
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: _gap,
                  runSpacing: 20,
                  children: [
                    for (final g in games.where((g) => g.status == status))
                      SizedBox(
                        width: cardWidth,
                        child: GameCard(game: g, readOnly: true),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
          ],
        );
      },
    );
  }
}
