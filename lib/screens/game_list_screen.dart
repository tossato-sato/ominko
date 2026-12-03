import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../state/auth_store.dart';
import '../state/chat_store.dart';
import '../state/friends_store.dart';
import '../state/game_store.dart';
import '../state/notifications_store.dart';
import '../state/points_store.dart';
import '../state/profile_store.dart';
import '../theme/app_theme.dart';
import '../widgets/game_card.dart';
import '../widgets/profile_avatar.dart';
import 'activity_feed_screen.dart';
import 'friends_screen.dart';
import 'game_form_screen.dart';
import 'game_section_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';

/// Ordem das fileiras na tela inicial.
const homeSections = [
  GameStatus.playing,
  GameStatus.backlog,
  GameStatus.finished,
  GameStatus.dropped,
];

/// Tela inicial: uma fileira horizontal de jogos para cada status.
class GameListScreen extends StatelessWidget {
  const GameListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<GameStore>();
    final profile = context.watch<ProfileStore>().profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meu Backlog'),
        actions: [
          if (context.watch<AuthStore>().isSignedIn) ...[
            _AppBarButton(
              tooltip: 'Atividades de Amigos',
              icon: Icons.dynamic_feed_outlined,
              screen: const ActivityFeedScreen(),
            ),
            _AppBarButton(
              tooltip: 'Notificações',
              icon: Icons.notifications_none,
              count: context.watch<NotificationsStore>().unreadCount,
              screen: const NotificationsScreen(),
            ),
            _AppBarButton(
              tooltip: 'Amigos',
              icon: Icons.people_alt_outlined,
              // Pedidos de amizade esperando resposta + mensagens não lidas.
              count:
                  context.watch<FriendsStore>().pendingCount +
                  context.watch<ChatStore>().unreadTotal,
              screen: const FriendsScreen(),
            ),
          ],
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () {
                // Atualiza o saldo (pontos ganhos com os jogos de hoje).
                context.read<PointsStore>().refresh();
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
              child: ProfileAvatar(
                initials: profile.initials,
                photoPath: profile.photoPath,
                borderColor: profile.borderColor == null
                    ? null
                    : Color(profile.borderColor!),
                borderItem: profile.borderItem,
                size: 40,
              ),
            ),
          ),
        ],
      ),
      body: store.loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              // Puxar para baixo: sincroniza com a nuvem.
              onRefresh: store.sync,
              child: store.allGames.isEmpty
                  ? LayoutBuilder(
                      builder: (context, c) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: c.maxHeight,
                          child: const _EmptyState(),
                        ),
                      ),
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(top: 4, bottom: 96),
                      children: [
                        if (store.offline) const _OfflineBanner(),
                        for (final status in homeSections)
                          if (store.byStatus(status).isNotEmpty)
                            _GameRow(
                              status: status,
                              games: store.byStatus(status),
                            ),
                      ],
                    ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const GameFormScreen())),
        child: const Icon(Icons.add),
      ),
    );
  }
}

/// Uma fileira: título, contador, "Ver todos" e carrossel horizontal.
class _GameRow extends StatelessWidget {
  const _GameRow({required this.status, required this.games});
  final GameStatus status;
  final List<Game> games;

  static const _gap = 14.0;
  static const _sidePadding = 20.0;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    // Pôsteres: ~2 por tela, deixando o terceiro aparecer
    // na borda para indicar que dá para arrastar.
    final cardWidth = (MediaQuery.sizeOf(context).width * 0.44).clamp(
      150.0,
      240.0,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(_sidePadding, 0, 8, 8),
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
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${games.length}',
                  style: TextStyle(fontSize: 15, color: p.textMuted),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GameSectionScreen(status: status),
                    ),
                  ),
                  child: const Text('Ver todos'),
                ),
              ],
            ),
          ),
          SizedBox(
            height: GameCard.heightFor(cardWidth),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
              itemCount: games.length,
              separatorBuilder: (_, _) => const SizedBox(width: _gap),
              itemBuilder: (context, i) => SizedBox(
                width: cardWidth,
                child: GameCard(game: games[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Aviso discreto quando a sincronização falhou (sem internet).
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 16, color: p.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sem conexão. Suas mudanças estão salvas no aparelho e '
              'sobem quando a internet voltar.',
              style: TextStyle(fontSize: 12, color: p.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videogame_asset_outlined, size: 64, color: p.textMuted),
            const SizedBox(height: 12),
            Text(
              'Nenhum jogo por aqui ainda.',
              style: TextStyle(fontSize: 16, color: p.text),
            ),
            const SizedBox(height: 4),
            Text(
              'Toque no + para adicionar o primeiro.',
              style: TextStyle(color: p.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Botão redondo da barra do topo, com contador opcional.
class _AppBarButton extends StatelessWidget {
  const _AppBarButton({
    required this.tooltip,
    required this.icon,
    required this.screen,
    this.count = 0,
  });

  final String tooltip;
  final IconData icon;
  final Widget screen;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Badge(
        isLabelVisible: count > 0,
        label: Text(count > 9 ? '9+' : '$count'),
        backgroundColor: AppPalette.of(context).accent,
        child: IconButton.filledTonal(
          tooltip: tooltip,
          // Compacto: cabem 4 botões sem cortar o título.
          visualDensity: VisualDensity.compact,
          icon: Icon(icon, size: 22),
          onPressed: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => screen)),
        ),
      ),
    );
  }
}
