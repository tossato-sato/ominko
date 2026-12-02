import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../screens/game_detail_screen.dart';
import '../screens/game_form_screen.dart';
import '../state/game_store.dart';
import '../theme/app_theme.dart';
import 'game_cover.dart';

/// Cor de cada status, usada nas etiquetas.
Color statusColor(GameStatus s) => switch (s) {
  GameStatus.playing => const Color(0xFF2E9E4F),
  GameStatus.backlog => const Color(0xFF2962FF),
  GameStatus.finished => const Color(0xFFE6A100),
  GameStatus.dropped => const Color(0xFF8A8A8A),
};

/// Card de jogo: capa pôster (2:3), estrelas, nome e etiquetas de plataforma/status.
class GameCard extends StatelessWidget {
  const GameCard({super.key, required this.game, this.readOnly = false});
  final Game game;

  /// Jogo de outra pessoa: abre a visualização sem editar/excluir.
  final bool readOnly;

  /// Cards largos (tela inicial) usam texto e estrelas maiores.
  static bool _isLarge(double width) => width > 190;
  static double _titleSize(double width) => _isLarge(width) ? 17 : 14;
  static double _starSize(double width) => _isLarge(width) ? 20 : 16;
  static double _titleBox(double width) => _titleSize(width) * 1.3 * 2 + 2;

  /// Capa em formato pôster (2:3, em pé).
  static double coverHeight(double width) => width * 3 / 2;

  /// Altura total do card para uma dada largura:
  /// capa pôster + estrelas + nome (2 linhas) + etiquetas + espaçamentos.
  static double heightFor(double width) =>
      coverHeight(width) + 6 + _starSize(width) + 2 + _titleBox(width) + 6 + 26;

  /// Toque: abre a visualização (somente leitura).
  void _open(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => readOnly
          ? GameDetailScreen.readOnly(game: game)
          : GameDetailScreen(gameId: game.id),
    ),
  );

  /// "Editar" do menu de pressionar e segurar: vai direto para a edição.
  void _edit(BuildContext context) =>
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => GameFormScreen(game: game)));

  Future<void> _showActions(BuildContext context) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  game.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              ListTile(
                leading: Icon(Icons.edit, color: AppPalette.of(context).accent),
                title: const Text('Editar'),
                onTap: () => Navigator.pop(sheet, 'edit'),
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: AppPalette.of(context).accent,
                ),
                title: const Text('Excluir'),
                onTap: () => Navigator.pop(sheet, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'edit') _edit(context);
    if (action == 'delete') await confirmDeleteGame(context, game);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          onTap: () => _open(context),
          onLongPress: readOnly ? null : () => _showActions(context),
          child: SizedBox(
            width: width,
            height: heightFor(width),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GameCover(
                  url: game.coverUrl,
                  width: width,
                  height: coverHeight(width),
                  radius: AppTheme.radius,
                ),
                const SizedBox(height: 6),
                _Stars(rating: game.rating, size: _starSize(width)),
                const SizedBox(height: 2),
                SizedBox(
                  // sempre 2 linhas, para alinhar os cards
                  height: _titleBox(width),
                  child: Text(
                    game.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: _titleSize(width),
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                // Só a plataforma: o status já é o título da fileira/tela.
                if (game.platform.isNotEmpty)
                  Row(
                    children: [
                      Flexible(
                        child: _Tag(
                          text: game.platform,
                          color: p.textMuted,
                          filled: false,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Pergunta antes de excluir e remove o jogo.
Future<bool> confirmDeleteGame(BuildContext context, Game game) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: const Text('Excluir jogo?'),
      content: Text('"${game.title}" será removido do seu backlog.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('Excluir'),
        ),
      ],
    ),
  );
  if (ok == true && context.mounted) {
    await context.read<GameStore>().remove(game.id);
    return true;
  }
  return false;
}

class _Stars extends StatelessWidget {
  const _Stars({required this.rating, required this.size});
  final int? rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    final muted = AppPalette.of(context).border;
    return Row(
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            (rating ?? 0) >= i
                ? Icons.star_rounded
                : Icons.star_outline_rounded,
            size: size,
            color: (rating ?? 0) >= i ? AppPalette.of(context).accent : muted,
          ),
      ],
    );
  }
}

/// Etiqueta em formato de pílula.
class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color, required this.filled});
  final String text;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: ShapeDecoration(
      shape: StadiumBorder(
        side: filled ? BorderSide.none : BorderSide(color: color),
      ),
      color: filled ? color : null,
    ),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: filled ? Colors.white : color,
      ),
    ),
  );
}
