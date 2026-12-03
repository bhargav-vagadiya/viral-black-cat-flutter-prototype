import 'challenge_library.dart';
import 'difficulty_manager.dart';
import 'level_seed_manager.dart';
import '../models/challenge_type.dart';
import '../models/level_config.dart';

class LevelGenerator {
  const LevelGenerator._();

  static const _minX = -0.72;
  static const _maxX = 0.72;
  static const _minY = -0.45;
  static const _maxY = 0.55;
  static const _minSpacing = 0.24;

  static LevelConfig generate(int levelNumber, int campaignSeed) {
    if (levelNumber < 1) {
      throw ArgumentError.value(levelNumber, 'levelNumber', 'Must be >= 1');
    }
    final seed = LevelSeedManager.seedForLevel(campaignSeed, levelNumber);
    final random = _SeededRandom(seed);
    final available = ChallengeLibrary.availableFor(levelNumber);
    final challenge = available[random.nextInt(available.length)];
    final band = DifficultyManager.bandFor(levelNumber);

    final normalCount = _targetCount(challenge, band, random);
    final positions = <SpawnPosition>[];
    if (challenge == ChallengeType.doubleTrouble) {
      positions
        ..add(const SpawnPosition(-0.42, 0.08))
        ..add(const SpawnPosition(0.42, 0.08));
    } else {
      for (var i = 0; i < normalCount; i++) {
        positions.add(_createFairPosition(random, positions));
      }
    }

    return LevelConfig(
      levelNumber: levelNumber,
      seed: seed,
      challenge: challenge,
      requiredBonks: DifficultyManager.requiredBonks(levelNumber),
      durationSeconds: DifficultyManager.durationSeconds(levelNumber),
      targetMoveSpeed: DifficultyManager.targetSpeed(levelNumber),
      reactionWindowSeconds:
          DifficultyManager.reactionWindowSeconds(levelNumber),
      normalTargetCount: normalCount,
      decoyCount: challenge == ChallengeType.fakeTargets ||
              challenge == ChallengeType.fakeBonk
          ? (1 + band).clamp(0, 4).toInt()
          : 0,
      hasBoss: challenge == ChallengeType.bossTarget,
      spawnPositions: List.unmodifiable(positions),
    );
  }

  static int _targetCount(
    ChallengeType challenge,
    int band,
    _SeededRandom random,
  ) {
    switch (challenge) {
      case ChallengeType.singleTarget:
        return 1;
      case ChallengeType.targetSwarm:
        return 3 + band;
      case ChallengeType.doubleTrouble:
        return 2;
      case ChallengeType.bossTarget:
        return 0;
      case ChallengeType.mosquitoRush:
        return 3 + random.nextInt(3);
      case ChallengeType.comboFrenzy:
        return 2 + band;
      case ChallengeType.fakeTargets:
      case ChallengeType.fakeBonk:
        return 2 + (band < 3 ? band : 3);
    }
  }

  static SpawnPosition _createFairPosition(
    _SeededRandom random,
    List<SpawnPosition> existing,
  ) {
    for (var attempt = 0; attempt < 32; attempt++) {
      final candidate = SpawnPosition(
        _minX + random.nextDouble() * (_maxX - _minX),
        _minY + random.nextDouble() * (_maxY - _minY),
      );
      if (existing.every((point) => _distance(point, candidate) >= _minSpacing)) {
        return candidate;
      }
    }

    for (var row = 0; row < 3; row++) {
      for (var column = 0; column < 5; column++) {
        final candidate = SpawnPosition(-0.60 + column * 0.30, -0.30 + row * 0.35);
        if (existing.every((point) => _distance(point, candidate) >= _minSpacing)) {
          return candidate;
        }
      }
    }
    // This is a deterministic last-resort fallback. The generated config still
    // remains bounded; the caller can flag dense layouts during validation.
    return const SpawnPosition(0, 0);
  }

  static double _distance(SpawnPosition a, SpawnPosition b) {
    final dx = a.x - b.x;
    final dy = a.y - b.y;
    return (dx * dx + dy * dy).sqrt();
  }
}

class _SeededRandom {
  _SeededRandom(int seed) : _state = seed & 0xFFFFFFFF;

  int _state;

  int nextInt(int max) {
    if (max <= 0) throw ArgumentError.value(max, 'max');
    return (nextDouble() * max).floor();
  }

  double nextDouble() {
    _state = (1664525 * _state + 1013904223) & 0xFFFFFFFF;
    return _state / 4294967296;
  }
}

extension on double {
  double sqrt() {
    if (this <= 0) return 0;
    var x = this;
    var next = (x + 1) / 2;
    for (var i = 0; i < 12; i++) {
      next = (next + x / next) / 2;
    }
    return next;
  }
}
