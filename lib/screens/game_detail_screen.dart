import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../state/game_store.dart';
import '../theme/app_theme.dart';
import '../widgets/game_card.dart';
import '../widgets/game_cover.dart';
import 'game_form_screen.dart';

/// Visualização de um jogo (somente leitura). O lápis no canto abre a edição.
class GameDetailScreen extends StatelessWidget {
  const GameDetailScreen({super.key, required String this.gameId})
    : fixedGame = null;

  /// Jogo de outra pessoa: mostra [game] como está, sem o lápis de editar.
  const GameDetailScreen.readOnly({super.key, required Game game})
    : fixedGame = game,
      gameId = null;

  /// Guarda só o id para sempre mostrar a versão mais recente após editar.
  final String? gameId;
  final Game? fixedGame;

  Future<void> _edit(BuildContext context, Game game) async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => GameFormScreen(game: game)),
    );
    // Se o jogo foi excluído na edição, volta para a tela inicial.
    if (result == GameFormScreen.deleted && context.mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final game =
        fixedGame ??
        context
            .watch<GameStore>()
            .allGames
            .where((g) => g.id == gameId)
            .firstOrNull;

    if (game == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Text(
            'Jogo não encontrado.',
            style: TextStyle(color: p.textMuted),
          ),
        ),
      );
    }

    final added = game.createdAt;
    final addedText =
        '${added.day.toString().padLeft(2, '0')}/'
        '${added.month.toString().padLeft(2, '0')}/${added.year}';

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (fixedGame == null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton.filledTonal(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit),
                onPressed: () => _edit(context, game),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          LayoutBuilder(
            builder: (context, c) => GameCover(
              url: game.coverUrl,
              width: c.maxWidth,
              height: c.maxWidth * 3 / 4,
              radius: AppTheme.radius,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            game.title,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              height: 1.2,
              color: p.text,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                Icon(
                  (game.rating ?? 0) >= i
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  size: 28,
                  color: (game.rating ?? 0) >= i
                      ? AppPalette.of(context).accent
                      : p.border,
                ),
              const SizedBox(width: 8),
              Text(
                game.rating == null ? 'Sem nota' : '${game.rating}/5',
                style: TextStyle(color: p.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Pill(
                icon: Icons.flag,
                text: game.status.label,
                color: statusColor(game.status),
                filled: true,
              ),
              if (game.platform.isNotEmpty)
                _Pill(
                  icon: Icons.sports_esports,
                  text: game.platform,
                  color: p.textMuted,
                  filled: false,
                ),
            ],
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Anotações',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    game.notes.isEmpty ? 'Nenhuma anotação.' : game.notes,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      color: game.notes.isEmpty ? p.textMuted : p.text,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Adicionado em $addedText',
            style: TextStyle(fontSize: 13, color: p.textMuted),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.text,
    required this.color,
    required this.filled,
  });
  final IconData icon;
  final String text;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final fg = filled ? Colors.white : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: ShapeDecoration(
        shape: StadiumBorder(
          side: filled ? BorderSide.none : BorderSide(color: color, width: 1.5),
        ),
        color: filled ? color : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(fontWeight: FontWeight.w600, color: fg),
          ),
        ],
      ),
    );
  }
}
