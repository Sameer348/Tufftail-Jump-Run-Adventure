import 'dart:math';

const tile = 32.0;

enum Cue { jump, kick, land, step, seed, petal, stomp, spring, gust, jar, hurt, kite, rest, crumble, glide, win, lose }

enum Kind { beetle, hog, moth, magpie }

class Foe {
  Foe(this.kind, this.x0, this.y0);
  final Kind kind;
  final double x0, y0;

  /// Feet position, a pure function of time, so runs replay exactly.
  (double, double) at(int t) => switch (kind) {
    Kind.beetle => (x0 + _sweep(t, 220) * 26, y0),
    Kind.hog => (x0 + _sweep(t, 340) * 22, y0),
    Kind.moth => (x0, y0 + sin(t * .05 + x0) * 9),
    Kind.magpie => (x0 + sin(t * .021) * 34, y0 + sin(t * .043) * 14),
  };
  int faces(int t) => switch (kind) {
    Kind.beetle => t % 220 < 110 ? 1 : -1,
    Kind.hog => t % 340 < 170 ? 1 : -1,
    _ => -1,
  };
  static double _sweep(int t, int period) => 1 - 2 * ((t % period) / (period / 2) - 1).abs();
}

/// The whole game, advanced 60 times a second. Position is the runner's feet.
class World {
  World(this.rows, {this.rush = false, this.maxHearts = 3, this.maxGlide = 34}) : hearts = maxHearts, glide = maxGlide, foes = [], lifts = [], petals = [] {
    for (final (r, line) in rows.indexed) {
      for (var c = 0; c < line.length; c++) {
        final kind = const {'m': Kind.beetle, 'h': Kind.hog, 'b': Kind.moth, 'X': Kind.magpie}[line[c]];
        if (kind != null) foes.add(Foe(kind, (c + .5) * tile, (r + 1) * tile));
        if (line[c] == 'M') lifts.add((c, r));
        if (line[c] == 'P') petals.add(r * cols + c);
        if (line[c] == 'E') endX = (c + .5) * tile;
      }
    }
    petals.sort((a, b) => (a % cols).compareTo(b % cols));
    x = safeX = 3 * tile;
    y = safeY = rows.indexWhere((l) => l[3] == '#') * tile;
  }

  World.copy(World w) : rows = w.rows, rush = w.rush, maxHearts = w.maxHearts, maxGlide = w.maxGlide, hearts = w.hearts, glide = w.glide,
    x = w.x, y = w.y, vx = w.vx, vy = w.vy, dir = w.dir, ground = w.ground, wall = w.wall, hold = w.hold, buffer = w.buffer, coyote = w.coyote,
    clock = w.clock, gust = w.gust, vault = w.vault, safe = w.safe, chain = w.chain, boosted = w.boosted, resting = w.resting, waiting = w.waiting, kite = w.kite,
    safeX = w.safeX, safeY = w.safeY, endX = w.endX, seeds = w.seeds, stomps = w.stomps, won = w.won, lost = w.lost, time = w.time, _rested = w._rested, _lift = w._lift, foes = w.foes, lifts = w.lifts, petals = w.petals {
    taken.addAll(w.taken);
    down.addAll(w.down);
    crumbs.addAll(w.crumbs);
  }

  static const halfW = 8.0, tall = 26.0, pace = 2.7, leap = -8.2;

  final List<String> rows;
  final bool rush;
  final int maxHearts, maxGlide;
  int get cols => rows[0].length;
  final List<Foe> foes;
  final List<(int, int)> lifts;
  final List<int> petals;

  /// Cells already collected; foes already stomped; crumbling ledges by the moment they were stepped on.
  final taken = <int>{}, down = <int>{}, crumbs = <int, int>{};
  final cues = <Cue>[];

  /// What was hit this step and where, for sparks.
  final sparks = <(Cue, double, double)>[];

  late double x, y, safeX, safeY;
  double vx = 0, vy = 0, endX = double.infinity;
  int dir = 1, wall = 0, buffer = 0, coyote = 0, clock = 0, gust = 0, vault = 0, safe = 0, chain = 0, kite = 0;
  int hearts, glide, seeds = 0, stomps = 0, won = 0, lost = 0, _rested = -1, _lift = -1;
  bool ground = true, hold = false, boosted = false, resting = false, waiting = false;

  /// Steps of daylight left in a sunset race.
  int time = 2100;

  bool get gliding => !ground && hold && vy > 0 && glide > 0 && glide < maxGlide;
  bool get over => won > 0 || lost > 0;
  Set<int> get found => {for (final (i, p) in petals.indexed) if (taken.contains(p)) i};
  int get metres => max(0, (safeX - 3 * tile) ~/ tile);

  String cell(int c, int r) => r < 0 || r >= rows.length || c >= cols ? '.' : c < 0 ? '#' : rows[r][c];
  bool solid(int c, int r) => cell(c, r) == '#';
  double liftY(int i) => lifts[i].$2 * tile + sin(clock * .03 + lifts[i].$1) * 36;
  bool crumbled(int id) => crumbs[id] != null && clock - crumbs[id]! > 26;

  void _cue(Cue c, [double? px, double? py]) {
    cues.add(c);
    sparks.add((c, px ?? x, py ?? y));
  }

  void press() {
    hold = true;
    buffer = 8;
  }

  void release() => hold = false;

  void step() {
    cues.clear();
    sparks.clear();
    clock++;
    if (won > 0) won++;
    if (lost > 0) {
      lost++;
      return;
    }
    if (crumbs.isNotEmpty) crumbs.removeWhere((_, t) => clock - t > 190);
    if (kite > 0) return _ride();
    if (rush && won == 0 && !waiting && --time <= 0) return _lose();
    if (safe > 0) safe--;
    if (buffer > 0) buffer--;
    if (gust > 0) gust--;
    if (vault > 0) vault--;
    if (waiting) {
      if (buffer == 0) return;
      waiting = false;
      buffer = 0;
    }
    if (resting) {
      if (buffer == 0) return;
      resting = false;
    }
    _jump();
    _fall();
    _across();
    _down();
    if (!over) _touch();
    if (won > 0 || lost > 0) return;
    if (x >= endX) {
      won = 1;
      _cue(Cue.win);
    }
    if (y > min(rows.length * tile, safeY + 8.5 * tile)) _drop();
  }

  void _jump() {
    if (ground) {
      coyote = 7;
    } else if (coyote > 0) {
      coyote--;
    }
    if (buffer == 0 || won > 0) return;
    if (coyote > 0) {
      vy = leap;
      _cue(Cue.jump);
    } else if (wall != 0) {
      dir = -wall;
      vx = dir * 3.3;
      vy = leap * .94;
      _cue(Cue.kick, x + wall * halfW, y - tall / 2);
    } else {
      return;
    }
    buffer = coyote = wall = 0;
    ground = boosted = false;
    _lift = -1;
    glide = maxGlide;
  }

  void _fall() {
    if (cell(x ~/ tile, (y - 8) ~/ tile) == 'u') {
      glide = maxGlide;
      if (hold) {
        vy = max(vy - 1, -4.6);
        return;
      }
    }
    if (vy < 0) {
      vy += hold || boosted ? .32 : .62;
    } else if (hold && !ground && glide > 0 && wall == 0) {
      if (glide == maxGlide) _cue(Cue.glide);
      glide--;
      vy = min(vy + .2, 1.5);
    } else {
      vy = min(vy + .42, wall != 0 ? 1.6 : 8.5);
    }
    if (vy >= 0) boosted = false;
  }

  void _across() {
    if (ground) dir = 1;
    final goal = won > 0 && x > endX + tile ? 0 : dir * (gust > 0 ? 4.4 : pace); // a winner stops by the lantern
    vx += (goal - vx) * (ground ? .2 : .12);
    final nx = x + vx, side = vx < 0 ? -1 : 1, edge = nx + side * halfW, c = (edge / tile).floor();
    int? hit;
    for (var r = ((y - tall) / tile).floor(); r <= ((y - .01) / tile).floor(); r++) {
      if (solid(c, r)) {
        hit = r;
        break;
      }
    }
    if (hit == null) {
      x = nx;
      wall = 0;
      return;
    }
    // A low step is hopped without being asked; so is a ledge just missed in the air.
    var top = hit;
    while (solid(c, top - 1)) {
      top--;
    }
    final rise = y - top * tile;
    if (rise <= (ground || vault > 0 ? tile : 12) && !solid(c, top - 1) && !solid((x / tile).floor(), top - 1)) {
      y = max(top * tile, y - 6);
      vy = 0;
      vault = 5;
      return;
    }
    x = side > 0 ? c * tile - halfW - .01 : (c + 1) * tile + halfW + .01;
    vx = 0;
    if (wall == 0 && !ground && vy > 1.6) vy = 1.6;
    wall = side;
  }

  void _down() {
    final was = ground;
    if (_lift >= 0) y = liftY(_lift);
    if (vault > 3) return;
    final ny = y + vy, l = ((x - halfW + 1) / tile).floor(), r = ((x + halfW - 1) / tile).floor();
    ground = false;
    if (vy < 0) {
      final row = ((ny - tall) / tile).floor();
      if (solid(l, row) || solid(r, row)) {
        y = (row + 1) * tile + tall;
        vy = 0;
      } else {
        y = ny;
      }
      return;
    }
    final lift = _lift;
    _lift = -1;
    for (final (i, (c, _)) in lifts.indexed) {
      final top = liftY(i);
      if (x + halfW > c * tile && x - halfW < (c + 2) * tile && (lift == i || (y <= top + 5 && ny >= top - 1))) {
        y = top;
        _lift = i;
        ground = true;
      }
    }
    if (!ground) {
      final row = (ny / tile).floor(), top = row * tile;
      for (final c in {l, r}) {
        final t = cell(c, row), id = row * cols + c;
        if (t == '#' || (y <= top + .01 && (t == '=' || (t == 'C' && !crumbled(id))))) {
          ground = true;
          if (t == 'C' && !crumbs.containsKey(id)) {
            crumbs[id] = clock;
            _cue(Cue.crumble, (c + .5) * tile, top);
          }
        }
      }
      y = ground ? top : ny;
    }
    if (!ground) return;
    if (!was && vy > 2) _cue(Cue.land);
    vy = 0;
    wall = chain = 0;
    glide = maxGlide;
    final c = (x / tile).floor(), row = (y / tile).round();
    if (_lift < 0 && [for (var k = -1; k < 3; k++) k].every((k) => solid(c + k, row) && !solid(c + k, row - 1) && cell(c + k, row - 1) != '^')) {
      safeX = x;
      safeY = y;
    }
  }

  void _touch() {
    final c0 = ((x - 20) / tile).floor(), c1 = ((x + 20) / tile).floor(), r0 = ((y - 36) / tile).floor(), r1 = ((y - 1) / tile).floor();
    for (var r = r0; r <= r1; r++) {
      for (var c = c0; c <= c1; c++) {
        final id = r * cols + c, t = cell(c, r), px = (c + .5) * tile, py = (r + .5) * tile;
        if ('oPJ'.contains(t) && !taken.contains(id) && (x - px).abs() < 20 && (y - 13 - py).abs() < 25) {
          taken.add(id);
          seeds += t == 'o' ? 1 : t == 'J' ? 5 : 0;
          time += t == 'o' ? 12 : t == 'J' ? 60 : 240;
          _cue(t == 'o' ? Cue.seed : t == 'J' ? Cue.jar : Cue.petal, px, py);
        } else if (t == 'S' && vy >= 0 && (x - px).abs() < 18 && y > py - 2) {
          vy = -11;
          ground = false;
          boosted = true;
          glide = maxGlide;
          _cue(Cue.spring, px, py);
        } else if (t == 'G' && gust == 0 && ground && (x - px).abs() < 16) {
          gust = 62;
          _cue(Cue.gust, px, py);
        } else if (t == 'R' && ground && _rested != id && x >= px) {
          _rested = id;
          resting = true;
          vx = 0;
          x = px;
          _cue(Cue.rest);
        } else if (t == '^' && (x - px).abs() < 19 && y > py + 2) {
          _hurt();
        }
      }
    }
    for (final (i, f) in foes.indexed) {
      if ((f.x0 - x).abs() > 80 || down.contains(i)) continue;
      final (fx, fy) = f.at(clock);
      final big = f.kind == Kind.magpie, w = big ? 24.0 : 18.0, h = big ? 34.0 : 22.0;
      if ((fx - x).abs() > w || y < fy - h || y - tall > fy) continue;
      if (f.kind != Kind.hog && vy > 0 && y < fy - h * .2) {
        down.add(i);
        chain++;
        stomps++;
        seeds += big ? 10 : min(chain, 5);
        time += 60;
        vy = hold ? leap : leap * .76;
        ground = false;
        glide = maxGlide;
        _cue(Cue.stomp, fx, fy - h / 2);
      } else {
        _hurt();
      }
    }
  }

  void _hurt() {
    if (safe > 0 || won > 0) return;
    if (--hearts <= 0) return _lose();
    safe = 100;
    vy = -5;
    ground = false;
    _cue(Cue.hurt, x, y - 12);
  }

  void _lose() {
    lost = 1;
    _cue(Cue.lose);
  }

  /// Fell too far: a kite brings the runner back to firm ground.
  void _drop() {
    if (--hearts <= 0) return _lose();
    kite = 70;
    _lift = -1;
    vx = vy = 0;
    gust = wall = chain = 0;
    _cue(Cue.kite);
  }

  void _ride() {
    kite--;
    const k = .1;
    x += (safeX - x) * k;
    y += (safeY - (kite > 20 ? 90 : 0) - y) * k;
    if (kite > 0) return;
    x = safeX;
    y = safeY;
    dir = 1;
    ground = waiting = true;
    buffer = 0;
    safe = 60;
    glide = maxGlide;
  }
}
