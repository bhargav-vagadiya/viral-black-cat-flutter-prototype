import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Color(0xFF050608),
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const ViralBlackCatApp());
}

class ViralBlackCatApp extends StatelessWidget {
  const ViralBlackCatApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: const Color(0xFF050608),
      colorScheme: const ColorScheme.dark(primary: Color(0xFFFFE500)),
    ),
    home: const AxeAttackGame(),
  );
}

class AxeAttackGame extends StatefulWidget {
  const AxeAttackGame({super.key});
  @override
  State<AxeAttackGame> createState() => _AxeAttackGameState();
}

class _AxeAttackGameState extends State<AxeAttackGame> with SingleTickerProviderStateMixin {
  late final AnimationController _motion;
  VideoPlayerController? _catVideo;
  int _score = 0;
  int _combo = 0;
  int _lives = 3;
  int _round = 1;
  bool _playingHit = false;
  bool _gameOver = false;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900))
      ..repeat();
  }

  Future<void> _bonk() async {
    if (_playingHit || _gameOver) return;
    final p = _motion.value;
    final perfect = p >= .43 && p <= .57;
    final good = p >= .35 && p <= .65;
    if (!good) {
      setState(() { _lives--; _combo = 0; });
      if (_lives <= 0) {
        _motion.stop();
        setState(() => _gameOver = true);
      }
      return;
    }
    _motion.stop();
    setState(() { _playingHit = true; _score += perfect ? 150 : 75; _combo++; });
    HapticFeedback.mediumImpact();
    final clip = VideoPlayerController.asset('assets/videos/bonking_cat.mp4');
    _catVideo = clip;
    try {
      await clip.initialize();
      if (!mounted) return;
      await clip.setLooping(false);
      clip.addListener(_onClipChanged);
      await clip.play();
      setState(() {});
    } catch (_) {
      _finishHit();
    }
  }

  void _onClipChanged() {
    if (_catVideo?.value.isCompleted == true) _finishHit();
  }

  void _finishHit() {
    _catVideo?.removeListener(_onClipChanged);
    _catVideo?.dispose();
    _catVideo = null;
    if (!mounted) return;
    setState(() { _playingHit = false; _round++; });
    _motion.duration = Duration(milliseconds: (1900 - (_round * 35)).clamp(1050, 1900).toInt());
    _motion.repeat();
  }

  void _restart() {
    _catVideo?.dispose();
    _catVideo = null;
    setState(() { _score = 0; _combo = 0; _lives = 3; _round = 1; _gameOver = false; _playingHit = false; });
    _motion.duration = const Duration(milliseconds: 1900);
    _motion.repeat();
  }

  @override
  void dispose() {
    _motion.dispose();
    _catVideo?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AnimatedBuilder(
          animation: _motion,
          builder: (context, _) => LayoutBuilder(builder: (context, c) {
            final phase = _motion.value;
            return Stack(children: [
              Positioned.fill(child: CustomPaint(painter: ArenaPainter(phase: phase, score: _score))),
              Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 8),
                  child: Row(children: [
                    const Icon(Icons.bolt_rounded, color: Color(0xFFFFE500), size: 31),
                    const SizedBox(width: 8),
                    const Text('VIRAL BLACK CAT', style: TextStyle(letterSpacing: 2.4, fontSize: 16, fontWeight: FontWeight.w900)),
                    const Spacer(),
                    _pill('ROUND $_round'),
                    const SizedBox(width: 9),
                    IconButton(onPressed: () { if (_playingHit) return; _motion.stop(); showDialog(context: context, builder: (_) => AlertDialog(
                      backgroundColor: const Color(0xFF17191F), title: const Text('PAUSED'),
                      content: const Text('Tap resume when you are ready.'),
                      actions: [TextButton(onPressed: () { Navigator.pop(context); _motion.repeat(); }, child: const Text('RESUME'))],
                    )); }, icon: const Icon(Icons.pause_circle_outline, size: 31)),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 5),
                  child: Row(children: [
                    _stat('SCORE', '$_score'), const Spacer(),
                    _stat('COMBO', 'x$_combo'), const Spacer(),
                    _stat('LIVES', List.filled(_lives, '♥').join(' ')),
                  ]),
                ),
                Expanded(child: LayoutBuilder(builder: (context, box) {
                  final size = Size(box.maxWidth, box.maxHeight);
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _bonk,
                    child: Stack(children: [
                      Positioned.fill(child: CustomPaint(painter: TargetPainter(phase: phase, hit: _playingHit))),
                      if (_playingHit && _catVideo?.value.isInitialized == true)
                        Positioned(
                          left: size.width / 2 + math.cos(_motion.value * math.pi * 2 - math.pi / 2) * size.width * .30 - size.shortestSide * .14,
                          top: size.height * .48 + math.sin(_motion.value * math.pi * 2 - math.pi / 2) * size.width * .30 - size.shortestSide * .14,
                          child: Container(
                          width: size.shortestSide * .28, height: size.shortestSide * .28,
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0xFFFFE500), width: 4), boxShadow: const [BoxShadow(color: Color(0xAAFFE500), blurRadius: 35)]),
                          clipBehavior: Clip.antiAlias,
                          child: FittedBox(fit: BoxFit.cover, child: SizedBox(
                            width: _catVideo!.value.size.width, height: _catVideo!.value.size.height,
                            child: VideoPlayer(_catVideo!),
                          )),
                        ),
                        ),
                    ]),
                  );
                })),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 20),
                  child: Column(children: [
                    Text(_playingHit ? 'NICE HIT!' : _gameOver ? 'RUN OVER' : 'TAP WHEN THE TARGET ENTERS THE GOLD ZONE',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFFFE500), fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 11)),
                    const SizedBox(height: 12),
                    SizedBox(width: double.infinity, height: 72, child: ElevatedButton(
                      onPressed: _gameOver ? _restart : _playingHit ? null : _bonk,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFE500), foregroundColor: Colors.black,
                        disabledBackgroundColor: const Color(0xFF9D9000),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                        elevation: 12, shadowColor: const Color(0xAAFFE500),
                      ),
                      child: Text(_gameOver ? 'PLAY AGAIN' : _playingHit ? 'BONK!' : '⚒  BONK NOW',
                        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: 2)),
                    )),
                  ]),
                ),
              ]),
              if (_gameOver) Positioned.fill(child: Container(
                color: const Color(0xDD050608),
                child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.flash_on_rounded, color: Color(0xFFFFE500), size: 58),
                  const SizedBox(height: 12),
                  const Text('GAME OVER', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 3)),
                  const SizedBox(height: 8),
                  Text('FINAL SCORE  $_score', style: const TextStyle(color: Color(0xFFFFE500), fontWeight: FontWeight.bold)),
                  const SizedBox(height: 22),
                  ElevatedButton(onPressed: _restart, child: const Text('PLAY AGAIN')),
                ])),
              )),
            ]);
          }),
        ),
      ),
    );
  }

  Widget _pill(String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
    decoration: BoxDecoration(border: Border.all(color: const Color(0x66FFE500)), borderRadius: BorderRadius.circular(30), color: const Color(0x22111111)),
    child: Text(value, style: const TextStyle(color: Color(0xFFFFE500), fontWeight: FontWeight.w800, fontSize: 11)),
  );

  Widget _stat(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: Color(0xFF777B87), fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.bold)),
    const SizedBox(height: 3),
    Text(value, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
  ]);
}

class ArenaPainter extends CustomPainter {
  ArenaPainter({required this.phase, required this.score});
  final double phase;
  final int score;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF11141C), Color(0xFF050608), Color(0xFF15120A)]).createShader(rect));
    final center = Offset(size.width / 2, size.height * .48);
    for (var i = 0; i < 7; i++) {
      final r = size.width * (.16 + i * .095);
      canvas.drawCircle(center, r, Paint()..style = PaintingStyle.stroke..strokeWidth = (i == 3 ? 1.6 : .7)..color = (i == 3 ? const Color(0x44FFE500) : const Color(0x18FFFFFF)));
    }
    final glow = Paint()..shader = RadialGradient(colors: [const Color(0x44FFE500), Colors.transparent]).createShader(Rect.fromCircle(center: center, radius: size.width * .53));
    canvas.drawCircle(center, size.width * .53, glow);
    final rail = Rect.fromCenter(center: Offset(center.dx, size.height * .91), width: size.width * .74, height: 3);
    canvas.drawRRect(RRect.fromRectAndRadius(rail, const Radius.circular(3)), Paint()..color = const Color(0xFFFFE500));
    final tp = TextPainter(text: TextSpan(text: 'AXE ATTACK  •  SURVIVE THE RUSH', style: TextStyle(color: Colors.white.withOpacity(.35), fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w800)), textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, size.height * .08));
  }
  @override
  bool shouldRepaint(covariant ArenaPainter old) => old.phase != phase || old.score != score;
}

class TargetPainter extends CustomPainter {
  TargetPainter({required this.phase, required this.hit});
  final double phase;
  final bool hit;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .48);
    final radius = size.width * .105;
    final ring = Rect.fromCircle(center: center, radius: size.width * .30);
    canvas.drawCircle(center, size.width * .30, Paint()..style = PaintingStyle.stroke..strokeWidth = 18..color = const Color(0x16FFFFFF));
    canvas.drawArc(ring, math.pi / 2 - .55, 1.1, false, Paint()..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = 18..color = const Color(0xFFFFE500));
    canvas.drawArc(ring, -math.pi / 2, math.pi * .4, false, Paint()..style = PaintingStyle.stroke..strokeCap = StrokeCap.round..strokeWidth = 18..color = const Color(0xFF343945));
    final angle = phase * math.pi * 2 - math.pi / 2;
    final target = center + Offset(math.cos(angle), math.sin(angle)) * (size.width * .30);
    canvas.drawCircle(target, radius * 1.35, Paint()..color = const Color(0x44FF3C45)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
    canvas.drawCircle(target, radius, Paint()..shader = const RadialGradient(colors: [Color(0xFFFF7777), Color(0xFFB80F25), Color(0xFF500814)]).createShader(Rect.fromCircle(center: target, radius: radius)));
    canvas.drawCircle(target, radius, Paint()..style = PaintingStyle.stroke..strokeWidth = 3..color = const Color(0xFFFFE500));
    canvas.drawCircle(center, size.width * .105, Paint()..color = const Color(0xFF0A0B0F));
    canvas.drawCircle(center, size.width * .105, Paint()..style = PaintingStyle.stroke..strokeWidth = 5..color = const Color(0xFFFFE500));
    final zone = phase >= .43 && phase <= .57;
    final label = zone ? 'STRIKE!' : 'FOLLOW THE TARGET';
    final text = TextPainter(text: TextSpan(text: hit ? 'HIT CONFIRMED' : label, style: const TextStyle(color: Color(0xFFFFE500), fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2)), textDirection: TextDirection.ltr)..layout();
    text.paint(canvas, Offset(center.dx - text.width / 2, center.dy + size.width * .38));
  }
  @override
  bool shouldRepaint(covariant TargetPainter old) => old.phase != phase || old.hit != hit;
}
