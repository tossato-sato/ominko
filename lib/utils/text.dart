import 'package:characters/characters.dart';

/// Utilitários de texto com suporte a português (acentos, ç, emojis).
///
/// Use sempre estas funções para comparar, buscar ou ordenar textos
/// digitados pelo usuário — nunca compare strings "cruas".

const _accents = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
  'ý': 'y',
  'ÿ': 'y',
  'Á': 'A',
  'À': 'A',
  'Â': 'A',
  'Ã': 'A',
  'Ä': 'A',
  'É': 'E',
  'È': 'E',
  'Ê': 'E',
  'Ë': 'E',
  'Í': 'I',
  'Ì': 'I',
  'Î': 'I',
  'Ï': 'I',
  'Ó': 'O',
  'Ò': 'O',
  'Ô': 'O',
  'Õ': 'O',
  'Ö': 'O',
  'Ú': 'U',
  'Ù': 'U',
  'Û': 'U',
  'Ü': 'U',
  'Ç': 'C',
  'Ñ': 'N',
  'Ý': 'Y',
};

/// Marcas de acento "soltas" (forma decomposta, ex.: 'e' + '́').
final _combiningMarks = RegExp('[̀-ͯ]');

/// Remove acentos: "Ação Pokémon" -> "Acao Pokemon".
String removeAccents(String text) {
  final buffer = StringBuffer();
  for (final ch in text.replaceAll(_combiningMarks, '').split('')) {
    buffer.write(_accents[ch] ?? ch);
  }
  return buffer.toString();
}

/// Forma canônica para buscar/comparar: sem acento, minúscula, espaços únicos.
String normalizeForSearch(String text) =>
    removeAccents(text).toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');

/// Compara ignorando acentos e maiúsculas (útil para ordenar listas).
int compareText(String a, String b) =>
    normalizeForSearch(a).compareTo(normalizeForSearch(b));

/// `true` se [text] contém [query], ignorando acentos e maiúsculas.
bool containsText(String text, String query) =>
    normalizeForSearch(text).contains(normalizeForSearch(query));

/// Primeiro "caractere visível" (não quebra acentos compostos nem emojis).
String firstChar(String text) =>
    text.characters.isEmpty ? '' : text.characters.first;

/// Conta caracteres como o usuário enxerga ("ção" = 3, "👍🏽" = 1).
int visibleLength(String text) => text.characters.length;
