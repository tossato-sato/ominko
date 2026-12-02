import 'dart:io';

import 'package:material_ui/material_ui.dart';

/// Imagem a partir de um caminho local ou de uma URL (nuvem).
/// Devolve null se não houver imagem.
ImageProvider? imageFromPath(String? pathOrUrl) {
  if (pathOrUrl == null || pathOrUrl.isEmpty) return null;
  if (pathOrUrl.startsWith('http')) return NetworkImage(pathOrUrl);
  final file = File(pathOrUrl);
  return file.existsSync() ? FileImage(file) : null;
}
