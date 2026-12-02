import 'package:flutter_test/flutter_test.dart';
import 'package:game_backlog/models/user_profile.dart';
import 'package:game_backlog/utils/text.dart';

void main() {
  group('removeAccents', () {
    test('remove acentos e cedilha do português', () {
      expect(removeAccents('Ação, Pokémon, Coração, Pão, Avô'),
          'Acao, Pokemon, Coracao, Pao, Avo');
      expect(removeAccents('ÁÉÍÓÚ ÂÊÔ ÃÕ Ç À'), 'AEIOU AEO AO C A');
    });

    test('remove acentos na forma decomposta (e + acento separado)', () {
      expect(removeAccents('Pokémon'), 'Pokemon');
    });
  });

  test('normalizeForSearch ignora acento, maiúscula e espaços extras', () {
    expect(normalizeForSearch('  Pokémon   ÉPICO '), 'pokemon epico');
  });

  test('containsText encontra com ou sem acento', () {
    expect(containsText('Pokémon Sword', 'pokemon'), isTrue);
    expect(containsText('Pokemon Sword', 'POKÉMON'), isTrue);
    expect(containsText('Zelda', 'mario'), isFalse);
  });

  test('compareText ordena sem jogar acentuadas para o fim', () {
    final list = ['Zelda', 'Ético', 'Ação', 'Batman']..sort(compareText);
    expect(list, ['Ação', 'Batman', 'Ético', 'Zelda']);
  });

  test('firstChar e visibleLength respeitam acentos compostos e emojis', () {
    expect(firstChar('Élvis'), 'É');
    expect(firstChar('🎮 Gamer'), '🎮');
    expect(visibleLength('👍🏽ção'), 4);
  });

  test('iniciais do perfil com nomes acentuados', () {
    expect(const UserProfile(name: 'Érica Conceição').initials, 'ÉC');
    expect(const UserProfile(name: 'ângelo').initials, 'Â');
  });
}
