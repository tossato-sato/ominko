import 'package:flutter_test/flutter_test.dart';
import 'package:game_backlog/models/game.dart';

void main() {
  test('Game serializa e desserializa', () {
    final g = Game(id: '1', title: 'Hollow Knight', platform: 'PC',
        status: GameStatus.playing, rating: 5);
    final copy = Game.fromJson(g.toJson());
    expect(copy.title, 'Hollow Knight');
    expect(copy.status, GameStatus.playing);
    expect(copy.rating, 5);
  });
}
