import 'package:flutter_test/flutter_test.dart';
import 'package:game_backlog/data/rawg_api.dart';

GameSuggestion g(int id, String name, int popularity) =>
    GameSuggestion(id: id, name: name, popularity: popularity);

void main() {
  test('nome com todas as palavras vem antes de jogos mais populares', () {
    final ranked = rankSuggestions('Pokémon Legends: Arceus', [
      g(1, 'Apex Legends', 9000),
      g(2, 'The Elder Scrolls: Legends', 2278),
      g(3, 'Pokémon Legends: Arceus', 573),
      g(4, 'Pokémon Sun, Moon', 813),
    ]);
    expect(ranked.first.name, 'Pokémon Legends: Arceus');
    // Depois: "Pokémon Sun, Moon" (1 palavra) empata com os "Legends" (1
    // palavra) e ganha quem for mais popular.
    expect(ranked.map((e) => e.id), [3, 1, 2, 4]);
  });

  test('sem acento e sem pontuação também encontra', () {
    final ranked = rankSuggestions('pokemon legends arceus', [
      g(1, 'Apex Legends', 9000),
      g(3, 'Pokémon Legends: Arceus', 573),
    ]);
    expect(ranked.first.id, 3);
  });

  test('palavra incompleta conta (usuário ainda digitando)', () {
    final ranked = rankSuggestions('pokemon arce', [
      g(1, 'Pokémon Snap', 900),
      g(2, 'Pokémon Legends: Arceus', 500),
    ]);
    expect(ranked.first.id, 2);
  });

  test('empate de palavras: mais popular primeiro', () {
    final ranked = rankSuggestions('zelda', [
      g(1, 'Zelda Alpha 1.0.0', 2),
      g(2, 'The Legend of Zelda: Breath of the Wild', 9000),
      g(3, 'The Legend of Zelda: Twilight Princess', 1300),
    ]);
    expect(ranked.map((e) => e.id), [2, 3, 1]);
  });

  test('remove repetidos vindos das duas buscas e respeita o limite', () {
    final ranked = rankSuggestions(
      'mario',
      [
        g(1, 'Mario Kart 8', 100),
        g(1, 'Mario Kart 8', 100),
        g(2, 'Super Mario Odyssey', 200),
        g(3, 'Mario Party', 50),
      ],
      limit: 2,
    );
    expect(ranked.map((e) => e.id), [2, 1]);
  });
}
