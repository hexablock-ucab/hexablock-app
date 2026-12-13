import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/in_memory_ports.dart';

void main() {
  group('BestResults', () {
    test(
      'should_keep_the_better_result_when_two_games_close_at_once',
      () async {
        final progress = InMemoryProgressRepository();
        final results = BestResults(progress);
        final owner = ProgressOwner.guest();

        final kept = await Future.wait([
          results.keepIfBest(owner, _ScoreSession(500), _score(500)),
          results.keepIfBest(owner, _ScoreSession(300), _score(300)),
        ]);

        final stored = await progress.bestOf(owner, 'hexa-lines', '');
        expect(kept, [true, false]);
        expect(stored.best.stats['score'], 500);
      },
    );
  });
}

GameResult _score(int score) =>
    (stats: {'score': score}, achievedAt: DateTime.utc(2026, 12, 13));

/// An endless game that ended with [_score] and ranks a higher score first.
class _ScoreSession implements IScoredSession {
  _ScoreSession(this._score);

  final int _score;

  @override
  String get gameId => 'hexa-lines';

  @override
  String get levelId => '';

  @override
  GameEnd get end => GameEnd.lost;

  @override
  bool get earnsResult => true;

  @override
  GameResult resultAt(DateTime at) =>
      (stats: {'score': _score}, achievedAt: at);

  @override
  bool beats(GameResult best) => _score > best.stats['score']!;
}
