import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart' hide Hero;
import '../sim/world.dart';
import 'backdrop.dart';
import 'figures.dart';
import 'look.dart';

enum _Bit { puff, chip, glint }

class _Mote {
  _Mote(this.kind, this.x, this.y, this.vx, this.vy, this.life, this.size, this.color, {this.fall = 0}) : full = life;
  final _Bit kind;
  double x, y, vx, vy;
  int life;
  final int full;
  final double size, fall;
  final Color color;
}

/// Everything seen during a run. Holds only looks; the rules live in [World].
class Scene {
  Scene(this.w, this.realm, {this.hero = 0, this.ghost, this.calm = false}) : back = Backdrop(realm), camX = w.x - 120, camY = w.y;
  final World w;
  final World? ghost;
  final int realm, hero;
  final bool calm;
  final Backdrop back;
  final _r = Random(4);
  final _motes = <_Mote>[];
  final _land = <int, ui.Picture>{};
  final _pressed = <int, int>{};
  final _fallen = <(double, double, double, Kind)>[];
  double camX, camY, dist = 0, _ghostDist = 0, _squash = 0, _lag = 0, _shake = 0;
  int freeze = 0, t = 0;

  static const _wide = 12 * tile;
  Look get look => looks[realm];
  double get dusk => w.rush ? (1 - w.time / 1500).clamp(0, 1) : 0;

  void dispose() {
    back.dispose();
    for (final p in _land.values) {
      p.dispose();
    }
  }

  void _puff(double x, double y, int n, Color col, {double force = 1, double size = 5}) {
    for (var i = 0; i < n; i++) {
      final a = _r.nextDouble() * pi * 2;
      _motes.add(_Mote(_Bit.puff, x, y, cos(a) * force * _r.nextDouble(), sin(a) * force * .5 * _r.nextDouble() - .3, 22 + _r.nextInt(14), size * (.6 + _r.nextDouble() * .7), col));
    }
  }

  void _chips(double x, double y, int n, List<Color> cols, {double force = 3, _Bit kind = _Bit.chip}) {
    for (var i = 0; i < (calm ? n ~/ 2 : n); i++) {
      final a = _r.nextDouble() * pi * 2;
      _motes.add(_Mote(kind, x, y, cos(a) * force * (.4 + _r.nextDouble()), sin(a) * force * (.4 + _r.nextDouble()) - (kind == _Bit.chip ? 1.5 : 0), 26 + _r.nextInt(18), 2.5 + _r.nextDouble() * 3, cols[i % cols.length], fall: kind == _Bit.chip ? .2 : .02));
    }
  }

  /// Called after each world step. Returns true when a foot touched down.
  bool tick() {
    t++;
    final step = dist ~/ 23;
    if (w.ground && w.wall == 0 && !w.resting && !w.waiting) dist += w.vx.abs();
    if (ghost case final g? when g.ground) _ghostDist += g.vx.abs();
    _squash *= .82;
    _shake *= .86;
    _lag += ((w.vx - 2.7) - _lag) * .1;
    for (final (cue, x, y) in w.sparks) {
      switch (cue) {
        case Cue.jump: _squash = -.9; _puff(x, y, 5, lit(look.cap), force: 1.6);
        case Cue.kick: _squash = -.7; _puff(x, y, 6, lit(look.cap), force: 1.8);
        case Cue.land: _squash = 1; _puff(x, y, 6, lit(look.cap), force: 2.2);
        case Cue.seed: _chips(x, y, 5, const [amber, cream], force: 1.8, kind: _Bit.glint);
        case Cue.petal: _chips(x, y, 22, const [Color(0xFFFF9BCB), cream, Color(0xFFFFE57A)], force: 3.4, kind: _Bit.glint);
        case Cue.stomp:
          freeze = calm ? 0 : 3;
          _squash = .8;
          _chips(x, y, 12, const [cream, amber, coral]);
          final i = w.down.last;
          final (fx, fy) = w.foes[i].at(w.clock);
          _fallen.add((fx, fy, t.toDouble(), w.foes[i].kind));
        case Cue.jar: _chips(x, y, 14, const [Color(0xFFD9713F), cream, teal, amber]);
        case Cue.spring: _pressed[(x ~/ tile) * 10000 + y ~/ tile] = t; _chips(x, y, 9, const [Color(0xFFFF8A7A), Color(0xFFFFD75E)]);
        case Cue.gust: _puff(x, y, 9, cream, force: 3);
        case Cue.crumble: _chips(x, y + 8, 5, [look.soil, look.deep], force: 1.2);
        case Cue.hurt: _shake = calm ? 0 : 7; _chips(x, y, 10, const [coral, cream]);
        case Cue.lose: _shake = calm ? 0 : 9;
        case Cue.win: _chips(w.endX + 34, w.y - 80, 40, const [amber, cream, Color(0xFFFF9BCB)], force: 5, kind: _Bit.glint);
        default:
      }
    }
    if (w.gust > 0 && t % 3 == 0) _puff(w.x - 8, w.y - 14, 1, cream, force: .6, size: 6);
    if (w.wall != 0 && !w.ground && w.vy > 0 && t % 4 == 0) _puff(w.x + w.wall * 8, w.y - 4, 1, lit(look.cap), force: .5, size: 4);
    for (final m in _motes) {
      m
        ..x += m.vx
        ..y += m.vy
        ..vy += m.fall
        ..vx *= .95
        ..life -= 1;
    }
    _motes.removeWhere((m) => m.life <= 0);
    _fallen.removeWhere((f) => t - f.$3 > 40);
    // The view leads the runner, and only climbs or sinks when the footing changes.
    // It stops before the end of the road comes into sight, also on tablets, which see a little more.
    final lead = min(w.x - _wide * (w.dir < 0 ? .48 : .32) + (w.gust > 0 ? 26 : 0), w.cols * tile - _wide * 1.1);
    camX += (lead - camX) * (w.kite > 0 || w.dir < 0 ? .06 : .16);
    final goal = w.ground || w.kite > 0 || w.wall != 0 || w.y > camY || w.y < camY - 150 ? w.y : camY;
    camY += (goal - camY) * (w.y > camY + 60 ? .16 : .07);
    final steps = dist ~/ 23 != step;
    if (steps && t % 2 == 0) _puff(w.x - 6, w.y, 1, lit(look.cap), force: .6, size: 3.4);
    return steps;
  }

  void paint(Canvas canvas, Size size) {
    final k = min(size.width / _wide, size.height / (17 * tile)), v = size / k;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(k);
    final left = camX, top = camY - v.height * .66;
    back.paint(canvas, v, left, w.rows.length * tile - camY, t.toDouble(), dusk: dusk);
    canvas.save();
    canvas.translate(-left + sin(t * 1.9) * _shake, -top + cos(t * 2.3) * _shake);
    final c0 = (left / tile).floor() - 1, c1 = ((left + v.width) / tile).ceil() + 1;
    _props(canvas, c0, c1, behind: true);
    for (var s = (c0 / 8).floor(); s <= c1 ~/ 8; s++) {
      if (s >= 0 && s * 8 < w.cols) canvas.drawPicture(_land[s] ??= _section(s));
    }
    _land.removeWhere((s, p) {
      final gone = s < c0 / 8 - 3 || s > c1 / 8 + 3;
      if (gone) p.dispose();
      return gone;
    });
    _props(canvas, c0, c1, behind: false);
    _foes(canvas, left, left + v.width);
    if (ghost case final g? when !g.over && (g.x - w.x).abs() > 14) {
      canvas.saveLayer(Rect.fromLTWH(g.x - 50, g.y - 80, 100, 90), Paint()..color = const Color(0x66FFFFFF));
      _at(canvas, g.x, g.y, () => runner(canvas, heroes[hero], _pose(g, _ghostDist, 0)));
      canvas.restore();
    }
    _hero(canvas);
    _bits(canvas);
    canvas.restore();
    _air(canvas, v, left);
    canvas.restore();
  }

  void _at(Canvas c, double x, double y, void Function() f) {
    c.save();
    c.translate(x, y);
    f();
    c.restore();
  }

  Pose _pose(World g, double d, double squash) => Pose(dist: d, t: t.toDouble(), vy: g.vy, speed: (g.vx.abs() / 2.7).clamp(0, 1.4), ground: g.ground && g.kite == 0, wall: g.wall,
    glide: g.gliding || (!g.ground && g.hold && g.vy < -1 && g.cell(g.x ~/ tile, (g.y - 8) ~/ tile) == 'u'), squash: squash, hurt: g.safe > 78 || g.lost > 0, rest: g.resting || g.waiting, lag: _lag, dir: g.dir, cheer: g.won > 30 || g.kite > 0);

  void _hero(Canvas c) {
    // Shadow on whatever lies below, smaller the higher the jump.
    final col = (w.x / tile).floor();
    var row = (w.y / tile).round();
    while (row < w.rows.length && !'#=C'.contains(w.cell(col, row))) {
      row++;
    }
    final gap = row * tile - w.y;
    if (row < w.rows.length && gap < 260) {
      final s = 1 - gap / 340;
      c.drawOval(Rect.fromCenter(center: Offset(w.x - gap * .12, row * tile + 1), width: 30 * s, height: 6 * s), fill(ink.withValues(alpha: .34 * s)));
    }
    if (w.safe > 0 && w.safe ~/ 5 % 2 == 1 && w.kite == 0 && !w.waiting && !calm) return;
    if (w.kite > 0) _at(c, w.x + 3, w.y - 82, () => kite(c, t.toDouble()));
    // The runner stays a touch brighter than the world around.
    glow(c, Offset(w.x, w.y - 18), 40, look.night ? const Color(0xFFFFE9B0) : cream, look.night ? .34 : .16);
    if (w.won > 0 && w.ground) {
      final hop = -(sin(w.won * .16)).abs() * 9;
      return _at(c, w.x, w.y + hop, () => runner(c, heroes[hero], Pose(t: t.toDouble(), cheer: true, speed: 0)));
    }
    _at(c, w.x, w.y, () => runner(c, heroes[hero], _pose(w, dist, _squash)));
  }

  void _foes(Canvas c, double a, double b) {
    for (final (i, f) in w.foes.indexed) {
      if (f.x0 < a - 60 || f.x0 > b + 60 || w.down.contains(i)) continue;
      final (x, y) = f.at(w.clock);
      if (f.kind == Kind.beetle || f.kind == Kind.hog) c.drawOval(Rect.fromCenter(center: Offset(x - 2, y + 1), width: 32, height: 6), fill(ink.withValues(alpha: .32)));
      _at(c, x, y, () => foe(c, f.kind, t.toDouble(), f.faces(w.clock)));
    }
    for (final (x, y, born, kind) in _fallen) {
      final k = t - born;
      _at(c, x + k * .7, y - 8 - k * 2.4 + k * k * .19, () {
        c.rotate(k * .12);
        c.scale(1 - k / 60, max(.35, 1 - k / 60) * (k < 5 ? .5 : 1));
        foe(c, kind, 0, -1);
      });
    }
  }

  void _bits(Canvas c) {
    for (final m in _motes) {
      final k = m.life / m.full;
      switch (m.kind) {
        case _Bit.puff: c.drawCircle(Offset(m.x, m.y), m.size * (1.5 - k * .7), fill(m.color.withValues(alpha: k * .6)));
        case _Bit.chip: _at(c, m.x, m.y, () {
          c.rotate(m.x * .12);
          c.drawRect(Rect.fromCenter(center: Offset.zero, width: m.size * 1.4, height: m.size), fill(m.color.withValues(alpha: min(1, k * 2))));
        });
        case _Bit.glint: _at(c, m.x, m.y, () {
          final s = m.size * k * 1.4;
          c.drawPath(Path()..moveTo(0, -s)..quadraticBezierTo(0, 0, s, 0)..quadraticBezierTo(0, 0, 0, s)..quadraticBezierTo(0, 0, -s, 0)..quadraticBezierTo(0, 0, 0, -s), fill(m.color));
        });
      }
    }
  }

  /// Drifting motes and a soft frame.
  void _air(Canvas c, Size v, double left) {
    for (var i = 0; i < 16; i++) {
      final depth = .5 + noise(i, 2), x = (noise(i) * 900 - left * depth + sin(t * .012 + i) * 30 - t * .25 * depth) % (v.width + 40) - 20, y = (noise(i, 6) * 900 + t * (look.night ? -.22 : .18) * depth + sin(t * .02 + i * 2) * 12) % v.height;
      final a = .35 + .3 * sin(t * .04 + i * 1.7);
      if (look.night) glow(c, Offset(x, y), 9 * depth, look.mote, a);
      c.drawCircle(Offset(x, y), 1.5 * depth, fill(look.mote.withValues(alpha: a.clamp(0, 1))));
    }
    final r = Offset.zero & v;
    c.drawRect(r, Paint()..shader = RadialGradient(radius: v.longestSide / v.shortestSide * .72, colors: [ink.withValues(alpha: 0), ink.withValues(alpha: look.night ? .42 : .26)], stops: const [.62, 1]).createShader(r));
  }

  void _props(Canvas c, int c0, int c1, {required bool behind}) {
    final time = t.toDouble();
    if (!behind) {
      for (final (i, (lc, r)) in w.lifts.indexed) {
        if (lc < c0 - 2 || lc > c1) continue;
        final y = w.liftY(i), mid = (lc + 1) * tile;
        c.drawLine(Offset(mid, (r - 1.6) * tile), Offset(mid, (r + 1.9) * tile), line(cream.withValues(alpha: .3), 2));
        final rect = Rect.fromLTWH(lc * tile, y, 2 * tile, 12);
        c.drawRRect(RRect.fromRectAndRadius(rect.translate(0, 3), const Radius.circular(6)), fill(dark(look.deep)));
        c.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(6)), shade(rect, amber));
        c.drawCircle(Offset(mid, y + 13), 8, shade(Rect.fromCircle(center: Offset(mid, y + 13), radius: 8), coral));
        c.drawCircle(Offset(mid, y + 13), 3, fill(cream));
      }
    }
    for (var col = max(0, c0); col <= min(w.cols - 1, c1); col++) {
      for (var r = 0; r < w.rows.length; r++) {
        final ch = w.rows[r][col];
        if (ch == '.' || ch == '#') continue;
        final x = (col + .5) * tile, base = (r + 1) * tile, id = r * w.cols + col, has = !w.taken.contains(id);
        if (behind) {
          if (ch == 'u') {
            final rect = Rect.fromLTWH(col * tile, r * tile, tile + .5, tile + .5);
            c.drawRect(rect, fill(const Color(0xFFBFFFF2).withValues(alpha: .13)));
            for (var i = 0; i < 2; i++) {
              final k = (time * .03 + noise(col, r + i * 9)) % 1, sx = col * tile + 5 + noise(col, i) * 22;
              c.drawLine(Offset(sx, base - k * tile), Offset(sx, base - k * tile - 13), line(Colors.white.withValues(alpha: .6 * sin(k * pi)), 2.2));
            }
          } else if (ch == 'E') {
            lantern(c, Offset(x + 30, base), w.won > 0 ? min(1, w.won / 30) : 0, time);
          }
          continue;
        }
        switch (ch) {
          case 'o' when has: seed(c, Offset(x, base - tile / 2), time);
          case 'P' when has: petal(c, Offset(x, base - tile / 2), time);
          case 'J' when has: jar(c, Offset(x, base));
          case 'S': bloom(c, Offset(x, base), max(0, 1 - (t - (_pressed[col * 10000 + r] ?? -99)) / 14), time);
          case 'G': windPad(c, Offset(x, base), time);
          case 'R': restStone(c, Offset(x, base), time);
          case 'C':
            final at = w.crumbs[id], age = at == null ? 0 : w.clock - at;
            if (age > 26) {
              final k = ((age - 26) / 26).clamp(0.0, 1.0);
              if (k < 1) _at(c, x, r * tile + k * k * 150, () => _slab(c, 1 - k));
              if (age > 160) _at(c, x, r * tile, () => _slab(c, (age - 160) / 30 * .5));
            } else {
              _at(c, x + (at == null ? 0 : sin(t * 1.7) * 1.6), r * tile, () => _slab(c, 1));
            }
        }
      }
    }
  }

  void _slab(Canvas c, double a) {
    const r = Rect.fromLTWH(-15.5, 0, 31, 13);
    final col = look.night ? const Color(0xFF8E7AC2) : mix(look.soil, cream, .28);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), fill(dark(col, .35).withValues(alpha: a)));
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-15.5, 0, 31, 9), const Radius.circular(4)), fill(lit(col, .2).withValues(alpha: a)));
    c.drawPath(Path()..moveTo(-6, 0)..lineTo(-2, 5)..lineTo(-7, 9)..moveTo(7, 1)..lineTo(4, 6)..lineTo(8, 12), line(dark(col, .6).withValues(alpha: a), 1.5));
  }

  // ---- Ground, painted once per eight columns ----

  ui.Picture _section(int s) {
    final rec = ui.PictureRecorder(), c = Canvas(rec), a = s * 8, l = look, h = w.rows.length;
    c.clipRect(Rect.fromLTWH(a * tile, -200, 8 * tile, h * tile + 800), doAntiAlias: false);
    final mass = Path(), edge = Path(), right = Path(), left = Path();
    bool solid(int x, int y) => w.solid(x, y) || (y >= h && w.solid(x, h - 1));
    for (var x = a - 4; x < a + 12; x++) {
      for (var y = 0; y < h; y++) {
        if (!w.solid(x, y)) continue;
        final r = Rect.fromLTWH(x * tile, y * tile, tile, tile);
        mass.addRect(y == h - 1 ? Rect.fromLTRB(r.left - .3, r.top - .3, r.right + .3, r.bottom + 500) : r.inflate(.3));
        if (!solid(x, y - 1) && y > 0) edge..moveTo(r.left, r.top)..lineTo(r.right, r.top);
        if (!solid(x, y + 1)) edge..moveTo(r.left, r.bottom)..lineTo(r.right, r.bottom);
        if (!solid(x + 1, y)) right..moveTo(r.right, r.top)..lineTo(r.right, r.bottom + (y == h - 1 ? 500 : 0));
        if (!solid(x - 1, y)) left..moveTo(r.left, r.top)..lineTo(r.left, r.bottom + (y == h - 1 ? 500 : 0));
      }
    }
    edge..addPath(right, Offset.zero)..addPath(left, Offset.zero);
    c.save();
    c.clipPath(mass);
    // Soil brightens toward open air, whatever the shape of the ground. Blurred once into a small picture.
    final soft = Rect.fromLTWH(a * tile - 16, -64, 8 * tile + 32, h * tile + 580), sr = ui.PictureRecorder(), sc = Canvas(sr)..scale(.25);
    sc.translate(-soft.left, -soft.top);
    sc.drawRect(soft, fill(l.deep));
    sc.saveLayer(soft.inflate(60), Paint()..imageFilter = ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9));
    sc.drawRect(soft.inflate(60), fill(l.deep));
    for (var i = 1; i <= 14; i++) {
      sc.drawPath(edge, line(mix(l.deep, l.soil, i / 14), 190 - i * 11.5));
    }
    sc.restore();
    final sp = sr.endRecording(), img = sp.toImageSync((soft.width / 4).ceil(), (soft.height / 4).ceil());
    c.drawImageRect(img, Rect.fromLTWH(0, 0, soft.width / 4, soft.height / 4), soft, Paint()..filterQuality = FilterQuality.medium);
    sp.dispose();
    img.dispose(); // the recording keeps its own hold
    for (var y = 0; y < h * 2; y++) {
      final p = Path(), yy = y * 16.0 + noise(y, 1) * 9;
      p.moveTo(a * tile, yy + sin(a * tile * .021 + y) * 4);
      for (var x = a * tile; x <= (a + 8) * tile + 8; x += 16) {
        p.lineTo(x, yy + sin(x * .021 + y) * 4);
      }
      c.drawPath(p, line(dark(l.soil, .35).withValues(alpha: .1 + noise(y) * .1), 2.5));
    }
    for (var x = a - 1; x < a + 9; x++) {
      for (var y = 0; y < h; y++) {
        if (!w.solid(x, y) || !solid(x, y - 1) || noise(x, y) > .34) continue;
        final o = Offset((x + noise(y, x)) * tile, (y + noise(x + 5, y)) * tile), r = 3.5 + noise(x, y + 7) * 7;
        final rr = Rect.fromCenter(center: o, width: r * 2.1, height: r * 1.4);
        c.drawOval(rr.shift(const Offset(-1, 1.8)), fill(dark(l.deep, .3).withValues(alpha: .6)));
        c.drawOval(rr, shade(rr, mix(l.soil, l.deep, .3), hi: .25));
      }
    }
    c.drawPath(right, line(lit(l.soil, .4).withValues(alpha: .75), 5));
    c.drawPath(left, line(dark(l.deep, .3).withValues(alpha: .6), 12));
    c.restore();

    // Undersides.
    for (var x = a - 1; x < a + 9; x++) {
      for (var y = 0; y < h; y++) {
        if (!w.solid(x, y) || solid(x, y + 1)) continue;
        final by = (y + 1) * tile;
        for (var i = 0; i < 3; i++) {
          final rx = (x + .2 + i * .3) * tile, len = 5 + noise(x * 3 + i, y) * 13;
          c.drawPath(Path()..moveTo(rx - 6, by - 1)..quadraticBezierTo(rx - 1, by + len * .4, rx, by + len)..quadraticBezierTo(rx + 2, by + len * .4, rx + 6, by - 1), fill(mix(l.soil, l.deep, .55)));
        }
      }
    }
    // Plants, thorns, ledges and the top layer.
    for (var x = a - 2; x < a + 10; x++) {
      for (var y = 1; y < h; y++) {
        final ch = w.cell(x, y);
        if (ch == '#' && !solid(x, y - 1)) _plant(c, x, y);
        if (ch == '^') _thorns(c, x, y);
        if (ch == '=' && w.cell(x - 1, y) != '=') {
          var e = x;
          while (w.cell(e, y) == '=') {
            e++;
          }
          _ledge(c, Rect.fromLTRB(x * tile, y * tile, e * tile, y * tile + 13));
        }
      }
    }
    for (final shadow in const [true, false]) {
      for (var y = 1; y < h; y++) {
        for (var x = max(0, a - 2); x < a + 10; x++) {
          bool top(int q) => w.solid(q, y) && !solid(q, y - 1);
          if (top(x)) _cap(c, x, y, !top(x - 1) && x > 0, !top(x + 1), shadow);
        }
      }
    }
    return rec.endRecording();
  }

  void _cap(Canvas c, int x, int y, bool first, bool last, bool shadow) {
    final l = look, x0 = x * tile - (first ? 4 : .4), x1 = (x + 1) * tile + (last ? 4 : .4), t0 = y * tile;
    double drip(double px) => t0 + 10 + (sin(px * .19) + sin(px * .083 + 1)) * (realm == 1 ? 3.6 : 2.4);
    final body = Path()..moveTo(x0, t0 + (first ? 5 : -2));
    if (first) body.quadraticBezierTo(x0, t0 - 2, x0 + 6, t0 - 2);
    body.lineTo(x1 - (last ? 6 : 0), t0 - 2);
    if (last) body.quadraticBezierTo(x1, t0 - 2, x1, t0 + 5);
    for (var px = x1; px > x0; px -= 4) {
      body.lineTo(px, drip(px));
    }
    body..lineTo(x0, drip(x0))..close();
    if (shadow) return c.drawPath(body.shift(const Offset(-1.5, 5)), fill(mix(l.soil, l.deep, .6)));
    c.drawPath(body, down(Rect.fromLTWH(x0, t0 - 2, x1 - x0, 18), [l.capLit, l.cap, dark(l.cap, .28)], const [0, .4, 1]));
    c.drawLine(Offset(x0 + (first ? 6 : 0), t0 - 1), Offset(x1 - (last ? 6 : 0), t0 - 1), Paint()..color = lit(l.capLit, .55)..strokeWidth = 1.8);
    if (realm == 1) {
      for (var i = 0; i < 6; i++) {
        final gx = x * tile + i * 5.5 + noise(x, i) * 4, gh = 4 + noise(i, x) * 6;
        c.drawPath(Path()..moveTo(gx - 2, t0)..quadraticBezierTo(gx, t0 - gh * .7, gx + 2.5, t0 - gh)..quadraticBezierTo(gx + 2, t0 - gh * .4, gx + 2, t0)..close(), fill(i.isEven ? l.capLit : l.cap));
      }
    } else if (realm == 3) {
      for (var i = 0; i < 3; i++) {
        final r = 6 + noise(x, i) * 5;
        c.drawCircle(Offset(x * tile + 5 + i * 11, t0 + 5), r, fill(i.isEven ? l.capLit : l.cap));
      }
    } else {
      c.drawPath(Path()..moveTo(x * tile + 4, t0 + 5)..quadraticBezierTo(x * tile + 14, t0 + 2.5, x * tile + 25, t0 + 5.5), line(dark(l.cap, .14).withValues(alpha: .65), 1.6));
    }
  }

  void _ledge(Canvas c, Rect r) {
    final l = look, n = ((r.width) / 16).round();
    c.drawRect(Rect.fromLTRB(r.left + 5, r.bottom, r.right - 5, r.bottom + 6), down(Rect.fromLTRB(r.left, r.bottom, r.right, r.bottom + 6), [ink.withValues(alpha: .3), ink.withValues(alpha: 0)]));
    if (realm == 3) {
      for (var i = 0; i <= n; i++) {
        c.drawCircle(Offset(r.left + i * r.width / n, r.top + 8), 10 + noise(i, 4) * 3, fill(mix(l.cap, l.soil, .35)));
      }
      c.drawRRect(RRect.fromRectAndRadius(r.inflate(3), const Radius.circular(9)), down(r.inflate(3), [Colors.white, l.cap, mix(l.cap, l.soil, .3)]));
      return;
    }
    if (realm == 0) {
      // A bazaar awning.
      for (var i = 0; i < n; i++) {
        final x = r.left + i * r.width / n, wd = r.width / n;
        c.drawPath(Path()..moveTo(x, r.top + 3)..lineTo(x + wd, r.top + 3)..lineTo(x + wd, r.bottom + 2)..quadraticBezierTo(x + wd / 2, r.bottom + 9, x, r.bottom + 2)..close(), down(r, i.isEven ? [lit(coral, .2), dark(coral, .15)] : [cream, const Color(0xFFE3C7A4)]));
      }
      final rail = Rect.fromLTRB(r.left - 3, r.top, r.right + 3, r.top + 5);
      c.drawRRect(RRect.fromRectAndRadius(rail, const Radius.circular(2.5)), fill(const Color(0xFF8A4B2E)));
      c.drawLine(rail.topLeft + const Offset(3, 1), rail.topRight + const Offset(-3, 1), line(const Color(0xFFE2A46B), 1.6));
      return;
    }
    final col = realm == 1 ? const Color(0xFF94663F) : const Color(0xFF7C63B8);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), down(r, [lit(col, .4), col, dark(col, .4)], const [0, .4, 1]));
    for (var i = 0; i < n; i++) {
      final x = r.left + 6 + i * 16 + noise(i) * 5;
      c.drawLine(Offset(x, r.top + 7), Offset(x + 8, r.top + 7), line(dark(col, .35).withValues(alpha: .7), 1.4));
    }
    final e = Rect.fromLTWH(r.right - 9, r.top + .5, 9, 12);
    c.drawOval(e, fill(lit(col, .5)));
    c.drawOval(e.deflate(2.5), line(col, 1.2));
  }

  void _thorns(Canvas c, int x, int y) {
    final b = (y + 1) * tile;
    for (var i = 0; i < 5; i++) {
      final px = x * tile + 3 + i * 6.6, h = 15 + noise(x, i) * 9, lean = (noise(i, x) - .5) * 7;
      final p = Path()..moveTo(px - 4.5, b + 1)..quadraticBezierTo(px - 1, b - h * .5, px + lean, b - h)..quadraticBezierTo(px + 2, b - h * .4, px + 4.5, b + 1)..close();
      c.drawPath(p, down(Rect.fromLTWH(px - 6, b - h, 12, h), const [Color(0xFFFFB3A0), Color(0xFFC2264B), Color(0xFF4A1235)], const [0, .35, 1]));
      c.drawPath(p, line(const Color(0xFF3A0E2C), 1));
    }
  }

  /// Scenery that grows on the ground. Kept quiet, so it never looks like a hazard.
  void _plant(Canvas c, int x, int y) {
    final n = noise(x, 77);
    if (n > .4 || w.cell(x, y - 1) != '.' || w.cell(x + 1, y - 1) != '.' || !w.solid(x + 1, y) || w.solid(x, y - 3)) return;
    final l = look, big = n < .12, o = Offset((x + .7) * tile, y * tile), col = mix(l.plant, l.near, .3);
    _at(c, o.dx, o.dy, () {
      switch (realm) {
        case 0:
          final h = big ? 44.0 : 19.0;
          c.drawLine(Offset(0, 2), Offset(0, -h), line(dark(col, .15), big ? 13 : 9));
          c.drawLine(Offset(2, 0), Offset(2, -h + 1), line(lit(col, .22), big ? 5 : 3));
          if (big) {
            c.drawPath(Path()..moveTo(0, -15)..lineTo(-14, -17)..lineTo(-14, -31), line(dark(col, .15), 8));
            c.drawPath(Path()..moveTo(0, -23)..lineTo(13, -24)..lineTo(13, -35), line(col, 8));
          }
          c.drawCircle(Offset(1, -h - 4), 4, fill(const Color(0xFFF08A8E)));
        case 1:
          for (var i = 0; i < 7; i++) {
            final a = -pi * .9 + i * pi * .133, len = big ? 42.0 : 23.0, e = Offset(cos(a) * len, sin(a) * len * .8);
            c.drawPath(Path()..moveTo(0, 2)..quadraticBezierTo(e.dx * .5 - 3, e.dy * 1.15, e.dx, e.dy)..quadraticBezierTo(e.dx * .5 + 3, e.dy * .7, 0, 2), fill(mix(dark(col, .2), lit(col, .2), i / 6)));
          }
        case 2:
          final cc = n < .2 ? const Color(0xFF6FD9D0) : l.plant;
          glow(c, const Offset(0, -12), big ? 58 : 34, cc, .35);
          for (final (dx, h) in [(-7.0, 17.0), (0.0, big ? 38.0 : 23.0), (7.0, 13.0)]) {
            final p = Path()..moveTo(dx - 4, 2)..lineTo(dx - 4 + dx * .3, -h + 6)..lineTo(dx + dx * .4, -h)..lineTo(dx + 4 + dx * .3, -h + 5)..lineTo(dx + 4, 2)..close();
            c.drawPath(p, shade(Rect.fromLTWH(dx - 5, -h, 12, h), mix(cc, l.near, .2), hi: .5));
          }
        default:
          c.drawLine(const Offset(0, 2), Offset(0, big ? -60 : -30), line(const Color(0xFF9A7FA8), 3));
          for (var i = 0; i < (big ? 4 : 2); i++) {
            final yy = (big ? -60 : -30) + i * 11.0;
            c.drawPath(Path()..moveTo(0, yy)..quadraticBezierTo(-10, yy + 1, -20, yy + 6)..lineTo(0, yy + 9)..close(), fill(mix(const [coral, amber, teal, Color(0xFFE77F96)][(i + x) % 4], l.cap, .28)));
          }
      }
    });
  }
}
