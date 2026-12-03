import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

class FlameDemo extends StatelessWidget {
  const FlameDemo({super.key});

  @override
  Widget build(BuildContext context) => GameWidget(game: _OverlayGame());
}

class _OverlayGame extends FlameGame {
  @override
  Color backgroundColor() => const Color(0x00000000);

  @override
  Future<void> onLoad() async {
    await add(_PulseTarget());
  }
}

class _PulseTarget extends CircleComponent {
  double _elapsed = 0;

  _PulseTarget()
      : super(
          radius: 26,
          anchor: Anchor.center,
          position: Vector2(90, 100),
          paint: Paint()..color = const Color(0xFFFFD600),
        );

  @override
  void update(double dt) {
    _elapsed += dt;
    final pulse = 1 + 0.14 * (0.5 + 0.5 * (1 - ((_elapsed % 1) - 0.5).abs() * 2));
    scale = Vector2.all(pulse);
  }
}
