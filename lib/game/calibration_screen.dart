import 'package:flutter/material.dart';
import '../video/chroma_cat_video.dart';
import 'logic/game_storage.dart';
import 'models/impact_window.dart';

class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key});
  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}
class _CalibrationScreenState extends State<CalibrationScreen> {
  static const yellow = Color(0xFFFFE500);
  final controller = ChromaCatVideoController();
  final windows = <ImpactWindow>[];
  final marks = <double>[];
  bool loading = true;
  String status = 'Watch the clip and mark each swing.';
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final saved = await GameStorage.impactWindows();
    if (!mounted) return;
    setState(() { windows.addAll(saved); loading = false; });
  }
  @override
  void dispose() { controller.dispose(); super.dispose(); }
  void _mark() {
    final clock = controller.snapshot;
    if (!clock.hasValidClock || !clock.playing) {
      setState(() => status = 'Wait until the video clock is playing.');
      return;
    }
    final time = clock.position.inMicroseconds / Duration.microsecondsPerSecond;
    if (marks.isNotEmpty && time <= marks.last) {
      setState(() => status = 'The video loop restarted. Start a new swing window.');
      return;
    }
    setState(() {
      marks.add(time);
      status = switch (marks.length) {
        1 => 'Start marked. Mark perfect-hit window start.',
        2 => 'Perfect start marked. Mark perfect-hit window end.',
        3 => 'Perfect end marked. Mark full window end.',
        _ => 'All four marks captured. Save this swing.',
      };
    });
  }
  Future<void> _saveSwing() async {
    if (marks.length != 4) return;
    final window = ImpactWindow(startSeconds: marks[0], perfectStartSeconds: marks[1], perfectEndSeconds: marks[2], endSeconds: marks[3]);
    if (!window.isValid) { setState(() => status = 'Invalid mark order. Clear and recapture.'); return; }
    final duration = controller.snapshot.duration.inMicroseconds / Duration.microsecondsPerSecond;
    if (window.endSeconds > duration) { setState(() => status = 'Window exceeds clip duration. Recapture.'); return; }
    final all = [...windows, window]..sort((a,b) => a.startSeconds.compareTo(b.startSeconds));
    for (var i=1; i<all.length; i++) {
      if (all[i].startSeconds < all[i-1].endSeconds) { setState(() => status = 'This window overlaps another saved swing.'); return; }
    }
    await GameStorage.saveImpactWindows(all);
    if (!mounted) return;
    setState(() { windows..clear()..addAll(all); marks.clear(); status = 'Swing saved. Repeat for every distinct axe impact in one clip loop.'; });
  }
  Future<void> _remove(int index) async {
    setState(() => windows.removeAt(index));
    await GameStorage.saveImpactWindows(windows);
  }
  @override
  Widget build(BuildContext context) {
    final clock = controller.snapshot;
    const labels = ['1 • Full window start', '2 • Perfect window start', '3 • Perfect window end', '4 • Full window end'];
    return Scaffold(
      appBar: AppBar(title: const Text('TIMING CALIBRATION')),
      body: loading ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('CALIBRATE THE REAL CLIP', style: TextStyle(color: yellow, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          const SizedBox(height: 6),
          const Text('Watch the original bonking video. For each axe swing, mark the outer accepted interval and inner perfect interval in order. Do not guess.', style: TextStyle(color: Colors.white70)),
          const SizedBox(height: 14),
          AspectRatio(aspectRatio: 9/16, child: ClipRRect(borderRadius: BorderRadius.circular(18), child: ChromaCatVideo(video: 'bonking_cat.mp4', loop: true, controller: controller))),
          const SizedBox(height: 12),
          AnimatedBuilder(animation: controller, builder: (context, _) => Text(
            clock.hasValidClock ? 'VIDEO ${clock.position.inMilliseconds / 1000}s / ${clock.duration.inMilliseconds / 1000}s • LOOP ${clock.cycle + 1}' : 'WAITING FOR VIDEO CLOCK',
            textAlign: TextAlign.center, style: const TextStyle(color: yellow, fontWeight: FontWeight.bold))),
          const SizedBox(height: 12),
          Text(marks.length < 4 ? labels[marks.length] : 'All four marks captured', style: const TextStyle(fontWeight: FontWeight.w800)),
          ElevatedButton.icon(onPressed: _mark, icon: const Icon(Icons.flag), label: const Text('MARK CURRENT VIDEO TIME'), style: ElevatedButton.styleFrom(backgroundColor: yellow, foregroundColor: Colors.black)),
          if (marks.length == 4) ElevatedButton(onPressed: _saveSwing, child: const Text('SAVE THIS SWING')),
          TextButton(onPressed: () => setState(() { marks.clear(); status = 'Marks cleared.'; }), child: const Text('CLEAR CURRENT MARKS')),
          Text(status, style: const TextStyle(color: Colors.white70)),
          const Divider(height: 28),
          Text('SAVED SWINGS • ${windows.length}', style: const TextStyle(fontWeight: FontWeight.w900)),
          for (var i=0; i<windows.length; i++) ListTile(
            dense: true,
            title: Text('Swing ${i+1} • ${windows[i].startSeconds.toStringAsFixed(3)}s – ${windows[i].endSeconds.toStringAsFixed(3)}s'),
            subtitle: Text('Perfect: ${windows[i].perfectStartSeconds.toStringAsFixed(3)}s – ${windows[i].perfectEndSeconds.toStringAsFixed(3)}s'),
            trailing: IconButton(onPressed: () => _remove(i), icon: const Icon(Icons.delete_outline))),
          const SizedBox(height: 12),
          Text(windows.isEmpty ? 'No calibrated swings yet. Gameplay stays locked until valid windows are saved.' : 'Timestamps are saved on this device. Calibrate every swing in one full clip loop.', style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}