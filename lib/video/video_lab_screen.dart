import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../game/flame_demo.dart';

class VideoLabScreen extends StatefulWidget {
  const VideoLabScreen({super.key});

  @override
  State<VideoLabScreen> createState() => _VideoLabScreenState();
}

class _VideoLabScreenState extends State<VideoLabScreen> {
  VideoPlayerController? _controller;
  bool _showGameOverlay = true;
  bool _showOriginal = true;
  String _asset = 'assets/videos/bonking_cat.mp4';
  String? _assetError;
  int _loadToken = 0;

  Future<void> _loadClip() async {
    final token = ++_loadToken;
    final old = _controller;
    _controller = null;
    await old?.dispose();
    final controller = VideoPlayerController.asset(_asset);
    try {
      await controller.initialize();
      await controller.setLooping(_asset.contains('bonking'));
      await controller.play();
      if (!mounted || token != _loadToken) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _assetError = null;
      });
    } catch (error) {
      await controller.dispose();
      if (!mounted || token != _loadToken) return;
      setState(() => _assetError = 'Missing video asset: $_asset\n$error');
    }
  }

  @override
  void initState() {
    super.initState();
    _loadClip();
  }

  @override
  void dispose() {
    _loadToken++;
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      appBar: AppBar(
        title: const Text('VIRAL BLACK CAT LAB'),
        actions: [
          IconButton(
            tooltip: 'Toggle Flame test overlay',
            onPressed: () => setState(() => _showGameOverlay = !_showGameOverlay),
            icon: const Icon(Icons.videogame_asset),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'assets/videos/bonking_cat.mp4', label: Text('Bonking')),
              ButtonSegment(value: 'assets/videos/clapping_cat.mp4', label: Text('Clapping')),
            ],
            selected: {_asset},
            onSelectionChanged: (value) {
              setState(() => _asset = value.first);
              _loadClip();
            },
          ),
          const SizedBox(height: 12),
          AspectRatio(
            aspectRatio: 9 / 16,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Color(0xFF34343D)),
                  if (controller != null && controller.value.isInitialized)
                    FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox(
                        width: controller.value.size.width,
                        height: controller.value.size.height,
                        child: VideoPlayer(controller),
                      ),
                    )
                  else
                    Center(child: Text(_assetError ?? 'Loading original video…', textAlign: TextAlign.center)),
                  if (_showGameOverlay) const IgnorePointer(child: FlameDemo()),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: controller == null ? null : () {
                            setState(() {
                              controller.value.isPlaying ? controller.pause() : controller.play();
                            });
                          },
                          icon: Icon(controller?.value.isPlaying == true ? Icons.pause : Icons.play_arrow),
                        ),
                        if (controller != null)
                          Expanded(child: VideoProgressIndicator(controller, allowScrubbing: true))
                        else
                          const Expanded(child: LinearProgressIndicator()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('Chroma-key experiment enabled'),
            subtitle: const Text('Reserved for a verified video-texture renderer bridge; not active yet.'),
            value: !_showOriginal,
            onChanged: (value) => setState(() => _showOriginal = !value),
          ),
          const Text(
            'Current stage: validate raw video playback first. The chroma-key switch is deliberately marked as a placeholder until the renderer can sample the decoded video pixels.',
            style: TextStyle(color: Colors.amber),
          ),
        ],
      ),
    );
  }
}
