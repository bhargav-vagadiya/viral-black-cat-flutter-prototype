import 'package:flutter/material.dart';
import 'game/booster_shop_screen.dart';
import 'game/calibration_screen.dart';
import 'game/level_selection_screen.dart';
import 'video/chroma_cat_video.dart';
import 'game/training_yard_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  static const yellow = Color(0xFFFFE500);
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF101014),
    body: SafeArea(child: Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _HomeGrid())),
      SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 18),
              const Icon(Icons.bolt, color: yellow, size: 64),
              const SizedBox(height: 10),
              const Text('VIRAL BLACK CAT', textAlign: TextAlign.center,
                style: TextStyle(color: yellow, fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 2)),
              const Text('TIMING BONK', textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 4)),
              const SizedBox(height: 28),
              SizedBox(height: 250, child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: const ChromaCatVideo(video: 'bonking_cat.mp4', loop: true),
              )),
              const SizedBox(height: 28),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TrainingYardScreen())),
                icon: const Icon(Icons.view_in_ar),
                label: const Text('3D TRAINING YARD (RENDERING SPIKE)'),
                style: OutlinedButton.styleFrom(foregroundColor: yellow, side: const BorderSide(color: yellow)),
              ),
              const SizedBox(height: 10),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: yellow, foregroundColor: Colors.black, padding: const EdgeInsets.all(18)),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LevelSelectionScreen())),
                child: const Text('PLAY', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.5)),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalibrationScreen())),
                icon: const Icon(Icons.tune), label: const Text('TIMING CALIBRATION'),
                style: OutlinedButton.styleFrom(foregroundColor: yellow, side: const BorderSide(color: yellow)),
              ),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BoosterShopScreen())),
                child: const Text('BOOSTER INVENTORY'),
              ),
              const SizedBox(height: 18),
              const Text('Original cat video • electric yellow edition', textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 11)),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    ])),
  );
}
class _HomeGrid extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = const Color(0x16FFE500)..strokeWidth = 1;
    for (double x=0; x<size.width; x+=32) { canvas.drawLine(Offset(x,0), Offset(x,size.height), p); }
    for (double y=0; y<size.height; y+=32) { canvas.drawLine(Offset(0,y), Offset(size.width,y), p); }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}