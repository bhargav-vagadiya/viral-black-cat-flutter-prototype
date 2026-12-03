import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/impact_window.dart';

class GameStorage {
  static const _seedKey = 'vbc_campaign_seed', _unlockedKey = 'vbc_unlocked_level', _selectedKey = 'vbc_selected_level', _windowsKey = 'vbc_impact_windows', _inventoryPrefix = 'vbc_booster_';
  static Future<int> campaignSeed() async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt(_seedKey);
    if (current != null) return current;
    final seed = DateTime.now().microsecondsSinceEpoch & 0x7fffffff;
    await prefs.setInt(_seedKey, seed);
    return seed;
  }
  static Future<int> unlockedLevel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_unlockedKey) ?? 1;
  }
  static Future<int> selectedLevel() async {
    final prefs = await SharedPreferences.getInstance();
    final unlocked = prefs.getInt(_unlockedKey) ?? 1;
    return (prefs.getInt(_selectedKey) ?? 1).clamp(1, unlocked);
  }
  static Future<void> selectLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    final unlocked = prefs.getInt(_unlockedKey) ?? 1;
    await prefs.setInt(_selectedKey, level.clamp(1, unlocked));
  }
  static Future<void> completeLevel(int level) async {
    final prefs = await SharedPreferences.getInstance();
    final unlocked = prefs.getInt(_unlockedKey) ?? 1;
    final next = unlocked > level + 1 ? unlocked : level + 1;
    await prefs.setInt(_unlockedKey, next);
    await prefs.setInt(_selectedKey, level + 1);
  }
  static Future<List<ImpactWindow>> impactWindows() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_windowsKey);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List).map((v) => ImpactWindow.fromJson(Map<String, dynamic>.from(v as Map))).where((w) => w.isValid).toList();
    } catch (_) { return const []; }
  }
  static Future<void> saveImpactWindows(List<ImpactWindow> windows) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_windowsKey, jsonEncode(windows.map((w) => w.toJson()).toList()));
  }
  static Future<int> boosterCount(String type) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt('$_inventoryPrefix$type') ?? 0;
  }
  static Future<bool> consumeBooster(String type) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_inventoryPrefix$type', count = prefs.getInt(key) ?? 0;
    if (count <= 0) return false;
    await prefs.setInt(key, count - 1);
    return true;
  }
}