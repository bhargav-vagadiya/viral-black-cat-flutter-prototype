import 'challenge_type.dart';

class SpawnPosition {
  const SpawnPosition(this.x, this.y);

  final double x;
  final double y;
}

class LevelConfig {
  const LevelConfig({
    required this.levelNumber,
    required this.seed,
    required this.challenge,
    required this.requiredBonks,
    required this.durationSeconds,
    required this.targetMoveSpeed,
    required this.reactionWindowSeconds,
    required this.normalTargetCount,
    required this.decoyCount,
    required this.hasBoss,
    required this.spawnPositions,
  });

  final int levelNumber;
  final int seed;
  final ChallengeType challenge;
  final int requiredBonks;
  final double durationSeconds;
  final double targetMoveSpeed;
  final double reactionWindowSeconds;
  final int normalTargetCount;
  final int decoyCount;
  final bool hasBoss;
  final List<SpawnPosition> spawnPositions;
}
