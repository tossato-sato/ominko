import 'package:flutter_test/flutter_test.dart';
import 'package:game_backlog/utils/time_ago.dart';

void main() {
  final now = DateTime(2026, 12, 2, 12);

  test('tempo relativo', () {
    expect(timeAgo(now.subtract(const Duration(seconds: 20)), now: now), 'agora');
    expect(timeAgo(now.subtract(const Duration(minutes: 5)), now: now), '5 min');
    expect(timeAgo(now.subtract(const Duration(hours: 3)), now: now), '3 h');
    expect(timeAgo(now.subtract(const Duration(days: 2)), now: now), '2 d');
  });

  test('datas antigas viram dd/mm (com ano se for outro)', () {
    expect(timeAgo(DateTime(2026, 11, 3), now: now), '03/11');
    expect(timeAgo(DateTime(2025, 1, 9), now: now), '09/01/2025');
  });
}
