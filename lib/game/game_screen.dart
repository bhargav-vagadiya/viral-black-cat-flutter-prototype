import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'logic/game_storage.dart';
import 'logic/level_generator.dart';
import 'models/challenge_type.dart';
import 'models/impact_window.dart';
import 'models/level_config.dart';
import '../video/chroma_cat_video.dart';
import 'calibration_screen.dart';
import 'booster_shop_screen.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _Target {
  _Target({required this.id, required this.kind, required this.x, required this.y, this.hp = 1, this.phase = 0});
  final int id;
  final String kind;
  final double x, y, phase;
  int hp;
  bool get isDecoy => kind == 'decoy';
  bool get isBoss => kind == 'boss';
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  static const yellow = Color(0xFFFFE500);
  final _video = ChromaCatVideoController();
  final _usedWindows = <String>{};
  final _targets = <_Target>[];
  Timer? _ticker;
  Stopwatch? _stopwatch;
  LevelConfig? _config;
  List<ImpactWindow> _windows = [];
  int _level = 1, _seed = 0, _selectedId = -1, _nextTargetId = 0;
  int _seconds = 30, _score = 0, _combo = 0, _bestCombo = 0, _hits = 0, _misses = 0;
  int _doublePair = 0, _elapsedMs = 0;
  int _timeBonusSeconds = 0;
  bool _lastVideoReady = false;
  bool _lastVideoPlaying = false;
  bool _loading = true, _playing = false, _paused = false, _finished = false, _won = false, _showClapping = false;
  bool _slow = false, _aim = false;
  double _slowRemaining = 0, _aimRemaining = 0;
  final _boosterCounts = <String, int>{};
  final _usedBoosters = <String>{};
  String _feedback = 'READY TO BONK', _message = 'Select a target and BONK on axe impact.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _video.addListener(_onVideoChanged);
    _initialize();
  }

  void _onVideoChanged() {
    final ready = _video.isReady;
    final playing = _video.snapshot.playing;
    if (ready != _lastVideoReady || playing != _lastVideoPlaying) {
      _lastVideoReady = ready;
      _lastVideoPlaying = playing;
      if (mounted) setState(() {});
    }
  }

  Future<void> _initialize() async {
    final values = await Future.wait([
      GameStorage.selectedLevel(),
      GameStorage.campaignSeed(),
      GameStorage.impactWindows(),
      GameStorage.boosterCount('SlowMotion'),
      GameStorage.boosterCount('MegaBonk'),
      GameStorage.boosterCount('AutoAim'),
      GameStorage.boosterCount('ExtraTime'),
    ]);
    if (!mounted) return;
    _level = values[0] as int;
    _seed = values[1] as int;
    _windows = values[2] as List<ImpactWindow>;
    _boosterCounts.addAll({
      'SlowMotion': values[3] as int,
      'MegaBonk': values[4] as int,
      'AutoAim': values[5] as int,
      'ExtraTime': values[6] as int,
    });
    _config = LevelGenerator.generate(_level, _seed);
    _seconds = _config!.durationSeconds.ceil();
    _spawnTargets();
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _video.removeListener(_onVideoChanged);
    _video.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && _playing && !_paused) _togglePause();
  }

  void _spawnTargets() {
    final c = _config!;
    _targets.clear();
    for (var i = 0; i < c.normalTargetCount; i++) {
      final p = i < c.spawnPositions.length ? c.spawnPositions[i] : const SpawnPosition(0, 0);
      _targets.add(_Target(id: _nextTargetId++, kind: 'normal', x: p.x, y: p.y, phase: c.challenge == ChallengeType.doubleTrouble ? (i == 0 ? 0 : math.pi) : i * 1.7));
    }
    if (c.hasBoss) _targets.add(_Target(id: _nextTargetId++, kind: 'boss', x: 0, y: 0.08, hp: 3));
    for (var i = 0; i < c.decoyCount; i++) {
      final angle = (i + 1) * 2.399;
      _targets.add(_Target(id: _nextTargetId++, kind: 'decoy', x: math.cos(angle) * .55, y: math.sin(angle) * .34));
    }
    _selectedId = _targets.where((t) => !t.isDecoy).firstOrNull?.id ?? -1;
  }

  double _targetX(_Target target) {
    final moving = _config!.challenge == ChallengeType.targetSwarm || _config!.challenge == ChallengeType.mosquitoRush || _config!.challenge == ChallengeType.doubleTrouble;
    if (!moving || target.kind != 'normal') return target.x;
    final speed = _config!.targetMoveSpeed * ( _config!.challenge == ChallengeType.mosquitoRush ? 1.65 : _config!.challenge == ChallengeType.doubleTrouble ? 1.25 : 1.0) * (_slow ? .5 : 1.0);
    return target.x + math.sin(_elapsedMs / 1000 * speed + target.phase) * .045;
  }

  double _targetY(_Target target) {
    final moving = _config!.challenge == ChallengeType.targetSwarm || _config!.challenge == ChallengeType.mosquitoRush || _config!.challenge == ChallengeType.doubleTrouble;
    if (!moving || target.kind != 'normal') return target.y;
    final speed = _config!.targetMoveSpeed * (_slow ? .5 : 1.0);
    return target.y + math.cos(_elapsedMs / 1300 * speed + target.phase) * .025;
  }

  void _start() {
    if (_windows.isEmpty || !_video.isReady || !_video.snapshot.playing) return;
    _ticker?.cancel();
    _stopwatch = Stopwatch()..start();
    _elapsedMs = 0;
    _timeBonusSeconds = 0;
    _usedWindows.clear();
    _usedBoosters.clear();
    _slow = _aim = false;
    _slowRemaining = _aimRemaining = 0;
    _hits = _misses = _score = _combo = _bestCombo = _doublePair = 0;
    _seconds = _config!.durationSeconds.ceil();
    _finished = _won = _paused = false;
    _playing = true;
    setState(() { _feedback = 'GO!'; _message = _instruction(); });
    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) => _tick());
  }

  String _instruction() {
    switch (_config!.challenge) {
      case ChallengeType.targetSwarm: return 'A swarm is coming — choose carefully.';
      case ChallengeType.mosquitoRush: return 'Tiny, speedy targets. Stay sharp!';
      case ChallengeType.doubleTrouble: return 'Hit both targets in rhythm for a bonus.';
      case ChallengeType.bossTarget: return 'The boss takes three successful hits.';
      case ChallengeType.comboFrenzy: return 'Every third bonk earns a bonus.';
      case ChallengeType.fakeTargets: return 'Avoid targets marked FAKE.';
      case ChallengeType.fakeBonk: return 'Some BONK targets are impostors.';
      case ChallengeType.singleTarget: return 'Select a target, then BONK on axe impact.';
    }
  }

  int _findWindow(double time) {
    for (var i = 0; i < _windows.length; i++) {
      final w = _windows[i];
      final center = (w.perfectStartSeconds + w.perfectEndSeconds) / 2;
      var half = _config!.reactionWindowSeconds / 2;
      if (_aim) half *= 1.5;
      final start = math.max(w.startSeconds, center - half);
      final end = math.min(w.endSeconds, center + half);
      if (time >= start && time <= end) return i;
    }
    return -1;
  }

  void _tick() {
    if (!mounted || !_playing || _paused) return;
    final clock = _video.snapshot;
    if (!clock.hasValidClock || !clock.playing) {
      _finish(false, 'CAT VIDEO STOPPED', 'The video clock stopped. Retry when playback is restored.');
      return;
    }
    final elapsed = _stopwatch?.elapsedMilliseconds ?? 0;
    _elapsedMs = elapsed;
    final remaining = (_config!.durationSeconds + _timeBonusSeconds - elapsed / 1000).ceil();
    if (remaining <= 0) {
      _seconds = 0;
      _finish(false, "TIME'S UP!", 'The bonking cat keeps going. Try again.');
      return;
    }
    final time = clock.position.inMicroseconds / Duration.microsecondsPerSecond;
    final clipLength = clock.duration.inMicroseconds / Duration.microsecondsPerSecond;
    final cycleTime = clipLength > 0 ? time % clipLength : time;
    final windowIndex = _findWindow(cycleTime);
    final activeKey = windowIndex < 0 ? '' : '${clock.cycle}:$windowIndex';
    if (_activeWindowKey.isNotEmpty && _activeWindowKey != activeKey && !_usedWindows.contains(_activeWindowKey)) {
      _misses++;
      _combo = 0;
      _feedback = 'MISSED SWING!';
    }
    _activeWindowKey = activeKey;
    _slowRemaining = math.max(0, _slowRemaining - .05);
    _aimRemaining = math.max(0, _aimRemaining - .05);
    if (_slowRemaining == 0) { _slow = false; }
    if (_aimRemaining == 0) _aim = false;
    if (mounted) setState(() {
      _seconds = remaining;
      if (windowIndex >= 0 && _feedback != 'NOW!') _feedback = 'NOW!';
    });
  }

  String _activeWindowKey = '';

  void _bonk() {
    if (!_playing || _paused || _finished) return;
    final clock = _video.snapshot;
    if (!clock.hasValidClock) return;
    final length = clock.duration.inMicroseconds / Duration.microsecondsPerSecond;
    final time = clock.position.inMicroseconds / Duration.microsecondsPerSecond;
    final cycleTime = length > 0 ? time % length : time;
    final index = _findWindow(cycleTime);
    if (index < 0) {
      setState(() { _combo = 0; _doublePair = 0; _feedback = 'MISS!'; });
      return;
    }
    final key = '${clock.cycle}:$index';
    if (_usedWindows.contains(key)) {
      setState(() { _combo = 0; _doublePair = 0; _feedback = 'ALREADY BONKED!'; });
      return;
    }
    final targetIndex = _targets.indexWhere((t) => t.id == _selectedId);
    if (targetIndex < 0) {
      setState(() => _feedback = 'SELECT A TARGET!');
      return;
    }
    final target = _targets[targetIndex];
    _usedWindows.add(key);
    final window = _windows[index];
    final perfect = cycleTime >= window.perfectStartSeconds && cycleTime <= window.perfectEndSeconds;
    if (target.isDecoy) {
      _targets.removeAt(targetIndex);
      _spawnReplacement('decoy');
      _selectedId = _targets.where((t) => !t.isDecoy).firstOrNull?.id ?? -1;
      setState(() { _score = math.max(0, _score - 75); _misses++; _combo = 0; _doublePair = 0; _feedback = 'FAKE TARGET! -75'; });
      return;
    }
    target.hp--;
    if (target.hp <= 0) {
      _targets.removeAt(targetIndex);
      if (target.isBoss) {
        _targets.add(_Target(id: _nextTargetId++, kind: 'boss', x: 0, y: .08, hp: 3));
      } else {
        _spawnReplacement(target.kind);
      }
    }
    _hits++;
    _combo++;
    _bestCombo = math.max(_bestCombo, _combo);
    var points = perfect ? 100 : 50;
    if (_config!.challenge == ChallengeType.comboFrenzy && _combo % 3 == 0) points += 75;
    if (_config!.challenge == ChallengeType.doubleTrouble) {
      _doublePair++;
      if (_doublePair >= 2) { points += 50; _doublePair = 0; }
    }
    _score += points;
    setState(() => _feedback = target.isBoss && target.hp > 0 ? 'BOSS HIT! ${target.hp} LEFT' : (perfect ? 'PERFECT BONK! +$points' : 'GOOD BONK! +$points'));
    if (_hits >= _config!.requiredBonks) _finish(true, 'LEVEL COMPLETE!', 'Clapping cat celebration!');
  }

  void _spawnReplacement(String kind) {
    if (kind == 'decoy' && _config!.decoyCount == 0) return;
    final random = math.Random(_config!.seed ^ ((_nextTargetId + 1) * 7919));
    final x = -.65 + random.nextDouble() * 1.3;
    final y = -.4 + random.nextDouble() * .9;
    _targets.add(_Target(id: _nextTargetId++, kind: kind, x: x, y: y, hp: kind == 'boss' ? 3 : 1));
  }

  Future<void> _useBooster(String type) async {
    if (!_playing || _paused || _usedBoosters.contains(type) || (_boosterCounts[type] ?? 0) <= 0) return;
    if (type == 'MegaBonk' && !_targets.any((t) => t.kind == 'normal')) return;
    if (!await GameStorage.consumeBooster(type)) return;
    _boosterCounts[type] = (_boosterCounts[type] ?? 1) - 1;
    _usedBoosters.add(type);
    setState(() {
      switch (type) {
        case 'SlowMotion':
          _slow = true; _slowRemaining = 8;
          _feedback = 'TARGETS SLOWED!';
          break;
        case 'AutoAim':
          _aim = true; _aimRemaining = 8;
          final target = _targets.where((t) => !t.isDecoy).firstOrNull;
          if (target != null) _selectedId = target.id;
          _feedback = 'AIM ASSIST ON!';
          break;
        case 'ExtraTime':
          _timeBonusSeconds += 10; _feedback = '+10 SECONDS!';
          break;
        case 'MegaBonk':
          final normal = _targets.where((t) => t.kind == 'normal').length;
          _targets.removeWhere((t) => t.kind == 'normal');
          _score += normal * 100;
          _hits += math.min(normal, math.max(0, _config!.requiredBonks - _hits));
          _spawnTargetsForMega();
          _feedback = 'MEGA BONK!';
          break;
      }
    });
    if (_hits >= _config!.requiredBonks) _finish(true, 'LEVEL COMPLETE!', 'Clapping cat celebration!');
  }

  void _spawnTargetsForMega() {
    for (var i = 0; i < _config!.normalTargetCount; i++) {
      final p = i < _config!.spawnPositions.length ? _config!.spawnPositions[i] : const SpawnPosition(0, 0);
      _targets.add(_Target(id: _nextTargetId++, kind: 'normal', x: p.x, y: p.y));
    }
    _selectedId = _targets.where((t) => !t.isDecoy).firstOrNull?.id ?? -1;
  }

  void _togglePause() {
    if (!_playing || _finished) return;
    setState(() => _paused = !_paused);
    if (_paused) {
      _stopwatch?.stop();
      _video.pause();
      _feedback = 'PAUSED';
    } else {
      _stopwatch?.start();
      _video.resume();
      _feedback = 'GO!';
    }
  }

  Future<void> _finish(bool won, String title, String message) async {
    if (_finished) return;
    _ticker?.cancel();
    _stopwatch?.stop();
    _playing = false;
    _paused = false;
    _finished = true;
    _won = won;
    _message = message;
    _feedback = title;
    if (!won && _activeWindowKey.isNotEmpty && !_usedWindows.contains(_activeWindowKey)) _misses++;
    if (won) await GameStorage.completeLevel(_level);
    if (mounted) setState(() => _showClapping = won);
  }

  Future<void> _retry() async {
    setState(() {
      _finished = false; _won = false; _showClapping = false;
      _playing = false; _paused = false; _activeWindowKey = '';
      _targets.clear(); _spawnTargets();
      _feedback = 'READY TO BONK'; _message = _instruction();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final c = _config!;
    final calibrationReady = _windows.isNotEmpty;
    return Scaffold(
      backgroundColor: const Color(0xFF101014),
      body: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(children: [
            IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back)),
            const Expanded(child: Text('VIRAL BLACK CAT', style: TextStyle(color: yellow, fontWeight: FontWeight.w900, letterSpacing: 1.2))),
            IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BoosterShopScreen())), icon: const Icon(Icons.shopping_bag_outlined)),
            Text('LEVEL $_level', style: const TextStyle(fontWeight: FontWeight.w800)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            _stat('TIME', '$_seconds s'), _stat('SCORE', '$_score'), _stat('COMBO', 'x$_combo'), _stat('BONKS', '$_hits/${c.requiredBonks}'),
          ]),
        ),
        Expanded(
          child: LayoutBuilder(builder: (context, constraints) {
            final videoHeight = constraints.maxHeight;
            final videoWidth = videoHeight * 9 / 16;
            final videoLeft = (constraints.maxWidth - videoWidth) / 2;
            return Stack(children: [
              Positioned.fill(child: Center(child: SizedBox(
                height: videoHeight, width: videoHeight * 9 / 16,
                child: ChromaCatVideo(video: _showClapping ? 'clapping_cat.mp4' : 'bonking_cat.mp4', loop: !_showClapping, controller: _video),
              ))),
              for (final target in _targets)
                Positioned(
                  left: videoLeft + (videoWidth * (.5 + _targetX(target) * .43)).clamp(0, videoWidth - 88),
                  top: (videoHeight * (.5 - _targetY(target) * .43)).clamp(0, videoHeight - 88),
                  child: GestureDetector(
                    onTap: !_playing || _paused || _finished ? null : () => setState(() => _selectedId = target.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 100),
                      width: target.isBoss ? 84 : c.challenge == ChallengeType.mosquitoRush ? 48 : 68, height: target.isBoss ? 84 : c.challenge == ChallengeType.mosquitoRush ? 48 : 68,
                      decoration: BoxDecoration(
                        color: target.isDecoy ? const Color(0xFFE84A3C) : target.isBoss ? const Color(0xFF8748D8) : (_aim && _selectedId == target.id ? const Color(0xFF20E8FF) : yellow),
                        shape: BoxShape.circle,
                        border: Border.all(color: _selectedId == target.id ? Colors.white : Colors.black54, width: _selectedId == target.id ? 4 : 2),
                        boxShadow: [BoxShadow(color: yellow.withValues(alpha: _selectedId == target.id ? .55 : .15), blurRadius: 16)],
                      ),
                      child: Center(child: Text(target.isDecoy ? (c.challenge == ChallengeType.fakeBonk ? 'BONK' : 'FAKE') : target.isBoss ? 'BOSS\n${target.hp}' : 'BONK',
                        textAlign: TextAlign.center, style: const TextStyle(color: Colors.black, fontSize: 11, fontWeight: FontWeight.w900))),
                    ),
                  ),
                ),
              if (!_playing && !_finished)
                Center(child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .78), borderRadius: BorderRadius.circular(16), border: Border.all(color: yellow)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(calibrationReady ? 'READY?' : 'TIMING NOT CALIBRATED', style: const TextStyle(color: yellow, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 6),
                    Text(calibrationReady ? 'Tap start when the cat video is ready.' : 'Calibrate each swing before playing.', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                    if (!calibrationReady) TextButton(onPressed: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => const CalibrationScreen()));
                      final updated = await GameStorage.impactWindows();
                      if (mounted) setState(() => _windows = updated);
                    }, child: const Text('OPEN TIMING CALIBRATION')),
                  ]),
                )),
              if (_finished)
                Center(child: Container(
                  margin: const EdgeInsets.all(28), padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: .86), borderRadius: BorderRadius.circular(20), border: Border.all(color: yellow, width: 2)),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_feedback, textAlign: TextAlign.center, style: const TextStyle(color: yellow, fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 8), Text('SCORE $_score • ACCURACY ${(_hits + _misses) == 0 ? 0 : (_hits * 100 / (_hits + _misses)).round()}% • BEST COMBO x$_bestCombo', textAlign: TextAlign.center),
                    const SizedBox(height: 12), Text(_message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                    const SizedBox(height: 14), ElevatedButton(onPressed: _won ? () => Navigator.pop(context) : _retry, child: Text(_won ? 'CONTINUE' : 'RETRY')),
                  ]),
                )),
            ]);
          }),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          child: Column(children: [
            Text(_feedback, style: const TextStyle(color: yellow, fontWeight: FontWeight.w900, fontSize: 17)),
            Text(_message, maxLines: 2, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60, fontSize: 11)),
            const SizedBox(height: 8),
            Wrap(alignment: WrapAlignment.center, spacing: 6, children: [
              _booster('SlowMotion', 'SLOW', '50% • 8s'),
              _booster('MegaBonk', 'MEGA', 'Clear normals'),
              _booster('AutoAim', 'AIM', '1.5x • 8s'),
              _booster('ExtraTime', '+10 SEC', 'Add time'),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: _playing ? _togglePause : null, child: Text(_paused ? 'RESUME' : 'PAUSE'))),
              const SizedBox(width: 8),
              Expanded(flex: 2, child: ElevatedButton(
                onPressed: _playing ? _bonk : (_finished ? null : (_windows.isNotEmpty && _video.isReady && _video.snapshot.playing ? _start : null)),
                style: ElevatedButton.styleFrom(backgroundColor: yellow, foregroundColor: Colors.black),
                child: Text(_playing ? 'BONK!' : 'START LEVEL', style: const TextStyle(fontWeight: FontWeight.w900)),
              )),
            ]),
            if (!_playing && !_finished && _windows.isNotEmpty && (!_video.isReady || !_video.snapshot.playing))
              const Text('Waiting for cat video...', style: TextStyle(color: Colors.orangeAccent, fontSize: 10)),
          ]),
        ),
      ])),
    );
  }

  Widget _stat(String label, String value) => Column(children: [
    Text(label, style: const TextStyle(color: Colors.white38, fontSize: 9)),
    Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
  ]);

  Widget _booster(String type, String label, String detail) {
    final used = _usedBoosters.contains(type);
    final count = _boosterCounts[type] ?? 0;
    return OutlinedButton(
      onPressed: _playing && !_paused && !used && count > 0 ? () => _useBooster(type) : null,
      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), side: BorderSide(color: used ? Colors.white12 : yellow.withValues(alpha: .5))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('$label x$count', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900)),
        Text(used ? 'USED' : detail, style: const TextStyle(fontSize: 8)),
      ]),
    );
  }
}
