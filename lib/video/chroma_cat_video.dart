import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ChromaCatVideo extends StatelessWidget {
  const ChromaCatVideo({required this.video, this.loop = true, super.key});
  final String video;
  final bool loop;

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return const ColoredBox(
        color: Color(0xFF202027),
        child: Center(child: Text('Native chroma-key playback is currently Android-only.', textAlign: TextAlign.center)),
      );
    }
    return AndroidView(
      key: ValueKey('$video-$loop'),
      viewType: 'viral_black_cat/chroma_video',
      creationParams: <String, Object>{'video': video, 'loop': loop},
      creationParamsCodec: const StandardMessageCodec(),
    );
  }
}
