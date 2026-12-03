import 'package:flutter/material.dart';

import 'video/video_lab_screen.dart';

class ViralBlackCatPrototypeApp extends StatelessWidget {
  const ViralBlackCatPrototypeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Viral Black Cat Lab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFD600),
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF101014),
        useMaterial3: true,
      ),
      home: const VideoLabScreen(),
    );
  }
}
