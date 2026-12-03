import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

@immutable
class CatPlaybackSnapshot {
  const CatPlaybackSnapshot({
    this.prepared = false,
    this.playing = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.cycle = 0,
  });

  final bool prepared;
  final bool playing;
  final Duration position;
  final Duration duration;
  final int cycle;

  Duration get cyclePosition => position;
  bool get hasValidClock => prepared && duration > Duration.zero;
}

/// Polls the actual Android MediaPlayer clock; it never creates another player.
class ChromaCatVideoController extends ChangeNotifier {
  static const _pollInterval = Duration(milliseconds: 33);

  MethodChannel? _channel;
  Timer? _poller;
  bool _disposed = false;
  int _cycle = 0;
  int _lastPositionMs = -1;
  CatPlaybackSnapshot _snapshot = const CatPlaybackSnapshot();

  CatPlaybackSnapshot get snapshot => _snapshot;
  bool get isReady => _snapshot.hasValidClock;
  int get videoCycle => _snapshot.cycle;

  void attach(int viewId) {
    if (_disposed) return;
    _poller?.cancel();
    _channel = MethodChannel('viral_black_cat/chroma_video/$viewId');
    _cycle = 0;
    _lastPositionMs = -1;
    _snapshot = const CatPlaybackSnapshot();
    _poller = Timer.periodic(_pollInterval, (_) => refresh());
    refresh();
  }

  Future<void> refresh() async {
    final channel = _channel;
    if (_disposed || channel == null) return;
    try {
      final raw = await channel.invokeMapMethod<String, dynamic>(
        'getPlaybackSnapshot',
      );
      if (_disposed || raw == null || channel != _channel) return;

      final positionMs = (raw['positionMs'] as num?)?.toInt() ?? 0;
      final durationMs = (raw['durationMs'] as num?)?.toInt() ?? 0;
      final prepared = raw['prepared'] == true;
      final playing = raw['playing'] == true;

      // A backward jump marks MediaPlayer's transition to the next loop.
      if (_lastPositionMs >= 0 && positionMs + 100 < _lastPositionMs) {
        _cycle++;
      }
      _lastPositionMs = positionMs;

      final next = CatPlaybackSnapshot(
        prepared: prepared && durationMs > 0,
        playing: playing,
        position: Duration(milliseconds: positionMs),
        duration: Duration(milliseconds: durationMs),
        cycle: _cycle,
      );
      if (next.prepared != _snapshot.prepared ||
          next.playing != _snapshot.playing ||
          next.position != _snapshot.position ||
          next.duration != _snapshot.duration ||
          next.cycle != _snapshot.cycle) {
        _snapshot = next;
        notifyListeners();
      }
    } on PlatformException {
      if (!_disposed && _snapshot.prepared) {
        _snapshot = const CatPlaybackSnapshot();
        notifyListeners();
      }
    }
  }

  Future<void> pause() async {
    await _channel?.invokeMethod<void>('pause');
    await refresh();
  }

  Future<void> resume() async {
    await _channel?.invokeMethod<void>('resume');
    await refresh();
  }

  void detach() {
    _poller?.cancel();
    _poller = null;
    _channel = null;
    _lastPositionMs = -1;
    _cycle = 0;
    _snapshot = const CatPlaybackSnapshot();
  }

  @override
  void dispose() {
    _disposed = true;
    detach();
    super.dispose();
  }
}

/// Plays a bundled clip through the native Android chroma-key renderer.
class ChromaCatVideo extends StatelessWidget {
  const ChromaCatVideo({
    required this.video,
    this.loop = true,
    this.controller,
    super.key,
  });

  final String video;
  final bool loop;
  final ChromaCatVideoController? controller;

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return const ColoredBox(
        color: Color(0xFF202027),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'The chroma-key video renderer is currently Android-only.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return AndroidView(
      key: ValueKey('$video-$loop'),
      viewType: 'viral_black_cat/chroma_video',
      creationParams: <String, Object>{'video': video, 'loop': loop},
      creationParamsCodec: const StandardMessageCodec(),
      onPlatformViewCreated: controller?.attach,
    );
  }
}
