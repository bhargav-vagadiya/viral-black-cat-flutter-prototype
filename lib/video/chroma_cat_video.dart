import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Plays one of the bundled clips through the native Android chroma-key
/// renderer. The native view owns decoding, looping, and GL resource cleanup.
class ChromaCatVideo extends StatelessWidget {
  const ChromaCatVideo({
    required this.video,
    this.loop = true,
    super.key,
  });

  final String video;
  final bool loop;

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
      creationParams: <String, Object>{
        'video': video,
        'loop': loop,
      },
      creationParamsCodec: const StandardMessageCodec(),
    );
  }
}
