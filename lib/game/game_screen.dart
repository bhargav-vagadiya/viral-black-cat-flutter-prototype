import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../video/chroma_cat_video.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  static const _yellow = Color(0xFFFFE500);
  late final AnimationController _motion;
  Timer? _clock;
  Timer? _boostTimer;
  int _seconds = 30, _score = 0, _combo = 0, _level = 1, _hits = 0, _misses = 0;
  bool _playing = false, _won = false, _lost = false, _slowMotion = false, _autoAim = false;
  final Set<String> _usedBoosters = <String>{};
  double get _targetX => math.sin(_motion.value * math.pi * 2);

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat();
  }

  @override
  void dispose() {
    _clock?.cancel();
    _boostTimer?.cancel();
    _motion.dispose();
    super.dispose();
  }

  void _start() {
    _clock?.cancel();
    setState(() {
      _seconds = 30; _hits = 0; _misses = 0; _combo = 0; _score = 0;
      _won = false; _lost = false; _playing = true; _usedBoosters.clear();
      _slowMotion = false; _autoAim = false;
    });
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_playing) return;
      if (_seconds <= 1) { _finish(false); } else { setState(() => _seconds--); }
    });
  }

  void _finish(bool victory) {
    _clock?.cancel();
    _boostTimer?.cancel();
    setState(() { _playing = false; _won = victory; _lost = !victory; if (victory) _level++; });
  }

  void _bonk() {
    if (!_playing) return;
    final distance = _targetX.abs();
    final tolerance = _autoAim ? 0.48 : 0.24;
    if (distance <= tolerance) {
      setState(() { _hits++; _combo++; _score += 100 + (_combo * 10); });
      if (_hits >= 5 + (_level - 1)) _finish(true);
    } else {
      setState(() { _misses++; _combo = 0; });
      if (_misses >= 3) _finish(false);
    }
  }

  void _useBooster(String name) {
    if (!_playing || _usedBoosters.contains(name)) return;
    setState(() {
      _usedBoosters.add(name);
      if (name == 'MEGA') { _hits = 5 + (_level - 1); _score += 500; }
      if (name == 'TIME') _seconds += 10;
      if (name == 'SLOW') { _slowMotion = true; _motion.duration = const Duration(milliseconds: 3000); }
      if (name == 'AIM') _autoAim = true;
    });
    if (name == 'MEGA') { _finish(true); return; }
    if (name == 'SLOW' || name == 'AIM') {
      _boostTimer?.cancel();
      _boostTimer = Timer(const Duration(seconds: 8), () {
        if (!mounted) return;
        setState(() { _slowMotion = false; _autoAim = false; _motion.duration = const Duration(milliseconds: 1500); });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final video = _won ? 'clapping_cat.mp4' : 'bonking_cat.mp4';
    return Scaffold(
      backgroundColor: const Color(0xFF101014),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
            child: Row(children: [
              const Icon(Icons.bolt, color: _yellow, size: 28),
              const SizedBox(width: 6),
              const Text('BLACK CAT', style: TextStyle(color: _yellow, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
              const Spacer(),
              _stat('LEVEL', '$_level'),
              const SizedBox(width: 16),
              _stat('TIME', '$_seconds s'),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: Row(children: [
              Expanded(child: _stat('SCORE', '$_score')),
              Expanded(child: _stat('HITS', '$_hits / ${5 + (_level - 1)}')),
              Expanded(child: _stat('COMBO', 'x$_combo')),
            ]),
          ),
          Expanded(child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(child: CustomPaint(painter: _GridPainter())),
            Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(_won ? 'PERFECT BONK!' : _lost ? 'THE CAT JUDGES YOU' : _playing ? 'HIT THE SWEET SPOT' : 'READY TO BONK?',
                style: const TextStyle(color: _yellow, fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
              const SizedBox(height: 26),
              SizedBox(height: 84, child: AnimatedBuilder(
                animation: _motion,
                builder: (context, _) => Stack(alignment: Alignment.center, children: [
                  Container(height: 12, margin: const EdgeInsets.symmetric(horizontal: 28),
                    decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20))),
                  Container(width: 72, height: 72, decoration: BoxDecoration(
                    border: Border.all(color: _yellow.withValues(alpha: 0.7), width: 2), shape: BoxShape.circle)),
                  Align(alignment: Alignment(_targetX, 0), child: Container(width: 28, height: 28,
                    decoration: BoxDecoration(color: _yellow, shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: _yellow.withValues(alpha: 0.55), blurRadius: 20)]))),
                ]),
              )),
              const SizedBox(height: 16),
              Text(_playing ? 'Tap BONK when the target crosses the centre' : 'Five clean hits. Three misses and it’s over.',
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 18),
              SizedBox(width: 190, height: 58, child: ElevatedButton(
                onPressed: _playing ? _bonk : _start,
                style: ElevatedButton.styleFrom(backgroundColor: _yellow, foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)), elevation: 8),
                child: Text(_playing ? 'BONK!' : (_won || _lost ? 'PLAY AGAIN' : 'START GAME'),
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              )),
              const SizedBox(height: 18),
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                _booster('SLOW', 'Slow Motion', Icons.slow_motion_video),
                _booster('MEGA', 'Mega Bonk', Icons.flash_on),
                _booster('AIM', 'Auto Aim', Icons.center_focus_strong),
                _booster('TIME', 'Extra Time', Icons.timer),
              ]),
              const SizedBox(height: 8),
              if (_slowMotion || _autoAim) Text(_slowMotion ? 'SLOW MOTION ACTIVE' : 'AUTO AIM ACTIVE',
                style: const TextStyle(color: _yellow, fontWeight: FontWeight.bold)),
            ]),
          ])),
          SizedBox(height: 172, width: 172 * 9 / 16, child: ChromaCatVideo(video: video, loop: !_won)),
          const Padding(padding: EdgeInsets.only(top: 4, bottom: 8),
            child: Text('ORIGINAL CAT VIDEO • GREEN SCREEN REMOVAL',
              style: TextStyle(color: Colors.white38, fontSize: 9, letterSpacing: 1))),
        ]),
      ),
    );
  }

  Widget _stat(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: Colors.white38, fontSize: 9, letterSpacing: 1)),
    Text(value, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800)),
  ]);

  Widget _booster(String id, String label, IconData icon) {
    final used = _usedBoosters.contains(id);
    return OutlinedButton.icon(
      onPressed: _playing && !used ? () => _useBooster(id) : null,
      icon: Icon(icon, size: 16), label: Text(label),
      style: OutlinedButton.styleFrom(foregroundColor: used ? Colors.white24 : _yellow,
        side: BorderSide(color: used ? Colors.white12 : _yellow.withValues(alpha: 0.55)),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x18FFE500)..strokeWidth = 1;
    const gap = 32.0;
    for (double x = 0; x < size.width; x += gap) { canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint); }
    for (double y = 0; y < size.height; y += gap) { canvas.drawLine(Offset(0, y), Offset(size.width, y), paint); }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
