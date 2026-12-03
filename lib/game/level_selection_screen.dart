import 'package:flutter/material.dart';
import 'game_screen.dart';
import 'logic/game_storage.dart';
import 'logic/challenge_library.dart';
import 'logic/level_generator.dart';
import 'logic/difficulty_manager.dart';
import 'calibration_screen.dart';
import 'models/challenge_type.dart';

class LevelSelectionScreen extends StatefulWidget {
  const LevelSelectionScreen({super.key});
  @override
  State<LevelSelectionScreen> createState() => _LevelSelectionScreenState();
}
class _LevelSelectionScreenState extends State<LevelSelectionScreen> {
  int unlocked = 1, seed = 0;
  bool loading = true;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final values = await Future.wait([GameStorage.unlockedLevel(), GameStorage.campaignSeed()]);
    if (!mounted) return;
    setState(() { unlocked = values[0] as int; seed = values[1] as int; loading = false; });
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('SELECT LEVEL')),
    body: loading ? const Center(child: CircularProgressIndicator()) : ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('UNLOCKED • $unlocked', style: const TextStyle(color: Color(0xFFFFE500), fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        for (var level=1; level<=unlocked; level++) _levelCard(level),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalibrationScreen())).then((_) => setState(() {})),
          icon: const Icon(Icons.tune), label: const Text('TIMING CALIBRATION'),
        ),
      ],
    ),
  );
  Widget _levelCard(int level) {
    final config = LevelGenerator.generate(level, seed);
    final title = config.challenge.name.replaceAllMapped(RegExp(r'[A-Z]'), (m) => ' ${m[0]}').toUpperCase();
    return Card(
      color: const Color(0xFF1B1B22),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: const Color(0xFFFFE500), foregroundColor: Colors.black, child: Text('$level')),
        title: Text('LEVEL $level • $title', style: const TextStyle(fontWeight: FontWeight.w900)),
        subtitle: Text('${config.requiredBonks} bonks • ${config.durationSeconds.toStringAsFixed(0)} sec'),
        trailing: const Icon(Icons.chevron_right),
        onTap: () async {
          await GameStorage.selectLevel(level);
          if (mounted) Navigator.push(context, MaterialPageRoute(builder: (_) => const GameScreen())).then((_) => _load());
        },
      ),
    );
  }
}