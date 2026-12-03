import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TrainingYardScreen extends StatelessWidget {
  const TrainingYardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111318),
      appBar: AppBar(
        title: const Text('TRAINING YARD'),
        backgroundColor: const Color(0xFF111318),
        foregroundColor: const Color(0xFFFFE500),
      ),
      body: Platform.isAndroid
          ? const AndroidView(
              viewType: 'bonk_rush/training_yard',
              creationParamsCodec: StandardMessageCodec(),
            )
          : const Center(
              child: Text(
                'The native 3D Training Yard is currently Android-only.',
                style: TextStyle(color: Colors.white70),
              ),
            ),
    );
  }
}
