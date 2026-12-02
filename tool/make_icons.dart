// Gera as imagens do app a partir dos logos originais.
//
//   dart run tool/make_icons.dart
//   dart run flutter_launcher_icons
//
// Entrada (assets/branding/source/):
//   ominko_logo_color.webp  -> logo colorido (calopsita + "Ominko")
//   ominko_logo_white.webp  -> versão branca, para ícones pequenos/monocromáticos
//
// Saída (assets/branding/):
//   ominko_bird.png         -> só a calopsita colorida, fundo transparente (usada no app)
//   icon_full.png           -> ícone quadrado com fundo (Android antigo)
//   icon_foreground.png     -> calopsita com margem de segurança (ícone adaptativo)
//   icon_monochrome.png     -> calopsita branca (ícones temáticos do Android 13+)
import 'dart:io';

import 'package:image/image.dart' as img;

const _src = 'assets/branding/source';
const _out = 'assets/branding';

/// Fundo do ícone (creme do texto do logo).
final _background = img.ColorRgb8(0xF6, 0xEE, 0xD3);

void main() {
  final color = _load('$_src/ominko_logo_color.webp');
  final white = _load('$_src/ominko_logo_white.webp');

  // Só a calopsita: ignora o texto "Ominko", que fica na parte de baixo.
  final birdLimitY = (color.height * 0.66).round();
  final bird = _cropToContent(
    color,
    maxY: birdLimitY,
    isContent: (p) => p.a > 20 && !(p.r > 235 && p.g > 235 && p.b > 235),
  );
  final birdWhite = _cropToContent(
    white,
    maxY: birdLimitY,
    isContent: (p) => p.a > 20,
  );

  _save('$_out/ominko_bird.png', _fit(bird, canvas: 1024, ratio: 0.96));

  // Ícone adaptativo: o Android corta as bordas, então a arte ocupa ~60%.
  _save('$_out/icon_foreground.png', _fit(bird, canvas: 1024, ratio: 0.60));
  _save('$_out/icon_monochrome.png', _fit(birdWhite, canvas: 1024, ratio: 0.60));

  // Ícone "antigo" (quadrado inteiro, com fundo).
  final full = img.Image(width: 1024, height: 1024, numChannels: 4);
  img.fill(full, color: _background);
  img.compositeImage(full, _fit(bird, canvas: 1024, ratio: 0.72));
  _save('$_out/icon_full.png', full);

  stdout.writeln('Imagens geradas em $_out/');
}

img.Image _load(String path) {
  final image = img.decodeImage(File(path).readAsBytesSync());
  if (image == null) throw StateError('Não consegui ler $path');
  return image.convert(numChannels: 4);
}

/// Recorta a menor caixa que contém os pixels de conteúdo e deixa o
/// resto transparente (remove fundo branco, se houver).
img.Image _cropToContent(
  img.Image src, {
  required int maxY,
  required bool Function(img.Pixel p) isContent,
}) {
  var minX = src.width, minY = src.height, maxX = 0, maxYFound = 0;
  for (var y = 0; y < maxY; y++) {
    for (var x = 0; x < src.width; x++) {
      if (isContent(src.getPixel(x, y))) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxYFound) maxYFound = y;
      }
    }
  }
  final w = maxX - minX + 1, h = maxYFound - minY + 1;
  final out = img.Image(width: w, height: h, numChannels: 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final p = src.getPixel(minX + x, minY + y);
      if (isContent(p)) {
        out.setPixelRgba(x, y, p.r, p.g, p.b, p.a);
      } else {
        out.setPixelRgba(x, y, 0, 0, 0, 0);
      }
    }
  }
  return out;
}

/// Centraliza [art] num quadrado transparente, ocupando [ratio] do lado.
img.Image _fit(img.Image art, {required int canvas, required double ratio}) {
  final target = (canvas * ratio).round();
  final scale = target / (art.width > art.height ? art.width : art.height);
  final resized = img.copyResize(
    art,
    width: (art.width * scale).round(),
    height: (art.height * scale).round(),
    interpolation: img.Interpolation.cubic,
  );
  final out = img.Image(width: canvas, height: canvas, numChannels: 4);
  img.compositeImage(
    out,
    resized,
    dstX: (canvas - resized.width) ~/ 2,
    dstY: (canvas - resized.height) ~/ 2,
  );
  return out;
}

void _save(String path, img.Image image) {
  File(path).writeAsBytesSync(img.encodePng(image));
}
