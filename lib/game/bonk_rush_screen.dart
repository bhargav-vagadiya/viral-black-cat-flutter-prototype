import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../video/chroma_cat_video.dart';
import 'logic/game_storage.dart';
import 'logic/level_generator.dart';
import 'models/level_config.dart';

/// BONK RUSH's playable game surface. Filament supplies the arena; Flutter
/// supplies the HUD, touch targets and deterministic game rules.
class BonkRushScreen extends StatefulWidget {
  const BonkRushScreen({super.key});

  @override
  State<BonkRushScreen> createState() => _BonkRushScreenState();
}

class _ArenaTarget {
  _ArenaTarget({
    required this.id,
    required this.x,
    required this.y,
    required this.phase,
    this.decoy = false,
    this.boss = false,
    this.moving = false,
    this.hp = 1,
  });

  final int id;
  final double x;
  final double y;
  final double phase;
  final bool decoy;
  final bool boss;
  final bool moving;
  int hp;
  int hitUntilMs = 0;
  double? hitX;
  double? hitY;

  String get nativeType => boss ? 'boss' : decoy ? 'decoy' : moving ? 'moving' : 'normal';
}

class _BonkRushScreenState extends State<BonkRushScreen>
    with WidgetsBindingObserver {
  static const yellow = Color(0xFFFFE500);
  static const dark = Color(0xFF101014);

  final _random = math.Random(77);
  final _targets = <_ArenaTarget>[];
  Timer? _loop;
  MethodChannel? _arenaChannel;
  Stopwatch? _clock;
  LevelConfig? _levelConfig;

  int _level = 1;
  int _seed = 0;
  int _nextId = 0;
  int _selectedId = -1;
  int _score = 0;
  int _bonks = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _lives = 3;
  int _seconds = 60;
  int _roundDuration = 60;
  int _elapsedMs = 0;
  int _hitLockedUntilMs = 0;
  int _impactAtMs = -10000;
  double _impactX = 0;
  double _impactY = 0;
  int _hitVideoUntilMs = -10000;
  int _hitVideoSequence = 0;
  bool _loading = true;
  bool _running = false;
  bool _paused = false;
  bool _finished = false;
  bool _won = false;
  bool _perfect = false;
  String _feedback = 'TAP A TARGET';
  String _resultMessage = '';

  Offset get _cameraShake {
    final age = _elapsedMs - _impactAtMs;
    if (age < 0 || age > 220) return Offset.zero;
    final strength = (1 - age / 220) * 5.5;
    return Offset(
      math.sin(age * .19) * strength,
      math.cos(age * .23) * strength * .7,
    );
  }

  double get _beat => (_elapsedMs % 1400) / 1400.0;
  double get _windowHalfWidth =>
      ((_levelConfig?.reactionWindowSeconds ?? .85) / 1.4) / 2;
  double get _windowCenter => .815;
  bool get _impactWindow =>
      (_beat - _windowCenter).abs() <= _windowHalfWidth;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initialize();
  }

  Future<void> _initialize() async {
    final values = await Future.wait([
      GameStorage.selectedLevel(),
      GameStorage.campaignSeed(),
    ]);
    if (!mounted) return;
    _level = values[0] as int;
    _seed = values[1] as int;
    _levelConfig = LevelGenerator.generate(_level, _seed);
    _roundDuration = _levelConfig!.durationSeconds.ceil().clamp(30, 90).toInt();
    _seconds = _roundDuration;
    _spawnWave();
    setState(() => _loading = false);
    _start();
  }

  void _spawnWave() {
    _targets.clear();
    final c = _levelConfig!;
    final count = c.normalTargetCount;
    for (var i = 0; i < count; i++) {
      final position = i < c.spawnPositions.length
          ? c.spawnPositions[i]
          : SpawnPosition(
              math.cos(i * math.pi * 2 / math.max(1, count)) * .34,
              math.sin(i * math.pi * 2 / math.max(1, count)) * .24,
            );
      _targets.add(_ArenaTarget(
        id: _nextId++,
        x: position.x,
        y: position.y,
        phase: i * 1.71,
        moving: _level >= 3 && i == count - 1,
      ));
    }
    if (c.hasBoss) {
      _targets.add(_ArenaTarget(
        id: _nextId++, x: 0, y: .03, phase: .4, boss: true, hp: 3,
      ));
    }
    for (var i = 0; i < c.decoyCount; i++) {
      _targets.add(_ArenaTarget(
        id: _nextId++,
        x: _random.nextDouble() * 1.1 - .55,
        y: _random.nextDouble() * .6 - .3,
        phase: i * 2.2,
        decoy: true,
      ));
    }
    _selectedId = _targets.firstWhere((t) => !t.decoy).id;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _loop?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_running && !_paused && !_finished) _togglePause();
    }
  }

  void _start() {
    _seconds = _roundDuration;
    _elapsedMs = 0;
    _clock = Stopwatch()..start();
    _running = true;
    _paused = false;
    _finished = false;
    _loop?.cancel();
    _loop = Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (!mounted || !_running || _paused || _finished) return;
      final elapsed = _clock?.elapsedMilliseconds ?? 0;
      final remaining = _roundDuration - elapsed ~/ 1000;
      if (remaining <= 0) {
        _finish(false, 'TIME UP', 'The targets escaped. Take another run.');
        return;
      }
      setState(() {
        _elapsedMs = elapsed;
        _seconds = remaining;
      });
      _syncNativeTargets();
    });
  }

  double _targetX(_ArenaTarget target) {
    if (target.hitUntilMs > _elapsedMs && target.hitX != null) return target.hitX!;
    final speed = _levelConfig?.targetMoveSpeed ?? 1;
    final amplitude = target.moving ? .19 : .055;
    return target.x + math.sin(_elapsedMs / (target.moving ? 520 : 900) * speed + target.phase) * amplitude;
  }

  double _targetY(_ArenaTarget target) {
    if (target.hitUntilMs > _elapsedMs && target.hitY != null) return target.hitY!;
    final speed = _levelConfig?.targetMoveSpeed ?? 1;
    final amplitude = target.moving ? .10 : .035;
    return target.y + math.cos(_elapsedMs / (target.moving ? 650 : 1100) * speed + target.phase) * amplitude;
  }

  void _onArenaCreated(int viewId) {
    _arenaChannel = MethodChannel('bonk_rush/training_yard/$viewId');
    _syncNativeTargets();
  }

  void _syncNativeTargets() {
    final channel = _arenaChannel;
    if (channel == null || !mounted) return;
    final snapshot = _targets.map((target) => <String, Object>{
      'id': target.id,
      'type': target.nativeType,
      'x': _targetX(target) * .82,
      'y': _targetY(target) * .72,
      'z': .18,
      'scale': (target.boss ? .52 : .34) * _hitScale(target),
    }).toList(growable: false);
    channel.invokeMethod<void>('syncTargets', <String, Object>{'targets': snapshot});
  }

  double _hitScale(_ArenaTarget target) {
    if (target.hitUntilMs <= _elapsedMs) return 1;
    final progress = 1 - (target.hitUntilMs - _elapsedMs) / 220;
    return 1 + math.sin(progress * math.pi) * .72;
  }

  void _select(_ArenaTarget target) {
    if (!_running || _paused || _finished) return;
    setState(() {
      _selectedId = target.id;
      _feedback = target.decoy ? 'DECOY — DON'T HIT!' : 'LOCKED ON';
      _syncNativeTargets();
    });
  }

  void _bonk() {
    if (!_running || _paused || _finished || _elapsedMs < _hitLockedUntilMs) return;
    final targetIndex = _targets.indexWhere((t) => t.id == _selectedId);
    if (targetIndex < 0) return;
    final target = _targets[targetIndex];

    if (!_impactWindow) {
      _hitLockedUntilMs = _elapsedMs + 350;
      HapticFeedback.heavyImpact();
      _arenaChannel?.invokeMethod<void>('playFeedbackSound', <String, Object>{'kind': 'miss'});
      setState(() {
        _combo = 0;
        _lives--;
        _feedback = 'TOO EARLY / TOO LATE';
      });
      if (_lives <= 0) _finish(false, 'OUT OF LIVES', 'The yard won this round.');
      return;
    }

    if (target.decoy) {
      _hitLockedUntilMs = _elapsedMs + 350;
      HapticFeedback.heavyImpact();
      _arenaChannel?.invokeMethod<void>('playFeedbackSound', <String, Object>{'kind': 'decoy'});
      _missAtMs = _elapsedMs;
      setState(() {
        _score = math.max(0, _score - 100);
        _combo = 0;
        _lives--;
        _feedback = 'DECOY BONK  −100';
      });
      if (_lives <= 0) _finish(false, 'OUT OF LIVES', 'Watch the target markings.');
      return;
    }

    HapticFeedback.mediumImpact();
    _arenaChannel?.invokeMethod<void>('playImpactSound');
    _hitVideoUntilMs = _elapsedMs + 1050;
    _hitVideoSequence++;
    _impactX = _targetX(target);
    _impactY = _targetY(target);
    _impactAtMs = _elapsedMs;
    target.hitX = _impactX;

    target.hitY = _impactY;
    target.hitUntilMs = _elapsedMs + 220;
    _hitLockedUntilMs = _elapsedMs + 260;
    target.hp--;
    final bossStillStanding = target.boss && target.hp > 0;
    _bonks++;
    _combo++;
    _bestCombo = math.max(_bestCombo, _combo);
    final perfect = (_beat - _windowCenter).abs() <= _windowHalfWidth * .35;
    final points = (perfect ? 150 : 100) + (_combo ~/ 3) * 25;
    setState(() {
      _score += points;
      _perfect = perfect;
      
      _feedback = bossStillStanding
          ? 'BOSS DAMAGED  •  ${target.hp} LEFT'
          : perfect
              ? 'PERFECT BONK  +$points'
              : 'NICE BONK  +$points';
      if (_targets.where((t) => !t.decoy && t.id != target.id).isNotEmpty) {
        _selectedId = _targets.firstWhere((t) => !t.decoy && t.id != target.id).id;
      }
    });
    _syncNativeTargets();
    Future<void>.delayed(const Duration(milliseconds: 230), () {
      if (!mounted || _finished) return;
      final index = _targets.indexWhere((item) => item.id == target.id);
      if (index < 0) return;
      setState(() {
        if (!bossStillStanding) {
          _targets.removeAt(index);
          _spawnReplacement();
        } else {
          target.hitUntilMs = 0;
          target.hitX = null;
          target.hitY = null;
        }
        if (_targets.where((item) => !item.decoy).isEmpty) _spawnWave();
      });
      _syncNativeTargets();
    });
    if (_bonks >= _levelConfig!.requiredBonks) {
      _finish(true, 'YARD CLEARED!', 'You smashed the target quota.');
    }
  }

  void _spawnReplacement() {
    final angle = _random.nextDouble() * math.pi * 2;
    _targets.add(_ArenaTarget(
      id: _nextId++,
      x: math.cos(angle) * (.28 + _random.nextDouble() * .22),
      y: math.sin(angle) * (.22 + _random.nextDouble() * .12),
      phase: _random.nextDouble() * math.pi * 2,
      decoy: false,
    ));
  }

  Future<void> _finish(bool won, String title, String message) async {
    if (_finished) return;
    _loop?.cancel();
    _clock?.stop();
    _running = false;
    _finished = true;
    _won = won;
    _resultMessage = message;
    _feedback = title;
    if (won) await GameStorage.completeLevel(_level);
    if (mounted) setState(() {});
  }

  void _togglePause() {
    if (_finished || !_running) return;
    setState(() {
      _paused = !_paused;
      if (_paused) {
        _clock?.stop();
        _feedback = 'PAUSED';
      } else {
        _clock?.start();
        _feedback = 'BACK IN THE YARD';
      }
    });
  }

  Future<void> _restart({bool nextLevel = false}) async {
    _loop?.cancel();
    if (nextLevel && _won) {
      _level++;
      await GameStorage.selectLevel(_level);
    }
    _levelConfig = LevelGenerator.generate(_level, _seed);
    _score = _bonks = _combo = _bestCombo = 0;
    _lives = 3;
    _elapsedMs = 0;
    _hitLockedUntilMs = 0;
    _impactAtMs = -10000;
    _hitVideoUntilMs = -10000;
    _roundDuration = _levelConfig!.durationSeconds.ceil().clamp(35, 75).toInt();
    _seconds = _roundDuration;
    _nextId = 0;
    _perfect = false;
    _spawnWave();
    _syncNativeTargets();
    setState(() {
      _finished = false;
      _won = false;
      _paused = false;
      _feedback = 'FIGHT!';
    });
    _start();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: dark,
        body: Center(child: CircularProgressIndicator(color: yellow)),
      );
    }
    return Scaffold(
      backgroundColor: dark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (defaultTargetPlatform == TargetPlatform.android)
            Transform.translate(
              offset: _cameraShake,
              child: AndroidView(
                viewType: 'bonk_rush/training_yard',
                creationParamsCodec: const StandardMessageCodec(),
                onPlatformViewCreated: _onArenaCreated,
              ),
            )
          else
            const _FallbackArena(),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: .72),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: .78),
                    ],
                    stops: const [0, .22, .72, 1],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _topHud(),
                const Spacer(),
                _targetField(),
                const Spacer(),
                _bottomHud(),
              ],
            ),
          ),
          if (_paused) _pauseOverlay(),
          if (_finished) _resultOverlay(),
        ],
      ),
    );
  }

  Widget _topHud() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Row(
          children: [
            const Icon(Icons.bolt, color: yellow, size: 28),
            const SizedBox(width: 7),
            const Text('BONK RUSH',
                style: TextStyle(
                    color: yellow,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    fontSize: 17)),
            const Spacer(),
            _hudPill('LVL $_level'),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _togglePause,
              icon: const Icon(Icons.pause_rounded, color: Colors.white),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black54,
                side: const BorderSide(color: Colors.white24),
              ),
            ),
          ],
        ),
      );

  Widget _targetField() => SizedBox(
        height: MediaQuery.sizeOf(context).height * .43,
        child: LayoutBuilder(
          builder: (context, constraints) => Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ImpactBurstPainter(
                      x: constraints.maxWidth * (.5 + _impactX * .68),
                      y: constraints.maxHeight * (.5 - _impactY * .82),
                      ageMs: _elapsedMs - _impactAtMs,
                    ),
                  ),
                ),
              ),
              if (_elapsedMs < _hitVideoUntilMs)
                Positioned(
                  left: (constraints.maxWidth * (.5 + _impactX * .68) - 48)
                      .clamp(0.0, constraints.maxWidth - 96),
                  top: (constraints.maxHeight * (.5 - _impactY * .82) - 66)
                      .clamp(0.0, constraints.maxHeight - 132),
                  child: IgnorePointer(
                    child: SizedBox(
                      key: ValueKey('hit-video-$_hitVideoSequence'),
                      width: 96,
                      height: 132,
                      child: ChromaCatVideo(
                        video: 'bonking_cat.mp4',
                        loop: false,
                      ),
                    ),
                  ),
                ),
              for (final target in _targets)
                Positioned(
                  left: (constraints.maxWidth *
                              (.5 + _targetX(target) * .68) -
                          (target.boss ? 43 : 31))
                      .clamp(0.0, constraints.maxWidth - (target.boss ? 86 : 62)),
                  top: (constraints.maxHeight *
                              (.5 - _targetY(target) * .82) -
                          (target.boss ? 43 : 31))
                      .clamp(0.0, constraints.maxHeight - (target.boss ? 86 : 62)),
                  child: _targetButton(target),
                ),
            ],
          ),
        ),
      );

  Widget _targetButton(_ArenaTarget target) {
    final selected = target.id == _selectedId;
    final size = target.boss ? 86.0 : 62.0;
    final color = target.decoy
        ? const Color(0xFFE94B43)
        : target.boss
            ? const Color(0xFF9C5BDB)
            : yellow;
    return GestureDetector(
      onTap: () => _select(target),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .94),
          borderRadius: BorderRadius.circular(target.boss ? 18 : 15),
          border: Border.all(
              color: selected ? Colors.white : color.withValues(alpha: .55),
              width: selected ? 3.5 : 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: selected ? .65 : .25),
              blurRadius: selected ? 24 : 12,
              spreadRadius: selected ? 3 : 0,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              target.decoy
                  ? Icons.warning_amber_rounded
                  : target.boss
                      ? Icons.shield
                      : Icons.ads_click,
              color: Colors.black,
              size: target.boss ? 29 : 23,
            ),
            Text(
              target.decoy ? 'FAKE' : target.boss ? 'BOSS ${target.hp}' : target.moving ? 'MOVE' : 'BONK',
              style: const TextStyle(
                  color: Colors.black,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomHud() => Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _stat('TIME', '$_seconds'),
                _stat('SCORE', '$_score'),
                _stat('COMBO', 'x$_combo'),
                _stat('BONKS', '$_bonks'),
              ],
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                const Text('LIVES',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w900)),
                const SizedBox(width: 10),
                for (var i = 0; i < 3; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: Icon(Icons.favorite,
                        size: 18,
                        color: i < _lives ? const Color(0xFFFF4C55) : Colors.white24),
                  ),
                const Spacer(),
                Text(_impactWindow ? 'IMPACT NOW!' : 'WAIT FOR THE FLASH',
                    style: TextStyle(
                        color: _impactWindow ? yellow : Colors.white54,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1)),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 72,
              child: FilledButton(
                onPressed: _bonk,
                style: FilledButton.styleFrom(
                  backgroundColor: _impactWindow ? yellow : const Color(0xFF292930),
                  foregroundColor: _impactWindow ? Colors.black : Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                          color: _impactWindow ? Colors.white : yellow,
                          width: _impactWindow ? 2 : 1.5)),
                  elevation: _impactWindow ? 12 : 0,
                  shadowColor: yellow,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.gavel_rounded, size: 29),
                    const SizedBox(width: 12),
                    Text(_impactWindow ? 'BONK NOW!' : 'BONK',
                        style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(_feedback,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: _perfect ? yellow : Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2)),
          ],
        ),
      );

  Widget _stat(String label, String value) => Expanded(
        child: Column(
          children: [
            Text(label,
                style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1)),
            const SizedBox(height: 3),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900)),
          ],
        ),
      );

  Widget _hudPill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
            color: Colors.black54,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: yellow.withValues(alpha: .5))),
        child: Text(text,
            style: const TextStyle(
                color: yellow, fontSize: 11, fontWeight: FontWeight.w900)),
      );

  Widget _pauseOverlay() => ColoredBox(
        color: Colors.black.withValues(alpha: .78),
        child: Center(
          child: _panel(
            title: 'PAUSED',
            subtitle: 'The yard is waiting.',
            primary: 'RESUME',
            onPrimary: _togglePause,
            secondary: 'RESTART',
            onSecondary: () => _restart(),
          ),
        ),
      );

  Widget _resultOverlay() => ColoredBox(
        color: Colors.black.withValues(alpha: .84),
        child: Center(
          child: _panel(
            title: _won ? 'YARD CLEARED!' : 'RUN OVER',
            subtitle:
                '$_resultMessage\nSCORE $_score  •  BEST COMBO x$_bestCombo',
            primary: _won ? 'NEXT LEVEL' : 'TRY AGAIN',
            onPrimary: () => _restart(nextLevel: _won),
            secondary: 'REPLAY LEVEL',
            onSecondary: () => _restart(),
          ),
        ),
      );

  Widget _panel({
    required String title,
    required String subtitle,
    required String primary,
    required VoidCallback onPrimary,
    required String secondary,
    required VoidCallback onSecondary,
  }) =>
      Container(
        width: 320,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF17171D),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: yellow, width: 2),
          boxShadow: [
            BoxShadow(
                color: yellow.withValues(alpha: .18),
                blurRadius: 30,
                spreadRadius: 2)
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_finished)
              SizedBox(
                width: 116,
                height: 150,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: ChromaCatVideo(
                    video: _won ? 'clapping_cat.mp4' : 'bonking_cat.mp4',
                    loop: false,
                  ),
                ),
              )
            else
              const Icon(Icons.bolt, color: yellow, size: 42),
            const SizedBox(height: 8),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: yellow,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1)),
            const SizedBox(height: 10),
            Text(subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, height: 1.5)),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: onPrimary,
                style: FilledButton.styleFrom(
                    backgroundColor: yellow,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.all(15)),
                child: Text(primary,
                    style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
            ),
            TextButton(
                onPressed: onSecondary,
                child: Text(secondary,
                    style: const TextStyle(color: Colors.white70))),
          ],
        ),
      );
}


class _ImpactBurstPainter extends CustomPainter {
  const _ImpactBurstPainter({
    required this.x,
    required this.y,
    required this.ageMs,
  });

  final double x;
  final double y;
  final int ageMs;

  @override
  void paint(Canvas canvas, Size size) {
    if (ageMs < 0 || ageMs > 420) return;
    final progress = (ageMs / 420).clamp(0.0, 1.0).toDouble();
    final center = Offset(x, y);
    final fade = (1 - progress).toDouble();
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4 * fade + 1
      ..color = const Color(0xFFFFE500).withValues(alpha: fade);
    canvas.drawCircle(center, 12 + progress * 76, ring);
    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFFF8A00).withValues(alpha: fade * .9);
    canvas.drawCircle(center, 7 + progress * 42, inner);
    final spark = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3;
    for (var i = 0; i < 20; i++) {
      final angle = i * math.pi * 2 / 16;
      final distance = 15 + progress * (42 + (i % 4) * 9);
      final start = center +
          Offset(math.cos(angle) * distance, math.sin(angle) * distance);
      final end = start +
          Offset(math.cos(angle) * (8 * fade), math.sin(angle) * (8 * fade));
      spark.color = (i.isEven
              ? const Color(0xFFFFE500)
              : const Color(0xFFFF6B19))
          .withValues(alpha: fade);
      canvas.drawLine(start, end, spark);
      final shardCenter = center +
          Offset(math.cos(angle) * (24 + progress * 88),
              math.sin(angle) * (24 + progress * 88));
      final shard = Path()
        ..moveTo(shardCenter.dx, shardCenter.dy)
        ..lineTo(shardCenter.dx + math.cos(angle + .35) * (5 * fade + 1),
            shardCenter.dy + math.sin(angle + .35) * (5 * fade + 1))
        ..lineTo(shardCenter.dx + math.cos(angle - .25) * (2 * fade + 1),
            shardCenter.dy + math.sin(angle - .25) * (2 * fade + 1))
        ..close();
      canvas.drawPath(shard, Paint()
        ..color = (i % 3 == 0
                ? const Color(0xFFFF8A00)
                : const Color(0xFFFFE500))
            .withValues(alpha: fade));
    }
    final flamePaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 5; i++) {
      final dx = (i - 2) * (8 + progress * 4);
      final height = (18 + (i % 3) * 8) * (1 - progress * .7);
      final flame = Path()
        ..moveTo(center.dx + dx - 4 * fade, center.dy + 8)
        ..quadraticBezierTo(center.dx + dx - 10, center.dy - height * .35,
            center.dx + dx, center.dy - height)
        ..quadraticBezierTo(center.dx + dx + 10, center.dy - height * .35,
            center.dx + dx + 4 * fade, center.dy + 8)
        ..close();
      flamePaint.color = (i.isEven
              ? const Color(0xFFFF6B19)
              : const Color(0xFFFFE500))
          .withValues(alpha: fade * .72);
      canvas.drawPath(flame, flamePaint);
    }
    canvas.drawCircle(
        center.translate(0, -progress * 20),
        10 + progress * 34,
        Paint()..color = const Color(0xFF777777).withValues(alpha: fade * .12));
    final flash = Paint()
      ..color = Colors.white.withValues(alpha: (1 - progress * 5).clamp(0.0, .8).toDouble());
    canvas.drawCircle(center, 8 * (1 - progress * .65), flash);
  }

  @override
  bool shouldRepaint(covariant _ImpactBurstPainter oldDelegate) =>
      oldDelegate.ageMs != ageMs ||
      oldDelegate.x != x ||
      oldDelegate.y != y;
}

class _FallbackArena extends StatelessWidget {
  const _FallbackArena();

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _ArenaPainter(),
        child: const SizedBox.expand(),
      );
}

class _ArenaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF17191E);
    canvas.drawRect(Offset.zero & size, bg);
    final floor = Path()
      ..moveTo(size.width * .08, size.height * .48)
      ..lineTo(size.width * .92, size.height * .48)
      ..lineTo(size.width * 1.1, size.height)
      ..lineTo(-size.width * .1, size.height)
      ..close();
    canvas.drawPath(floor, Paint()..color = const Color(0xFF30343A));
    final grid = Paint()
      ..color = const Color(0x44FFE500)
      ..strokeWidth = 1;
    for (var i = 0; i < 12; i++) {
      final y = size.height * (.5 + i * .045);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final rail = Paint()
      ..color = const Color(0xFFFFE500)
      ..strokeWidth = 7
      ..style = PaintingStyle.stroke;
    canvas.drawRect(
        Rect.fromLTWH(size.width * .08, size.height * .22,
            size.width * .84, size.height * .31),
        rail);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
