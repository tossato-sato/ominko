import 'dart:convert';

import 'package:http/http.dart' as http;

import '../utils/text.dart';

/// Jogo sugerido pela busca da RAWG.
class GameSuggestion {
  const GameSuggestion({
    required this.id,
    required this.name,
    this.released,
    this.imageUrl,
    this.platforms = const [],
    this.popularity = 0,
  });

  final int id;
  final String name;
  final String? released; // AAAA-MM-DD
  final String? imageUrl;
  final List<String> platforms;

  /// Quantas pessoas adicionaram o jogo na RAWG (campo "added").
  final int popularity;

  String? get year =>
      released != null && released!.length >= 4 ? released!.substring(0, 4) : null;

  factory GameSuggestion.fromJson(Map<String, dynamic> json) => GameSuggestion(
        id: json['id'] as int,
        name: json['name'] as String,
        released: json['released'] as String?,
        imageUrl: json['background_image'] as String?,
        popularity: json['added'] as int? ?? 0,
        platforms: [
          for (final p in (json['platforms'] as List<dynamic>? ?? const []))
            (p as Map<String, dynamic>)['platform']['name'] as String,
        ],
      );
}

/// Ordena sugestões: primeiro as que contêm mais palavras da busca
/// (todas as palavras = topo), desempatando pelas mais populares.
///
/// Ignora acentos, maiúsculas e pontuação ("pokemon legends arceus"
/// encontra "Pokémon Legends: Arceus"). Remove repetidos pelo id.
List<GameSuggestion> rankSuggestions(
  String query,
  Iterable<GameSuggestion> results, {
  int limit = 8,
}) {
  List<String> words(String s) => normalizeForSearch(s)
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .split(' ')
      .where((w) => w.isNotEmpty)
      .toList();

  final queryWords = words(query);
  int matches(GameSuggestion g) {
    final nameWords = words(g.name);
    // "arce" já conta para "arceus" (usuário ainda digitando).
    return queryWords
        .where((q) => nameWords.any((n) => n.startsWith(q)))
        .length;
  }

  final unique = <int, GameSuggestion>{};
  for (final g in results) {
    unique.putIfAbsent(g.id, () => g);
  }

  final scored = [
    for (final g in unique.values) (game: g, score: matches(g)),
  ]..sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return b.game.popularity.compareTo(a.game.popularity);
    });

  return [for (final s in scored.take(limit)) s.game];
}

/// Cliente da API da RAWG (https://rawg.io/apidocs).
///
/// A chave vem de `--dart-define-from-file=config/secrets.json`.
class RawgApi {
  RawgApi({http.Client? client}) : _client = client ?? http.Client();

  static const apiKey = String.fromEnvironment('RAWG_API_KEY');
  static bool get isConfigured => apiKey.isNotEmpty;

  final http.Client _client;

  /// Busca combinando dois pedidos à RAWG, feitos ao mesmo tempo:
  /// - por relevância: acerta nomes compostos ("Pokémon Legends: Arceus");
  /// - por popularidade: traz os jogos famosos ("zelda" -> Breath of the Wild).
  /// Depois junta e reordena com [rankSuggestions].
  Future<List<GameSuggestion>> search(String query, {int limit = 8}) async {
    if (!isConfigured || query.trim().length < 2) return const [];

    // A RAWG não entende acentos ("pokémon" traz resultados errados).
    final term = normalizeForSearch(query);
    final results = await Future.wait([
      _fetch(term, popular: false),
      _fetch(term, popular: true),
    ]);
    return rankSuggestions(query, results.expand((r) => r), limit: limit);
  }

  Future<List<GameSuggestion>> _fetch(String term, {required bool popular}) async {
    final uri = Uri.https('api.rawg.io', '/api/games', {
      'key': apiKey,
      'search': term,
      'search_precise': 'true',
      'page_size': '20',
      if (popular) 'ordering': '-added',
    });

    final res = await _client.get(uri).timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) {
      throw Exception('RAWG respondeu ${res.statusCode}');
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    return [
      for (final r in body['results'] as List<dynamic>)
        GameSuggestion.fromJson(r as Map<String, dynamic>),
    ];
  }

  /// Versão redimensionada da imagem (mantém a proporção original).
  /// A RAWG só aceita alguns tamanhos: 420, 640 e 1280 de largura.
  static String? thumbnail(String? url, {bool large = false}) {
    if (url == null) return null;
    final size = large ? 1280 : 640;
    return url.replaceFirst('/media/', '/media/resize/$size/-/');
  }
}
