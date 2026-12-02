import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../state/game_store.dart';
import '../theme/app_theme.dart';
import '../widgets/game_card.dart';

/// "Ver todos": todos os jogos de um status em grade de 2 colunas.
class GameSectionScreen extends StatelessWidget {
  const GameSectionScreen({super.key, required this.status});
  final GameStatus status;

  static const _gap = 14.0;
  static const _padding = 20.0;

  @override
  Widget build(BuildContext context) {
    final games = context.watch<GameStore>().byStatus(status);
    final p = AppPalette.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(status.label)),
      body: games.isEmpty
          ? Center(
              child: Text(
                'Nenhum jogo aqui.',
                style: TextStyle(color: p.textMuted),
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth =
                    (constraints.maxWidth - _padding * 2 - _gap) / 2;
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(_padding, 4, _padding, 32),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: _gap,
                    mainAxisSpacing: 20,
                    mainAxisExtent: GameCard.heightFor(cardWidth),
                  ),
                  itemCount: games.length,
                  itemBuilder: (context, i) => GameCard(game: games[i]),
                );
              },
            ),
    );
  }
}
