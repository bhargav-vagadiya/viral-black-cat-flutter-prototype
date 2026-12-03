import 'package:flutter_test/flutter_test.dart';
import 'package:viral_black_cat_flutter_prototype/game/logic/challenge_library.dart';
import 'package:viral_black_cat_flutter_prototype/game/logic/difficulty_manager.dart';
import 'package:viral_black_cat_flutter_prototype/game/logic/level_generator.dart';
import 'package:viral_black_cat_flutter_prototype/game/models/challenge_type.dart';

void main() {
  group('Unity gameplay rules port', () {
    test('preserves the Level 1 objective and duration', () {
      expect(DifficultyManager.requiredBonks(1), 10);
      expect(DifficultyManager.durationSeconds(1), 30);
      expect(DifficultyManager.bandFor(1), 0);
    });

    test('unlocks challenge types at the Unity thresholds', () {
      expect(ChallengeLibrary.availableFor(1), [ChallengeType.singleTarget]);
      expect(ChallengeLibrary.isAvailable(ChallengeType.targetSwarm, 5), isFalse);
      expect(ChallengeLibrary.isAvailable(ChallengeType.targetSwarm, 6), isTrue);
      expect(ChallengeLibrary.isAvailable(ChallengeType.bossTarget, 16), isTrue);
      expect(ChallengeLibrary.isAvailable(ChallengeType.fakeTargets, 31), isTrue);
    });

    test('retries generate identical seeded level data', () {
      final first = LevelGenerator.generate(42, 123456);
      final retry = LevelGenerator.generate(42, 123456);
      expect(retry.seed, first.seed);
      expect(retry.challenge, first.challenge);
      expect(retry.requiredBonks, first.requiredBonks);
      expect(retry.durationSeconds, first.durationSeconds);
      expect(retry.spawnPositions.length, first.spawnPositions.length);
      for (var i = 0; i < first.spawnPositions.length; i++) {
        expect(retry.spawnPositions[i].x, first.spawnPositions[i].x);
        expect(retry.spawnPositions[i].y, first.spawnPositions[i].y);
      }
    });

    test('generated positions stay inside the safe normalized play area', () {
      for (var level = 1; level <= 120; level++) {
        final config = LevelGenerator.generate(level, 987654321);
        for (final point in config.spawnPositions) {
          expect(point.x, inInclusiveRange(-0.72, 0.72));
          expect(point.y, inInclusiveRange(-0.45, 0.55));
        }
      }
    });

    test('invalid level numbers are rejected', () {
      expect(() => LevelGenerator.generate(0, 123), throwsArgumentError);
    });
  });
}
