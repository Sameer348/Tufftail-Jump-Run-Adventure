import 'dart:collection';
import 'package:tufftail/sim/world.dart';

class _Node {
  _Node(this.w, this.holds, this.parent);
  final World w;
  final bool holds;
  final _Node? parent;
}

/// Deep in a gap with nothing below. Kicking back out is possible but not a fair route.
bool _pit(World w) => w.y > w.safeY + 80 && !w.rows.skip(w.y ~/ tile).any((r) => r[(w.x ~/ tile).clamp(0, w.cols - 1)] == '#');

/// Finds inputs, one choice every [grain] steps, that lead to [goal] without losing a heart.
/// Returns the world there and the choices made, or null.
(World, List<bool>)? search(World from, bool Function(World) goal, {int grain = 5, bool fine = false, bool Function(World)? hopeless, int budget = 12000}) {
  final seen = <int>{}, open = SplayTreeMap<int, List<_Node>>(), hearts = from.hearts;
  void push(_Node n) => (open[-(n.w.x ~/ 24)] ??= []).add(n);
  push(_Node(World.copy(from), from.hold, null));
  while (open.isNotEmpty && budget-- > 0) {
    final k = open.firstKey()!, n = open[k]!.removeLast();
    if (open[k]!.isEmpty) open.remove(k);
    for (final hold in const [false, true]) {
      final w = World.copy(n.w);
      if (hold && !w.hold) w.press();
      if (!hold && w.hold) w.release();
      var hit = false;
      for (var i = 0; i < grain && !hit; i++) {
        w.step();
        hit = goal(w);
      }
      final next = _Node(w, hold, n);
      if (hit) {
        final path = <bool>[];
        for (_Node? p = next; p!.parent != null; p = p.parent) {
          path.add(p.holds);
        }
        return (w, path.reversed.toList());
      }
      if (w.hearts < hearts || w.over || w.kite > 0 || _pit(w) || (hopeless?.call(w) ?? false)) continue;
      final key = Object.hash(w.x ~/ (fine ? 2 : 5), w.y ~/ (fine ? 2 : 5), (w.vy * (fine ? 3 : 1)).round(), fine ? w.clock ~/ 12 : 0, hold, w.dir, w.wall, w.resting ? w.clock ~/ 20 : 0, w.down.length, w.glide ~/ 12);
      if (seen.add(key)) push(next);
    }
  }
  return null;
}

/// Tries several rhythms of input, since one may miss a moving foe or lift.
(World, List<bool>)? _any(World w, bool Function(World) goal, {bool Function(World)? hopeless}) {
  for (final (grain, fine) in const [(5, false), (4, false), (7, false), (5, true), (4, true), (7, true), (3, true)]) {
    final r = search(w, goal, grain: grain, fine: fine, budget: fine ? 40000 : 12000, hopeless: hopeless);
    if (r != null) return r;
  }
  return null;
}

/// Every petal in turn, then the way out.
String? prove(World w) {
  for (final (i, p) in w.petals.indexed) {
    // Taking it only counts once the runner is safely back on the ground.
    final r = _any(w, (s) => s.taken.contains(p) && s.ground, hopeless: (s) => !s.taken.contains(p) && s.x > (p % w.cols + 2) * tile);
    if (r == null) return 'petal $i at column ${p % w.cols}';
    w = r.$1;
  }
  return _any(w, (s) => s.won > 0) == null ? 'the end' : null;
}
