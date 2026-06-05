import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/dungeon_room.dart';
import '../game/game_controller.dart';
import '../game/room_painter.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin {
  final GameController controller = GameController();
  late final AnimationController _pulse;
  late final AnimationController _trans;
  final FocusNode _focus = FocusNode();

  // Swipe / drag-to-move: accumulate drag distance and step once per
  // [_swipeStep] logical pixels travelled along the dominant axis.
  Offset _drag = Offset.zero;
  static const double _swipeStep = 32;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _trans = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    controller.addListener(_onState);
    _trans.addStatusListener((s) {
      if (s == AnimationStatus.completed) controller.clearTransition();
    });
  }

  void _onState() {
    if (controller.transition != TransitionKind.none &&
        !_trans.isAnimating &&
        _trans.value == 0) {
      _trans.forward(from: 0);
    } else if (controller.transition == TransitionKind.none) {
      _trans.value = 0;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    controller.removeListener(_onState);
    controller.dispose();
    _pulse.dispose();
    _trans.dispose();
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.keyW) {
      controller.move(0, -1);
    } else if (k == LogicalKeyboardKey.arrowDown ||
        k == LogicalKeyboardKey.keyS) {
      controller.move(0, 1);
    } else if (k == LogicalKeyboardKey.arrowLeft ||
        k == LogicalKeyboardKey.keyA) {
      controller.move(-1, 0);
    } else if (k == LogicalKeyboardKey.arrowRight ||
        k == LogicalKeyboardKey.keyD) {
      controller.move(1, 0);
    } else if (k == LogicalKeyboardKey.keyR) {
      controller.newGame();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _onPanStart(DragStartDetails _) => _drag = Offset.zero;

  void _onPanUpdate(DragUpdateDetails d) {
    _drag += d.delta;
    // Step as many times as the accumulated drag allows, along whichever axis
    // currently dominates — lets a single slow drag walk several tiles.
    while (_drag.distance >= _swipeStep) {
      if (_drag.dx.abs() >= _drag.dy.abs()) {
        final dir = _drag.dx > 0 ? 1 : -1;
        controller.move(dir, 0);
        _drag -= Offset(dir * _swipeStep, 0);
      } else {
        final dir = _drag.dy > 0 ? 1 : -1;
        controller.move(0, dir);
        _drag -= Offset(0, dir * _swipeStep);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0c0f1a),
      body: Focus(
        focusNode: _focus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: SafeArea(
          child: Column(
            children: [
              _hud(),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanStart: _onPanStart,
                  onPanUpdate: _onPanUpdate,
                  child: Center(
                    child: LayoutBuilder(
                      builder: (_, c) {
                        // Fit the board to whatever space is available; never
                        // force a size larger than the box (which would overflow
                        // on short or narrow windows).
                        final s = c.biggest.shortestSide - 16;
                        return _board(s.clamp(0.0, 640.0));
                      },
                    ),
                  ),
                ),
              ),
              // Loose-flexible + scale-down so the controls shrink to fit
              // rather than overflowing on small screens.
              Flexible(
                fit: FlexFit.loose,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _controls(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hud() {
    final c = controller;
    final pathLabel =
        c.path.isEmpty ? 'surface' : c.path.map((e) => e + 1).join(' › ');
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          _stat('DEPTH', '${c.depth}', const Color(0xFF7b6cff)),
          const SizedBox(width: 14),
          _stat('SHARDS', '${c.shardsCollected}/${GameController.goal}',
              const Color(0xFF5cd0ff)),
          const Spacer(),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('PATH',
                    style: TextStyle(
                        color: Colors.white38,
                        fontSize: 10,
                        letterSpacing: 2)),
                Text(
                  pathLabel,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Color(0xFF53e0c8),
                      fontFeatures: [],
                      fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                color: Colors.white38, fontSize: 10, letterSpacing: 2)),
        Text(value,
            style: TextStyle(
                color: color,
                fontSize: 20,
                fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _board(double size) {
    final c = controller;
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF2a3152)),
            color: const Color(0xFF0f1322),
          ),
          clipBehavior: Clip.antiAlias,
          child: AnimatedBuilder(
            animation: Listenable.merge([_pulse, _trans]),
            builder: (_, _) => _boardContent(size),
          ),
        ),
        if (c.won) _winOverlay(),
      ],
    );
  }

  Widget _boardContent(double size) {
    final c = controller;
    final pulse = _pulse.value;
    if (c.transition == TransitionKind.none || c.previousRoom == null) {
      return _roomLayer(c.room, c.player, c.hasShardHere, pulse);
    }

    final t = Curves.easeInOut.transform(_trans.value);
    final descend = c.transition == TransitionKind.descend;
    final focus = c.transitionFocus!;
    final align = _alignFor(focus);

    final oldScale = descend ? 1 + 7 * t : 1 - 0.45 * t;
    final newScale = descend ? 0.32 + 0.68 * t : 1.5 - 0.5 * t;

    final newLayer = Opacity(
      opacity: t.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: newScale,
        alignment: descend ? Alignment.center : align,
        child: _roomLayer(c.room, c.player, c.hasShardHere, pulse),
      ),
    );
    final oldLayer = Opacity(
      opacity: (1 - t).clamp(0.0, 1.0),
      child: Transform.scale(
        scale: oldScale,
        alignment: align,
        child: _roomLayer(c.previousRoom!, focus, true, pulse),
      ),
    );

    return Stack(children: descend ? [newLayer, oldLayer] : [oldLayer, newLayer]);
  }

  Alignment _alignFor(Cell c) => Alignment(
        (c.x + 0.5) / DungeonRoom.size * 2 - 1,
        (c.y + 0.5) / DungeonRoom.size * 2 - 1,
      );

  Widget _roomLayer(
      DungeonRoom room, Cell player, bool showShard, double pulse) {
    return CustomPaint(
      painter: RoomPainter(
        room: room,
        player: player,
        facing: controller.facing,
        showShard: showShard,
        pulse: pulse,
      ),
      child: const SizedBox.expand(),
    );
  }

  Widget _winOverlay() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('FOLDED',
              style: TextStyle(
                  color: Color(0xFF53e0c8),
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4)),
          const SizedBox(height: 8),
          Text(
            'You gathered all ${GameController.goal} shards.\nDeepest fold: ${controller.deepest} · ${controller.steps} steps',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, height: 1.4),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: controller.newGame,
            child: const Text('Refold'),
          ),
        ],
      ),
    );
  }

  Widget _controls() {
    Widget btn(IconData icon, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.all(4),
          child: Material(
            color: const Color(0xFF1b2138),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: SizedBox(
                width: 58,
                height: 58,
                child: Icon(icon, color: const Color(0xFF53e0c8)),
              ),
            ),
          ),
        );

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          children: [
            btn(Icons.keyboard_arrow_up, () => controller.move(0, -1)),
            Row(
              children: [
                btn(Icons.keyboard_arrow_left, () => controller.move(-1, 0)),
                btn(Icons.keyboard_arrow_down, () => controller.move(0, 1)),
                btn(Icons.keyboard_arrow_right, () => controller.move(1, 0)),
              ],
            ),
          ],
        ),
        const SizedBox(width: 28),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Swipe the board,\nkeys or this pad.\nEnter a box ⬛ to fold in',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 11)),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: controller.newGame,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Reset'),
              style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF7b6cff)),
            ),
          ],
        ),
      ],
    );
  }
}
