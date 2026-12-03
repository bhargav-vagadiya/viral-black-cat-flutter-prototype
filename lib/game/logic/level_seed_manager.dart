/// Campaign seed and level seed derivation.
///
/// The campaign seed is persisted by the app layer. Keeping this class pure makes
/// level generation deterministic and straightforward to test.
class LevelSeedManager {
  const LevelSeedManager._();

  static int seedForLevel(int campaignSeed, int levelNumber) {
    var value = (campaignSeed ^ (levelNumber * 486187739)) & 0xFFFFFFFF;
    value = ((value ^ (value >> 16)) * 0x45d9f3b) & 0xFFFFFFFF;
    value = ((value ^ (value >> 16)) * 0x45d9f3b) & 0xFFFFFFFF;
    value = (value ^ (value >> 16)) & 0xFFFFFFFF;
    return value;
  }
}
