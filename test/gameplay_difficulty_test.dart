import 'package:flutter_test/flutter_test.dart';
import 'package:viral_black_cat_flutter_prototype/game/logic/difficulty_manager.dart';
import 'package:viral_black_cat_flutter_prototype/game/logic/level_generator.dart';
import 'package:viral_black_cat_flutter_prototype/game/models/challenge_type.dart';

void main() {
  group('DifficultyManager', () {
    test('campaign requirements increase across early levels', () {
      expect(DifficultyManager.requiredBonks(1), 10);
      expect(DifficultyManager.requiredBonks(2), greaterThan(10));
      expect(DifficultyManager.requiredBonks(10), greaterThan(20));
      expect(DifficultyManager.durationSeconds(1), 30);
      expect(DifficultyManager.reactionWindowSeconds(100),
          lessThan(DifficultyManager.reactionWindowSeconds(1)));
    });

    test('reaction windows remain within configured safety bounds', () {
      for (var level = 1; level <= 500; level++) {
        final window = DifficultyManager.reactionWindowSeconds(level);
        expect(window, inInclusiveRange(.32, 1.0));
        expect(DifficultyManager.targetSpeed(level), inInclusiveRange(.8, 2.8));
      }
    });
  });

  group('LevelGenerator', () {
    test('same campaign seed produces the same level layout', () {
      final first = LevelGenerator.generate(8, 123456);
      final second = LevelGenerator.generate(8, 123456);
      expect(first.challenge, second.challenge);
      expect(first.requiredBonks, second.requiredBonks);
      expect(first.spawnPositions.length, second.spawnPositions.length);
      for (var i = 0; i < first.spawnPositions.length; i++) {
        expect(first.spawnPositions[i].x, second.spawnPositions[i].x);
        expect(first.spawnPositions[i].y, second.spawnPositions[i].y);
      }
    });

    test('generated layouts stay inside arena bounds', () {
      for (var level = 1; level <= 120; level++) {
        final config = LevelGenerator.generate(level, 98765);
        expect(config.requiredBonks, greaterThan(0));
        expect(config.durationSeconds, greaterThan(0));
        expect(config.spawnPositions.length, config.normalTargetCount);
        for (final position in config.spawnPositions) {
          expect(position.x, inInclusiveRange(-.72, .72));
          expect(position.y, inInclusiveRange(-.45, .55));
        }
        if (config.challenge == ChallengeType.bossTarget) {
          expect(config.hasBoss, isTrue);
        }
      }
    });

    test('invalid level numbers are rejected', () {
      expect(() => LevelGenerator.generate(0, 1), throwsArgumentError);
    });
  });
}
