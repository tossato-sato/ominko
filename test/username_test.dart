import 'package:flutter_test/flutter_test.dart';
import 'package:game_backlog/utils/username.dart';

void main() {
  test('cleanUsername tira o @ e os espaços', () {
    expect(cleanUsername('  @tossatin '), 'tossatin');
  });

  test('aceita letras, números, _ e .', () {
    expect(validateUsername('tossatin'), isNull);
    expect(validateUsername('@Tossa_to.99'), isNull);
  });

  test('recusa vazio, curto, longo, acento e espaço', () {
    expect(validateUsername(''), isNotNull);
    expect(validateUsername('ab'), isNotNull);
    expect(validateUsername('a' * 21), isNotNull);
    expect(validateUsername('joão'), isNotNull);
    expect(validateUsername('meu nome'), isNotNull);
  });
}
