class DifficultyManager {
  const DifficultyManager._();

  static int bandFor(int level) {
    if (level <= 5) return 0;
    if (level <= 15) return 1;
    if (level <= 30) return 2;
    if (level <= 50) return 3;
    if (level <= 100) return 4;
    return 5;
  }

  static int requiredBonks(int level) {
    if (level <= 1) return 10;
    if (level <= 3) return 12 + (level - 2) * 3;
    if (level <= 5) return 18 + (level - 4) * 2;
    if (level <= 10) return 22 + (level - 6) * 2;
    if (level <= 20) return 30 + (level - 11);
    if (level <= 50) return 40 + ((level - 20) * 0.66).round();
    if (level <= 100) return 60 + ((level - 50) * 0.4).round();
    return 80 + ((level - 100) * 0.25).round();
  }

  static double durationSeconds(int level) {
    if (level <= 1) return 30;
    if (level <= 5) return 35 + (level - 2) * 2.5;
    if (level <= 15) return 45 + (level - 6) * 1.5;
    if (level <= 30) return 60 + (level - 16) * 0.35;
    return (65 + (level <= 0 ? 0 : _log2(level)) * 3).clamp(0, 90);
  }

  static double targetSpeed(int level) =>
      (0.8 + _log2(level < 1 ? 1 : level) * 0.22).clamp(0, 2.8);

  static double reactionWindowSeconds(int level) =>
      (0.85 - _log2(level < 1 ? 1 : level) * 0.045).clamp(0.32, 1);

  static double _log2(int value) => _ln(value) / _ln(2);

  static double _ln(int value) {
    // Dart core has no logarithm helper on int; use the double implementation.
    return _naturalLog(value.toDouble());
  }

  static double _naturalLog(double value) {
    // Stable enough for the same monotonic progression formulas as Unity Mathf.Log.
    var x = value;
    var result = 0.0;
    while (x >= 2) {
      x /= 2;
      result += 0.6931471805599453;
    }
    while (x < 1) {
      x *= 2;
      result -= 0.6931471805599453;
    }
    final z = (x - 1) / (x + 1);
    final z2 = z * z;
    var term = z;
    var sum = 0.0;
    for (var denominator = 1; denominator <= 19; denominator += 2) {
      sum += term / denominator;
      term *= z2;
    }
    return result + 2 * sum;
  }
}
