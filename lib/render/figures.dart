import 'dart:math';
import 'package:flutter/material.dart' hide Hero;
import '../sim/world.dart';
import 'look.dart';

/// Pose of the runner. [dist] is ground covered, so a planted foot never slides.
class Pose {
  const Pose({this.dist = 0, this.t = 0, this.vy = 0, this.speed = 1, this.ground = true, this.wall = 0, this.glide = false, this.squash = 0, this.hurt = false, this.rest = false, this.lag = 0, this.dir = 1, this.cheer = false});
  final double dist, t, vy, speed, squash, lag;
  final bool ground, glide, hurt, rest, cheer;
  final int wall, dir;
}

const _stride = 46.0;

/// Foot place relative to the hip line: planted for 45% of the stride, then swung forward.
Offset _foot(double phase) {
  final p = phase - phase.floorToDouble();
  const s = .45, half = _stride * s / 2;
  if (p < s) return Offset(half - p * _stride, 0);
  final k = (p - s) / (1 - s), e = k * k * (3 - 2 * k);
  return Offset(-half + e * half * 2, -sin(k * pi) * 9);
}

void _leg(Canvas c, Offset hip, Offset foot, Color col, double toe) {
  const a = 9.0, b = 10.0;
  final d = foot - hip, len = d.distance.clamp(3.0, a + b - .2), at = atan2(d.dy, d.dx), bend = acos(((a * a + len * len - b * b) / (2 * a * len)).clamp(-1.0, 1.0));
  final knee = hip + Offset.fromDirection(at - bend, a), end = hip + Offset.fromDirection(at, len);
  c.drawLine(hip, knee, line(col, 6.4));
  c.drawLine(knee, end - const Offset(0, 1.5), line(col, 3.6));
  c.drawLine(end + const Offset(-1, -1.6), end + Offset(5.5, -1.6 + toe), line(col, 3.8));
}

/// The jerboa, feet at the origin, facing right.
void runner(Canvas c, Hero h, Pose p) {
  c.save();
  if (p.dir < 0 != (p.wall != 0 && !p.ground)) c.scale(-1, 1);
  final run = p.ground && !p.rest && p.wall == 0 && p.speed > .3, ph = p.dist / _stride;
  final bob = run ? -(sin(ph * 4 * pi + .6)).abs() * 2.2 : p.ground ? sin(p.t * .07) * .7 : 0.0;
  final tilt = p.wall != 0 && !p.ground ? -.25 : p.ground ? (run ? .16 * p.speed : 0.0) : (p.vy * .045).clamp(-.3, .25);
  final sq = p.squash, body = Offset(0, -17 + bob + sq * 4);
  final far = dark(h.fur, .32), t = p.t;

  // Tail: a long whip ending in the tuft; in a glide it stands up and the tuft opens like a dandelion.
  final root = body + const Offset(-7, 4);
  final tip = p.glide ? Offset(-1 + sin(t * .22) * 1.6, -62 + cos(t * .3))
    : p.ground ? Offset(-29 - p.lag * 3, -27 + sin(run ? ph * 4 * pi : t * .06) * 3.5)
    : Offset(-25 + p.vy * .5, -20 - p.vy * 3.1);
  final tail = Path()..moveTo(root.dx, root.dy);
  p.glide ? tail.cubicTo(-19, -20, -17, -46, tip.dx, tip.dy) : tail.cubicTo(-17, -7, -25, -8, tip.dx, tip.dy);
  c.drawPath(tail, line(dark(h.fur, .18), 3.2));
  c.drawPath(tail.shift(const Offset(.5, -.6)), line(lit(h.fur, .15), 1.2));
  if (p.glide) {
    for (var i = 0; i < 15; i++) {
      final a = -pi + i * pi / 14 + sin(t * .25 + i) * .03, e = tip + Offset(cos(a) * 21, sin(a) * 13);
      c.drawLine(tip, e, line(h.tuft, 1.1));
      c.drawCircle(e, 2.7, fill(i.isEven ? cream : lit(h.tuft, .25)));
    }
    c.drawArc(Rect.fromCenter(center: tip, width: 42, height: 26), pi, pi, true, fill(cream.withValues(alpha: .32)));
  } else {
    c.save();
    c.translate(tip.dx, tip.dy);
    c.rotate(p.ground ? .75 : .5 + p.vy * .12);
    c.drawPath(Path()..moveTo(0, 6)..cubicTo(-8, 1, -5.5, -9, 0, -14)..cubicTo(6, -8, 7, 1, 0, 6), shade(const Rect.fromLTWH(-7, -14, 14, 20), h.tuft));
    c.drawPath(Path()..moveTo(-3.4, -7)..quadraticBezierTo(0, -4, 3.8, -7)..quadraticBezierTo(3, -11, 0, -14)..quadraticBezierTo(-3, -11, -3.4, -7), fill(h.tuft.computeLuminance() > .5 ? h.scarf : cream));
    c.restore();
  }

  // Legs.
  final hip = body + const Offset(-2, 7);
  Offset foot(int side) => run ? _foot(ph + side * .5) : p.ground ? Offset(side == 0 ? 2.5 : -2.5, 0)
    : p.wall != 0 ? Offset(8, side == 0 ? -3 : -12) : p.vy < 0 ? Offset(side == 0 ? -9 : -4, 1.0) : Offset(side == 0 ? 6 : 1, -1.0 - p.vy.clamp(0, 3));
  final lift = p.ground ? 0.0 : 2.0;
  _leg(c, hip + const Offset(1.5, -1), foot(1).translate(1.5, -lift), far, 0);

  c.save();
  c.translate(body.dx, body.dy + 6);
  c.rotate(tilt);
  c.scale(1 + sq * .16, 1 - sq * .16);
  c.translate(0, -6);
  // Body, belly, satchel.
  const bodyRect = Rect.fromLTWH(-11.5, -9, 22, 21);
  c.drawOval(bodyRect, shade(bodyRect, h.fur));
  c.save();
  c.clipPath(Path()..addOval(bodyRect));
  c.drawOval(const Rect.fromLTWH(-1, -4, 14, 17), fill(h.belly));
  c.drawOval(const Rect.fromLTWH(-13, 4, 20, 14), fill(dark(h.fur, .3).withValues(alpha: .35)));
  c.restore();
  c.drawLine(const Offset(-7, -7), const Offset(3, 5), line(const Color(0xFF6B3A2A), 1.7));
  final bag = RRect.fromRectAndRadius(const Rect.fromLTWH(-8, 1, 10, 8), const Radius.circular(2.6));
  c.drawRRect(bag, shade(bag.outerRect, const Color(0xFFA65E35)));
  c.drawLine(const Offset(-7.4, 4), const Offset(1.4, 4), line(const Color(0xFF6B3A2A), 1));
  c.drawCircle(const Offset(-3, 4.8), 1.2, fill(amber));

  // Head.
  final nod = run ? sin(ph * 4 * pi) * .05 : 0.0;
  c.translate(5, -11);
  c.rotate(-tilt * .7 + nod + (p.cheer ? -.15 : 0));
  final flap = p.ground ? (run ? .34 * p.speed + sin(ph * 4 * pi) * .09 : sin(t * .05) * .04) : (-p.vy * .05).clamp(-.45, .35);
  void ear(double x, double a, Color outer, Color inner) {
    c.save();
    c.translate(x, -7);
    c.rotate(a);
    final e = Path()..moveTo(-2.5, 1)..cubicTo(-7, -9, -5.5, -21, 0, -24)..cubicTo(5.5, -20, 6, -9, 3, 1)..close();
    c.drawPath(e, shade(const Rect.fromLTWH(-6, -24, 12, 25), outer));
    c.drawPath(Path()..moveTo(-1, -2)..cubicTo(-3.8, -9, -3, -17, .2, -20)..cubicTo(3.2, -16, 3.6, -8, 1.6, -2)..close(), fill(inner));
    c.restore();
  }
  ear(1, -.06 - flap * .8, far, const Color(0xFFC9767A));
  // Neckerchief, its tail streaming behind.
  final wave = sin(t * .28) * 2.4, back = run ? 15.0 * p.speed : p.ground ? 6.0 : 11.0;
  c.drawPath(Path()..moveTo(-3, 8)..quadraticBezierTo(-back * .5, 5 + wave, -back - 3, 8 - p.vy * .8 + wave)..lineTo(-back, 12 - p.vy * .8 + wave)..quadraticBezierTo(-back * .5, 11 + wave, -2, 12)..close(), fill(dark(h.scarf, .2)));
  const neck = Rect.fromLTWH(-7, 5, 14, 7);
  c.drawRRect(RRect.fromRectAndRadius(neck, const Radius.circular(3.5)), shade(neck, h.scarf));
  const skull = Rect.fromLTWH(-8.5, -9.5, 18.5, 17.5);
  final face = Path()..addOval(skull)..addOval(const Rect.fromLTWH(4, -2.5, 10, 8.6));
  c.drawPath(face, shade(const Rect.fromLTWH(-9, -10, 23, 18), h.fur, lo: .25));
  c.drawOval(const Rect.fromLTWH(4.2, .4, 9.2, 5.8), fill(h.belly));
  c.drawOval(const Rect.fromLTWH(-3.6, 1.6, 6, 3.8), fill(const Color(0xFFE9806E).withValues(alpha: .5)));
  c.drawOval(const Rect.fromLTWH(11.6, -2.4, 4, 3.4), fill(ink));
  final m = Path()..moveTo(11.6, 3)..quadraticBezierTo(8.5, p.hurt ? 2 : 5.4, 6.2, 3.6);
  c.drawPath(m, line(ink, 1));
  for (final dy in const [1.2, 3.4]) {
    c.drawLine(Offset(9, dy + 1), Offset(3.2, dy + 1.4 + sin(t * .1) * .3), line(ink.withValues(alpha: .28), .5));
  }
  final blink = t % 190 < 7;
  if (p.hurt) {
    c.drawPath(Path()..moveTo(1.4, -5)..lineTo(5.4, -2.6)..lineTo(1.4, -.4), line(ink, 1.5));
  } else if (blink || p.cheer) {
    c.drawArc(const Rect.fromLTWH(1, -4, 6, 5), pi, pi, false, line(ink, 1.6));
  } else {
    c.drawOval(const Rect.fromLTWH(.8, -6.4, 6.4, 7.8), fill(ink));
    c.drawCircle(const Offset(5, -4.2), 1.55, fill(Colors.white));
    c.drawCircle(const Offset(3, -.8), .8, fill(Colors.white70));
  }
  ear(-4, -.24 - flap, h.fur, const Color(0xFFEFA6A0));
  c.restore();

  _leg(c, hip, foot(0).translate(0, -lift), mix(h.fur, dark(h.fur), .15), 0);
  // Near arm.
  final sh = body + const Offset(5, -1), swing = run ? sin(ph * 2 * pi) * 4 : 0.0;
  final hand = p.cheer ? sh + const Offset(7, -11) : p.wall != 0 && !p.ground ? sh + const Offset(-10, -3) : p.ground ? sh + Offset(5.5 + swing, 4) : sh + Offset(7, p.vy < 0 ? -4 : 1);
  c.drawLine(sh, hand, line(dark(h.fur, .12), 3));
  c.drawCircle(hand, 2, fill(h.belly));
  c.restore();
}

void kite(Canvas c, double t) {
  c.save();
  c.rotate(sin(t * .08) * .08);
  final k = Path()..moveTo(0, -30)..lineTo(23, 0)..lineTo(0, 19)..lineTo(-23, 0)..close();
  c.drawPath(k, shade(const Rect.fromLTWH(-23, -30, 46, 49), coral));
  c.drawPath(Path()..moveTo(0, -30)..lineTo(23, 0)..lineTo(0, 0)..close(), fill(amber));
  c.drawPath(Path()..moveTo(-23, 0)..lineTo(0, 0)..lineTo(0, 19)..close(), fill(cream));
  c.drawLine(const Offset(0, -30), const Offset(0, 19), line(ink, 1.4));
  c.drawLine(const Offset(-23, 0), const Offset(23, 0), line(ink, 1.4));
  c.drawLine(const Offset(0, 19), const Offset(3, 52), line(ink, 1.3));
  c.restore();
}

void seed(Canvas c, Offset o, double t) {
  final w = cos(t * .06 + o.dx * .02);
  c.save();
  c.translate(o.dx, o.dy + sin(t * .05 + o.dx * .03) * 1.8);
  c.rotate(.25);
  c.scale(.35 + .65 * w.abs(), 1);
  final p = Path()..moveTo(0, -10)..cubicTo(8, -4, 7, 7, 0, 9)..cubicTo(-7, 7, -8, -4, 0, -10);
  c.drawPath(p, line(const Color(0xFF9A4A12), 2.4));
  c.drawPath(p, shade(const Rect.fromLTWH(-7, -10, 14, 19), amber, hi: .75, lo: .22));
  c.drawLine(const Offset(0, -6), const Offset(0, 6), line(const Color(0xFFD97A12), 1.4));
  c.drawLine(const Offset(3, -3), const Offset(3.4, 2.5), line(Colors.white, 1.3));
  c.restore();
}

void petal(Canvas c, Offset o, double t, {bool ghost = false, double size = 1}) {
  if (!ghost) glow(c, o, 30 * size, const Color(0xFFFFB3DC), .55 + .1 * sin(t * .07));
  c.save();
  c.translate(o.dx, o.dy + (ghost ? 0 : sin(t * .045) * 2.5));
  c.scale(size);
  c.rotate(sin(t * .03) * .16);
  for (var i = 0; i < 5; i++) {
    c.save();
    c.rotate(i * 2 * pi / 5);
    final p = Path()..moveTo(0, 0)..cubicTo(-9, -5, -6, -14, 0, -15)..cubicTo(6, -14, 9, -5, 0, 0);
    if (ghost) {
      c.drawPath(p, fill(ink.withValues(alpha: .32)));
      c.drawPath(p, line(cream.withValues(alpha: .7), 1.1));
    } else {
      c.drawPath(p, shade(const Rect.fromLTWH(-8, -15, 16, 15), const Color(0xFFF25FA5), hi: .6, lo: .25));
      c.drawPath(p, line(const Color(0xFF9C2A6C), .9));
    }
    c.restore();
  }
  c.drawCircle(Offset.zero, 4, fill(ghost ? cream.withValues(alpha: .5) : const Color(0xFFFFE57A)));
  c.restore();
}

void jar(Canvas c, Offset base) {
  c.save();
  c.translate(base.dx, base.dy);
  final p = Path()..moveTo(-7, 0)..cubicTo(-14, -8, -13, -19, -5, -22)..lineTo(-6, -27)..lineTo(6, -27)..lineTo(5, -22)..cubicTo(13, -19, 14, -8, 7, 0)..close();
  c.drawPath(p, shade(const Rect.fromLTWH(-13, -27, 26, 27), const Color(0xFFD9713F)));
  c.save();
  c.clipPath(p);
  for (var i = -3; i < 4; i++) {
    c.drawPath(Path()..moveTo(i * 6.0 - 3, -11)..lineTo(i * 6.0, -15)..lineTo(i * 6.0 + 3, -11), line(cream, 1.7));
  }
  c.drawLine(const Offset(-13, -18), const Offset(13, -18), line(teal, 2.2));
  c.restore();
  c.drawLine(const Offset(-6, -27), const Offset(6, -27), line(const Color(0xFFF2A36B), 2.8));
  c.restore();
}

/// A bouncing desert bloom; [k] is how far it is pressed, 1 to 0.
void bloom(Canvas c, Offset base, double k, double t) {
  c.save();
  c.translate(base.dx, base.dy);
  final h = 17.0 - k * 10 + sin(t * .06) * .6;
  for (final s in const [-1, 1]) {
    c.drawPath(Path()..moveTo(0, 0)..quadraticBezierTo(s * 9, -11, s * 17, -4)..quadraticBezierTo(s * 9, -2, 0, 0), fill(const Color(0xFF3E8C5A)));
  }
  c.drawLine(Offset.zero, Offset(0, -h), line(const Color(0xFF4FA067), 7));
  for (var i = -2; i <= 2; i++) {
    final x = i * 7.0;
    c.drawOval(Rect.fromCenter(center: Offset(x, -h - 1 + i.abs() * 1.5), width: 13, height: 9 - k * 3), shade(Rect.fromCenter(center: Offset(x, -h), width: 13, height: 9), i.isEven ? const Color(0xFFF0607E) : const Color(0xFFFF8A7A)));
  }
  c.drawOval(Rect.fromCenter(center: Offset(0, -h - 3), width: 19, height: 6 - k * 2), fill(const Color(0xFFFFD75E)));
  c.restore();
}

void windPad(Canvas c, Offset base, double t) {
  c.save();
  c.translate(base.dx, base.dy);
  final r = RRect.fromRectAndRadius(const Rect.fromLTWH(-16, -5, 32, 6), const Radius.circular(3));
  c.drawRRect(r, shade(r.outerRect, teal));
  for (var i = 0; i < 3; i++) {
    final k = (t * .02 + i / 3) % 1, x = -14 + k * 26;
    c.drawPath(Path()..moveTo(x - 5, -18)..lineTo(x + 2, -12)..lineTo(x - 5, -6), line(cream.withValues(alpha: sin(k * pi)), 3));
  }
  c.restore();
}

void restStone(Canvas c, Offset base, double t) {
  c.save();
  c.translate(base.dx, base.dy);
  const r = Rect.fromLTWH(-15, -4, 30, 6);
  c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), shade(r, const Color(0xFF8FA6B8)));
  for (final x in const [-3.0, 3.0]) {
    c.drawLine(Offset(x, -48 + sin(t * .06) * 2), Offset(x, -40 + sin(t * .06) * 2), line(cream, 3.4));
  }
  c.restore();
}

/// The dark sun lantern at the end of the road; [k] rises to 1 as it is lit.
void lantern(Canvas c, Offset base, double k, double t) {
  c.save();
  c.translate(base.dx, base.dy);
  c.drawPath(Path()..moveTo(-20, 0)..lineTo(-14, -10)..lineTo(14, -10)..lineTo(20, 0)..close(), shade(const Rect.fromLTWH(-20, -10, 40, 10), const Color(0xFF8D6A75)));
  c.drawPath(Path()..moveTo(0, -10)..cubicTo(-6, -60, -26, -92, 6, -124)..cubicTo(26, -138, 40, -122, 34, -108), line(const Color(0xFF5B3A4A), 7));
  c.drawPath(Path()..moveTo(1.5, -12)..cubicTo(-4, -60, -24, -92, 7, -125), line(const Color(0xFFA87583), 2));
  c.translate(34, -106);
  c.rotate(sin(t * .035) * .07);
  if (k > 0) glow(c, const Offset(0, 24), 130 * k, const Color(0xFFFFD36B), .8 * k);
  c.drawLine(Offset.zero, const Offset(0, 8), line(ink, 2));
  const b = Rect.fromLTWH(-17, 8, 34, 36);
  c.drawOval(b, shade(b, mix(const Color(0xFF6A5570), const Color(0xFFFFC23F), k), hi: .3 + .4 * k));
  for (var i = 0; i < 8; i++) {
    c.drawLine(const Offset(0, 26) + Offset.fromDirection(i * pi / 4 + t * .004 * k, 8), const Offset(0, 26) + Offset.fromDirection(i * pi / 4 + t * .004 * k, 12.5), line(mix(const Color(0xFF8D7894), cream, k), 2.6));
  }
  c.drawCircle(const Offset(0, 26), 5.5, fill(mix(const Color(0xFF8D7894), cream, k)));
  c.drawLine(const Offset(-7, 8), const Offset(7, 8), line(const Color(0xFF5B3A4A), 4));
  c.drawLine(const Offset(-6, 44), const Offset(6, 44), line(const Color(0xFF5B3A4A), 4));
  c.restore();
}

void foe(Canvas c, Kind kind, double t, int face) {
  c.save();
  if (face < 0) c.scale(-1, 1);
  switch (kind) {
    case Kind.beetle:
      for (var i = 0; i < 3; i++) {
        final s = sin(t * .3 + i * 2.1);
        c.drawLine(Offset(-7.0 + i * 7, -6), Offset(-8.0 + i * 7 + s * 3, max(0, -s) * -1.5), line(ink, 2.4));
      }
      c.drawOval(const Rect.fromLTWH(7, -14, 11, 11), shade(const Rect.fromLTWH(7, -14, 11, 11), const Color(0xFF3C3560)));
      const shell = Rect.fromLTWH(-15, -23, 27, 20);
      final p = Path()..moveTo(-15, -5)..cubicTo(-16, -28, 12, -28, 12, -5)..close();
      c.drawPath(p, shade(shell, const Color(0xFF3F6FC4)));
      c.save();
      c.clipPath(p);
      for (final o in const [Offset(-8, -12), Offset(2, -17), Offset(4, -7)]) {
        c.drawCircle(o, 3.4, fill(const Color(0xFFF2C14B)));
      }
      c.drawLine(const Offset(-15, -5), const Offset(12, -5), line(dark(const Color(0xFF3F6FC4), .5), 3));
      c.restore();
      c.drawPath(Path()..moveTo(14, -13)..quadraticBezierTo(17, -19, 21, -18), line(ink, 1.5));
      c.drawCircle(const Offset(14, -10), 2.5, fill(Colors.white));
      c.drawCircle(const Offset(14.8, -10), 1.3, fill(ink));
    case Kind.hog:
      for (var i = 0; i < 2; i++) {
        c.drawLine(Offset(-6.0 + i * 11, -4), Offset(-6.0 + i * 11 + sin(t * .22 + i * pi) * 2.5, 0), line(const Color(0xFF7A3F3A), 4));
      }
      for (var ring = 0; ring < 2; ring++) {
        for (var i = 0; i < 11; i++) {
          final a = pi * .93 + i * pi * .098 + ring * .05, o = Offset(-2 + cos(a) * (12 - ring * 3), -8 + sin(a) * (11 - ring * 3));
          final d = Offset.fromDirection(a, 9), n = Offset.fromDirection(a + pi / 2, 3);
          c.drawPath(Path()..moveTo(o.dx - n.dx, o.dy - n.dy)..lineTo(o.dx + d.dx, o.dy + d.dy)..lineTo(o.dx + n.dx, o.dy + n.dy)..close(), fill(ring == 0 ? const Color(0xFF6A2038) : const Color(0xFFC8374A)));
        }
      }
      const b = Rect.fromLTWH(-15, -18, 27, 17);
      c.drawOval(b, shade(b, const Color(0xFF8E2C46)));
      const f = Rect.fromLTWH(5, -13, 13, 11);
      c.drawOval(f, shade(f, const Color(0xFFE7B08E)));
      c.drawCircle(const Offset(18, -7), 2, fill(ink));
      c.drawCircle(const Offset(11.5, -9), 1.7, fill(ink));
      c.drawLine(const Offset(8.5, -13), const Offset(13.5, -11.4), line(ink, 1.6));
    case Kind.moth:
      final k = sin(t * .45);
      for (final s in const [-1, 1]) {
        c.save();
        c.translate(s * 2.0, -12);
        c.rotate(s * (-.35 + k * .55));
        if (s < 0) c.scale(-1, 1);
        final w = Path()..moveTo(0, 0)..cubicTo(6, -16, 24, -15, 21, -3)..cubicTo(20, 3, 15, 2, 13, 2)..cubicTo(17, 9, 8, 13, 0, 3)..close();
        c.drawPath(w, shade(const Rect.fromLTWH(0, -15, 23, 27), const Color(0xFFF0A24A)));
        c.drawPath(w, line(const Color(0xFF7A3550), 1.4));
        c.drawCircle(const Offset(14, -6), 3.4, fill(const Color(0xFF7A3550)));
        c.drawCircle(const Offset(14, -6), 1.5, fill(cream));
        c.restore();
      }
      const b = Rect.fromLTWH(-5.5, -21, 11, 20);
      c.drawOval(b, shade(b, const Color(0xFF80506B)));
      for (final s in const [-1, 1]) {
        c.drawPath(Path()..moveTo(s * 2, -20)..quadraticBezierTo(s * 4, -27, s * 9, -27), line(const Color(0xFF7A3550), 1.4));
        c.drawCircle(Offset(s * 2.4 + 1, -16), 1.9, fill(Colors.white));
        c.drawCircle(Offset(s * 2.4 + 1.5, -16), 1, fill(ink));
      }
    case Kind.magpie:
      final k = sin(t * .32);
      void wing(double s, Color col) {
        c.save();
        c.translate(-3, -21);
        c.rotate(s * .2 + k * .75);
        final w = Path()..moveTo(6, 0)..cubicTo(0, -9, -16, -19, -40, -19)..lineTo(-32, -11)..lineTo(-35, -6)..lineTo(-25, -3)..lineTo(-26, 3)..lineTo(-14, 4)..lineTo(4, 7)..close();
        c.drawPath(w, shade(const Rect.fromLTWH(-40, -19, 46, 26), col));
        c.drawPath(Path()..moveTo(2, 1)..cubicTo(-8, -6, -16, -9, -24, -9)..lineTo(-13, 0)..close(), fill(cream.withValues(alpha: .9)));
        c.restore();
      }
      wing(1, const Color(0xFF2B2F55));
      c.drawPath(Path()..moveTo(-12, -16)..lineTo(-46, -7)..lineTo(-42, -2)..lineTo(-10, -9)..close(), shade(const Rect.fromLTWH(-46, -16, 36, 16), const Color(0xFF274C73)));
      const b = Rect.fromLTWH(-18, -28, 36, 26);
      c.drawOval(b, shade(b, const Color(0xFF2B2F4C)));
      c.drawOval(const Rect.fromLTWH(-9, -17, 23, 14), fill(cream));
      const h = Rect.fromLTWH(8, -39, 21, 20);
      c.drawOval(h, shade(h, const Color(0xFF2B2F4C)));
      c.drawPath(Path()..moveTo(26, -33)..lineTo(42, -27)..lineTo(26, -24)..close(), shade(const Rect.fromLTWH(26, -33, 16, 9), const Color(0xFFE8A53A)));
      c.drawCircle(const Offset(22, -30), 5.4, line(const Color(0xFFE2B04A), 1.9));
      c.drawCircle(const Offset(22, -30), 4, fill(Colors.white));
      c.drawCircle(const Offset(23.4, -30), 2.1, fill(ink));
      c.drawLine(const Offset(17, -36.5), const Offset(27, -34), line(ink, 2.2));
      wing(0, const Color(0xFF3A4272));
  }
  c.restore();
}
