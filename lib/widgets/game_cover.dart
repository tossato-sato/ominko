import 'package:material_ui/material_ui.dart';

import '../data/rawg_api.dart';
import '../theme/app_theme.dart';

/// Imagem do jogo com cantos arredondados; ícone de controle se não houver.
///
/// A moldura (cantos, borda e brilho) segue o tema equipado
/// ([AppPalette.cover]). Capas pequenas (miniaturas) ficam só com os cantos.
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

  /// Raio das miniaturas. Capas grandes usam o raio do tema.
  final double radius;

  /// A partir deste tamanho a capa ganha a moldura completa do tema.
  static const _framedMin = 100.0;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final style = p.cover;
    final framed = width >= _framedMin && height >= _framedMin;
    final outer = framed ? style.radius : radius.clamp(0.0, style.radius);
    final bw = framed && style.borderColors.isNotEmpty ? style.borderWidth : 0.0;
    final inner = (outer - bw).clamp(0.0, double.infinity);

    final placeholder = Container(
      color: p.background,
      alignment: Alignment.center,
      child: Icon(Icons.videogame_asset, color: p.textMuted),
    );

    Widget image = url == null
        ? placeholder
        : Image.network(
            // Imagem maior para espaços grandes; o recorte no formato do espaço é feito
            // aqui pelo BoxFit.cover (pôsteres cortam o centro da imagem).
            RawgApi.thumbnail(url, large: width > 220 || height > 220)!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            errorBuilder: (_, _, _) => placeholder,
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : placeholder,
          );

    if (framed && style.gloss) {
      image = Stack(
        fit: StackFit.expand,
        children: [
          image,
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.3, 0.55, 1],
                  colors: [
                    Color(0x4DFFFFFF),
                    Color(0x1AFFFFFF),
                    Color(0x00FFFFFF),
                    Color(0x00FFFFFF),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    final clipped = ClipRRect(
      borderRadius: BorderRadius.circular(inner),
      child: image,
    );

    return SizedBox(
      width: width,
      height: height,
      child: bw == 0
          ? ClipRRect(borderRadius: BorderRadius.circular(outer), child: image)
          : Container(
              padding: EdgeInsets.all(bw),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(outer),
                color: style.borderColors.length == 1
                    ? style.borderColors.first
                    : null,
                gradient: style.borderColors.length > 1
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: style.borderColors,
                      )
                    : null,
              ),
              child: clipped,
            ),
    );
  }
}
