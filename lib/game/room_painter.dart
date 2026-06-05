import 'package:flutter/material.dart';

import 'dungeon_room.dart';

/// Paints a single dungeon room and the player onto a square canvas.
class RoomPainter extends CustomPainter {
  final DungeonRoom room;
  final Cell player;
  final Cell facing;
  final bool showShard;
  final double pulse; // 0..1 looping value for glow animation

  RoomPainter({
    required this.room,
    required this.player,
    required this.facing,
    required this.showShard,
    required this.pulse,
  });

  static const _wall = Color(0xFF161a2b);
  static const _floorA = Color(0xFF20263f);
  static const _floorB = Color(0xFF252c4a);
  static const _accent = Color(0xFF53e0c8);
  static const _box = Color(0xFF7b6cff);
  static const _up = Color(0xFFffcf5c);
  static const _shard = Color(0xFF5cd0ff);

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final cell = side / DungeonRoom.size;
    final ox = (size.width - side) / 2;
    final oy = (size.height - side) / 2;

    Rect rectFor(int x, int y) =>
        Rect.fromLTWH(ox + x * cell, oy + y * cell, cell, cell);

    final glow = 0.5 + 0.5 * (1 - (pulse - 0.5).abs() * 2);

    // Tiles.
    for (int y = 0; y < DungeonRoom.size; y++) {
      for (int x = 0; x < DungeonRoom.size; x++) {
        final c = Cell(x, y);
        final r = rectFor(x, y);
        final tile = room.tileAt(c);
        if (tile == Tile.wall) {
          canvas.drawRect(r, Paint()..color = _wall);
          continue;
        }
        // Floor under everything walkable.
        final base = (x + y).isEven ? _floorA : _floorB;
        final rr = RRect.fromRectXY(r.deflate(1), 3, 3);
        canvas.drawRRect(rr, Paint()..color = base);

        switch (tile) {
          case Tile.box:
            _drawBox(canvas, r, glow);
            break;
          case Tile.up:
            _drawUp(canvas, r, glow);
            break;
          case Tile.shard:
            if (showShard) _drawShard(canvas, r, glow);
            break;
          case Tile.floor:
          case Tile.wall:
          case Tile.exit:
            break;
        }
      }
    }

    _drawPlayer(canvas, rectFor(player.x, player.y), glow);
  }

  /// A box drawn as nested squares — the visual promise that another whole
  /// dungeon lives inside it.
  void _drawBox(Canvas canvas, Rect r, double glow) {
    final center = r.center;
    canvas.drawRRect(
      RRect.fromRectXY(r.deflate(cellGap(r)), 4, 4),
      Paint()
        ..color = _box.withValues(alpha: 0.18 + 0.22 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 * glow),
    );
    var rect = r.deflate(r.width * 0.18);
    for (int i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectXY(rect, 3, 3),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = _box.withValues(alpha: (0.9 - i * 0.18).clamp(0.0, 1.0)),
      );
      rect = Rect.fromCenter(
        center: center,
        width: rect.width * 0.6,
        height: rect.height * 0.6,
      );
    }
  }

  void _drawUp(Canvas canvas, Rect r, double glow) {
    final p = Paint()
      ..color = _up.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;
    final c = r.center;
    final s = r.width * 0.26;
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..lineTo(c.dx + s, c.dy + s * 0.7)
      ..lineTo(c.dx - s, c.dy + s * 0.7)
      ..close();
    canvas.drawCircle(
      c,
      r.width * 0.42,
      Paint()
        ..color = _up.withValues(alpha: 0.12 + 0.18 * glow)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * glow),
    );
    canvas.drawPath(path, p);
  }

  void _drawShard(Canvas canvas, Rect r, double glow) {
    final c = r.center;
    final s = r.width * (0.2 + 0.04 * glow);
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..lineTo(c.dx + s * 0.7, c.dy)
      ..lineTo(c.dx, c.dy + s)
      ..lineTo(c.dx - s * 0.7, c.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = _shard.withValues(alpha: 0.25 + 0.35 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(path, Paint()..color = _shard);
  }

  void _drawPlayer(Canvas canvas, Rect r, double glow) {
    final c = r.center;
    final rad = r.width * 0.3;
    canvas.drawCircle(
      c,
      rad * (1.6 + 0.3 * glow),
      Paint()
        ..color = _accent.withValues(alpha: 0.18 + 0.18 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(c, rad, Paint()..color = _accent);
    canvas.drawCircle(c, rad * 0.45, Paint()..color = Colors.white);
    // Facing pip.
    final f = Offset(facing.x.toDouble(), facing.y.toDouble());
    canvas.drawCircle(
      c + f * rad * 0.9,
      rad * 0.22,
      Paint()..color = Colors.white,
    );
  }

  double cellGap(Rect r) => r.width * 0.08;

  @override
  bool shouldRepaint(covariant RoomPainter old) =>
      old.room != room ||
      old.player != player ||
      old.facing != facing ||
      old.showShard != showShard ||
      old.pulse != pulse;
}
