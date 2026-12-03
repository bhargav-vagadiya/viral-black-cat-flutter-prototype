import '../models/challenge_type.dart';

class ChallengeLibrary {
  const ChallengeLibrary._();

  static const all = ChallengeType.values;

  static bool isAvailable(ChallengeType challenge, int level) {
    switch (challenge) {
      case ChallengeType.singleTarget:
        return level >= 1;
      case ChallengeType.targetSwarm:
      case ChallengeType.mosquitoRush:
        return level >= 6;
      case ChallengeType.bossTarget:
      case ChallengeType.comboFrenzy:
      case ChallengeType.doubleTrouble:
        return level >= 16;
      case ChallengeType.fakeTargets:
      case ChallengeType.fakeBonk:
        return level >= 31;
    }
  }

  static List<ChallengeType> availableFor(int level) =>
      all.where((challenge) => isAvailable(challenge, level)).toList();
}
