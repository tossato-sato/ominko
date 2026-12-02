import 'package:material_ui/material_ui.dart';

import '../data/rawg_api.dart';
import '../theme/app_theme.dart';

/// Imagem do jogo com cantos arredondados; ícone de controle se não houver.
class GameCover extends StatelessWidget {
  const GameCover({
    super.key,
    required this.url,
    this.width = 72,
    this.height = 48,
    this.radius = 10,
  });

  final String? url;
  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final placeholder = Container(
      color: p.background,
      alignment: Alignment.center,
      child: Icon(Icons.videogame_asset, color: p.textMuted),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: url == null
            ? placeholder
            : Image.network(
                // Imagem maior para espaços grandes; o recorte no formato do espaço é feito
                // aqui pelo BoxFit.cover (pôsteres cortam o centro da imagem).
                RawgApi.thumbnail(url, large: width > 220 || height > 220)!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : placeholder,
              ),
      ),
    );
  }
}
