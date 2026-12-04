import 'package:flutter/material.dart';
import 'game/bonk_rush_screen.dart';

class ViralBlackCatPrototypeApp extends StatelessWidget {
  const ViralBlackCatPrototypeApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'BONK RUSH',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFFFE500),
            brightness: Brightness.dark,
          ),
          scaffoldBackgroundColor: const Color(0xFF101014),
          useMaterial3: true,
        ),
        home: const BonkRushScreen(),
      );
}
