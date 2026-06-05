import 'package:flutter/material.dart';

import 'game_screen.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0c0f1a),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _Logo(),
                const SizedBox(height: 18),
                const Text(
                  'INFOLD',
                  style: TextStyle(
                    color: Color(0xFF53e0c8),
                    fontSize: 46,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 10,
                  ),
                ),
                const Text(
                  'FRACTAL DUNGEON',
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 13,
                    letterSpacing: 6,
                  ),
                ),
                const SizedBox(height: 26),
                const Text(
                  'Every box hides another dungeon.\nFold inward to gather the shards\nscattered through infinite recursion.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60, height: 1.5),
                ),
                const SizedBox(height: 34),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF7b6cff),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 48, vertical: 16),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const GameScreen()),
                  ),
                  child: const Text('FOLD IN',
                      style: TextStyle(
                          fontSize: 16, letterSpacing: 3)),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Swipe · Arrows / WASD · on-screen pad',
                  style: TextStyle(color: Colors.white24, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A static nested-square mark echoing the core mechanic.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      height: 96,
      child: CustomPaint(painter: _LogoPainter()),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    var rect = Rect.fromCenter(
        center: center, width: size.width, height: size.height);
    const colors = [
      Color(0xFF7b6cff),
      Color(0xFF5cd0ff),
      Color(0xFF53e0c8),
      Color(0xFFffcf5c),
    ];
    for (int i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectXY(rect, 8, 8),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = colors[i],
      );
      rect = Rect.fromCenter(
        center: center,
        width: rect.width * 0.62,
        height: rect.height * 0.62,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
