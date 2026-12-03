import 'package:flutter/material.dart';
import 'logic/game_storage.dart';

class BoosterShopScreen extends StatefulWidget {
  const BoosterShopScreen({super.key});
  @override
  State<BoosterShopScreen> createState() => _BoosterShopScreenState();
}
class _BoosterShopScreenState extends State<BoosterShopScreen> {
  final names = const ['SlowMotion', 'MegaBonk', 'AutoAim', 'ExtraTime'];
  final labels = const ['SLOW MOTION', 'MEGA BONK', 'AUTO AIM', 'EXTRA TIME'];
  final descriptions = const ['Targets move at 50% speed for 8 seconds. Cat video remains normal speed.', 'Clears normal targets only. Bosses and decoys remain.', 'Highlights a valid target and widens timing window by 1.5x for 8 seconds.', 'Adds 10 seconds to the current level.'];
  final counts = <int>[0,0,0,0];
  bool loading = true;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final values = await Future.wait(names.map(GameStorage.boosterCount));
    if (!mounted) return;
    setState(() { for(var i=0;i<4;i++) counts[i]=values[i]; loading=false; });
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('BOOSTER SHOP')),
    body: loading ? const Center(child: CircularProgressIndicator()) : ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('POWER UP YOUR RUN', style: TextStyle(color: Color(0xFFFFE500), fontWeight: FontWeight.w900, letterSpacing: 1)),
        const SizedBox(height: 8),
        for(var i=0;i<4;i++) Card(
          child: ListTile(
            leading: const Icon(Icons.bolt, color: Color(0xFFFFE500)),
            title: Text(labels[i], style: const TextStyle(fontWeight: FontWeight.w900)),
            subtitle: Text('${descriptions[i]}\nOWNED: ${counts[i]}'),
          ),
        ),
        const SizedBox(height: 12),
        const Text('Rewarded-ad earning is intentionally not enabled yet. No boosters are granted by this prototype; inventory only changes after a trusted reward flow is implemented.', style: TextStyle(color: Colors.white60)),
      ],
    ),
  );
}