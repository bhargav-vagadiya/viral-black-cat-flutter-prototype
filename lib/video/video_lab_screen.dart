import 'package:flutter/material.dart';

import 'chroma_cat_video.dart';

class VideoLabScreen extends StatefulWidget {
  const VideoLabScreen({super.key});

  @override
  State<VideoLabScreen> createState() => _VideoLabScreenState();
}

class _VideoLabScreenState extends State<VideoLabScreen> {
  final ChromaCatVideoController _videoController = ChromaCatVideoController();
  static const _bonking = 'bonking_cat.mp4';
  static const _clapping = 'clapping_cat.mp4';

  String _selectedVideo = _bonking;
  String _background = 'checkerboard';

  bool get _isBonking => _selectedVideo == _bonking;

  @override
  void dispose() {
    _videoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playbackLabel = _isBonking
        ? 'BONKING CAT • CONTINUOUS LOOP'
        : 'CLAPPING CAT • PLAYS ONCE';

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'BLACK CAT VIDEO LAB',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.1),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          children: [
            const Text(
              'VIDEO PROTOTYPE',
              style: TextStyle(
                color: Color(0xFFFFE500),
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Validate the original cat videos before building the game.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
            ),
            const SizedBox(height: 18),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment<String>(
                  value: _bonking,
                  icon: Icon(Icons.loop),
                  label: Text('BONKING CAT'),
                ),
                ButtonSegment<String>(
                  value: _clapping,
                  icon: Icon(Icons.celebration),
                  label: Text('CLAPPING CAT'),
                ),
              ],
              selected: {_selectedVideo},
              onSelectionChanged: (selection) {
                setState(() => _selectedVideo = selection.first);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    playbackLabel,
                    style: const TextStyle(
                      color: Color(0xFFFFE500),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                const Icon(Icons.circle, color: Colors.greenAccent, size: 9),
                const SizedBox(width: 5),
                const Text(
                  'AUTO PLAY',
                  style: TextStyle(fontSize: 10, color: Colors.white70),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AspectRatio(
              aspectRatio: 9 / 16,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _PreviewBackground(mode: _background),
                    ChromaCatVideo(
                      key: ValueKey(_selectedVideo),
                      video: _selectedVideo,
                      loop: _isBonking,
                      controller: _videoController,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'PREVIEW BACKGROUND',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white70,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Checkerboard'),
                  selected: _background == 'checkerboard',
                  onSelected: (_) =>
                      setState(() => _background = 'checkerboard'),
                ),
                ChoiceChip(
                  label: const Text('Dark'),
                  selected: _background == 'dark',
                  onSelected: (_) => setState(() => _background = 'dark'),
                ),
                ChoiceChip(
                  label: const Text('Yellow'),
                  selected: _background == 'yellow',
                  onSelected: (_) => setState(() => _background = 'yellow'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const _InfoRow(
              icon: Icons.video_library_outlined,
              title: 'Original MP4 files',
              detail: '720 × 1280 • 30 FPS • no re-encoding',
            ),
            const _InfoRow(
              icon: Icons.auto_awesome,
              title: 'Native chroma key',
              detail: 'Android OpenGL ES renderer with green spill reduction',
            ),
            const _InfoRow(
              icon: Icons.memory,
              title: 'Playback lifecycle',
              detail: 'Renderer and player are released when the view closes',
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewBackground extends StatelessWidget {
  const _PreviewBackground({required this.mode});

  final String mode;

  @override
  Widget build(BuildContext context) {
    if (mode == 'dark') {
      return const ColoredBox(color: Color(0xFF17171D));
    }
    if (mode == 'yellow') {
      return const ColoredBox(color: Color(0xFFFFE500));
    }
    return CustomPaint(painter: _CheckerboardPainter());
  }
}

class _CheckerboardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cell = 24.0;
    final light = Paint()..color = const Color(0xFF777780);
    final dark = Paint()..color = const Color(0xFF34343C);
    for (double y = 0; y < size.height; y += cell) {
      for (double x = 0; x < size.width; x += cell) {
        final isLight = ((x ~/ cell) + (y ~/ cell)).isEven;
        canvas.drawRect(
          Rect.fromLTWH(x, y, cell, cell),
          isLight ? light : dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CheckerboardPainter oldDelegate) => false;
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: const Color(0xFFFFE500), size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}
