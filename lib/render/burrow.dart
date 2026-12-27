import 'dart:math';
import 'package:flutter/material.dart' hide Hero;
import 'backdrop.dart';
import 'figures.dart';
import 'look.dart';

/// The runner's home. [built] says which of the eight buildings stand.
class Burrow {
  Burrow(this.back);
  final Backdrop back;

  void paint(Canvas canvas, Size size, double t, bool Function(int) built, int hero, {double ground = .66}) {
    final k = max(size.width / 390, size.height / 1000), v = size / k, l = looks[0];
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(k);
    canvas.save();
    canvas.translate(0, v.height * (ground - .66));
    back.paint(canvas, Size(v.width, v.height * (1.66 - ground)), 210 + sin(t * .002) * 60, 480, t);
    canvas.restore();
    final c = canvas, w = v.width, gy = v.height * ground;
    void at(double x, double y, void Function() f) {
      c.save();
      c.translate(w / 2 + x, gy + y);
      f();
      c.restore();
    }

    if (built(6)) at(118, -58, () => _dome(c, t));
    if (built(5)) at(-128, -60, () => _mill(c, t));
    // The mound.
    final mound = Path()..moveTo(-20, gy + 40)..lineTo(-20, gy - 26)..cubicTo(w * .14, gy - 74, w * .28, gy - 132, w * .5, gy - 134)..cubicTo(w * .74, gy - 132, w * .84, gy - 66, w + 20, gy - 38)..lineTo(w + 20, gy + 40)..close();
    final mr = Rect.fromLTWH(0, gy - 134, w, 170);
    c.drawPath(mound, Paint()..shader = const LinearGradient(begin: Alignment(.7, -1), end: Alignment(-.5, 1), colors: [Color(0xFFF7CC72), Color(0xFFD98F4B), Color(0xFFA9583A)]).createShader(mr));
    c.save();
    c.clipPath(mound);
    for (var i = 0; i < 5; i++) {
      c.drawPath(Path()..moveTo(-10, gy - 88 + i * 27)..cubicTo(w * .3, gy - 122 + i * 27, w * .65, gy - 66 + i * 27, w + 10, gy - 98 + i * 27), line(const Color(0xFFB4683C).withValues(alpha: .28), 3));
    }
    c.restore();
    c.drawPath(Path()..moveTo(-20, gy - 26)..cubicTo(w * .14, gy - 74, w * .28, gy - 132, w * .5, gy - 134)..cubicTo(w * .74, gy - 132, w * .84, gy - 66, w + 20, gy - 38), line(const Color(0xFFFFEBA8), 5));
    // Door and windows.
    at(0, 0, () {
      const hole = Rect.fromLTWH(-31, -70, 62, 76);
      c.drawRRect(RRect.fromRectAndRadius(hole.inflate(7), const Radius.circular(38)), shade(hole.inflate(7), const Color(0xFFE8C39A)));
      c.drawRRect(RRect.fromRectAndRadius(hole, const Radius.circular(31)), shade(hole, teal));
      for (final x in const [-15.0, 0.0, 15.0]) {
        c.drawLine(Offset(x, -60), Offset(x, 2), line(dark(teal, .35), 1.6));
      }
      c.drawCircle(const Offset(20, -28), 3.4, fill(amber));
      for (final (x, y, r) in const [(-74.0, -52.0, 12.0), (72.0, -60.0, 13.0), (38.0, -100.0, 8.0)]) {
        glow(c, Offset(x, y), r * 2.6, amber, .4);
        c.drawCircle(Offset(x, y), r + 4, fill(const Color(0xFFE8C39A)));
        c.drawCircle(Offset(x, y), r, fill(const Color(0xFFFFD873)));
        c.drawLine(Offset(x - r, y), Offset(x + r, y), line(const Color(0xFFA9623B), 2));
        c.drawLine(Offset(x, y - r), Offset(x, y + r), line(const Color(0xFFA9623B), 2));
      }
    });
    if (built(7)) at(0, 0, () => _arch(c, t));
    // Ground.
    final gr = Rect.fromLTWH(-10, gy, w + 20, v.height - gy + 10);
    c.drawRect(gr, down(gr, [l.soil, l.deep], const [0, .55]));
    for (var i = 0; i < 22; i++) {
      final r = Rect.fromCenter(center: Offset(noise(i, 1) * w, gy + 36 + noise(i, 2) * 260), width: 9 + noise(i) * 16, height: 7 + noise(i) * 9);
      c.drawOval(r, shade(r, mix(l.soil, l.deep, .4), hi: .2));
    }
    final cap = Path()..moveTo(-10, gy - 3);
    cap.lineTo(w + 10, gy - 3);
    for (var x = w + 10; x > -14; x -= 5) {
      cap.lineTo(x, gy + 13 + sin(x * .11) * 3 + sin(x * .043) * 3);
    }
    c.drawPath(cap.shift(const Offset(-1, 5)), fill(mix(l.soil, l.deep, .6)));
    c.drawPath(cap..close(), down(Rect.fromLTWH(0, gy - 3, w, 20), [l.capLit, l.cap, dark(l.cap, .25)]));
    if (built(4)) at(-164, 0, () => _mast(c, t));
    if (built(3)) at(158, 0, () => _well(c));
    if (built(2)) at(-104, 0, () => _stall(c));
    if (built(1)) at(0, 0, () => _flowers(c, t));
    if (built(0)) at(0, 0, () => _lanterns(c, t));
    at(76, 0, () {
      c.drawOval(const Rect.fromLTWH(-28, -3, 56, 9), fill(ink.withValues(alpha: .3)));
      c.scale(1.75);
      runner(c, heroes[hero], Pose(t: t, speed: 0));
    });
    canvas.restore();
  }

  static void _lanterns(Canvas c, double t) {
    for (final x in const [-50.0, 48.0]) {
      c.drawLine(Offset(x, 2), Offset(x, -58), line(const Color(0xFF6B3A2A), 4));
      final o = Offset(x, -64);
      glow(c, o, 44, amber, .5 + sin(t * .06 + x) * .06);
      final r = Rect.fromCenter(center: o, width: 19, height: 22);
      c.drawOval(r, shade(r, const Color(0xFFFFC23F), hi: .7));
      c.drawLine(o.translate(-5, -11), o.translate(5, -11), line(const Color(0xFF6B3A2A), 3));
      c.drawLine(o.translate(-5, 11), o.translate(5, 11), line(const Color(0xFF6B3A2A), 3));
    }
  }

  static void _flowers(Canvas c, double t) {
    for (var i = 0; i < 13; i++) {
      final x = i < 7 ? -186.0 + i * 13 : 104.0 + (i - 7) * 14, h = 13 + noise(i, 4) * 12, s = sin(t * .04 + i) * 1.5;
      c.drawLine(Offset(x, 2), Offset(x + s, -h), line(const Color(0xFF4C8D54), 2.4));
      for (var k = 0; k < 5; k++) {
        c.drawCircle(Offset(x + s, -h) + Offset.fromDirection(k * 2 * pi / 5, 4), 3.3, fill(const [Color(0xFFF25FA5), Color(0xFFFFF3DC), Color(0xFFE8503A)][i % 3]));
      }
      c.drawCircle(Offset(x + s, -h), 2.6, fill(amber));
    }
  }

  static void _stall(Canvas c) {
    const table = Rect.fromLTWH(-32, -26, 64, 28);
    for (final x in const [-32.0, 32.0]) {
      c.drawLine(Offset(x, 0), Offset(x, -70), line(const Color(0xFF7A4630), 4));
    }
    c.drawRect(table, shade(table, const Color(0xFFB26B43)));
    c.drawLine(const Offset(-35, -27), const Offset(35, -27), line(const Color(0xFFE9B27C), 5));
    for (var i = 0; i < 6; i++) {
      final x = -39 + i * 13.0;
      c.drawPath(Path()..moveTo(x + 4, -84)..lineTo(x + 15, -84)..lineTo(x + 13, -62)..quadraticBezierTo(x + 6.5, -54, x, -62)..close(), fill(i.isEven ? coral : cream));
    }
    const pot = Rect.fromLTWH(-20, -45, 20, 16);
    c.drawOval(pot, shade(pot, teal));
    c.drawLine(const Offset(-1, -38), const Offset(7, -43), line(teal, 3.4));
    for (final x in const [13.0, 24.0]) {
      c.drawArc(Rect.fromCenter(center: Offset(x, -35), width: 9, height: 11), 0, pi, true, fill(cream));
    }
  }

  static void _well(Canvas c) {
    const wall = Rect.fromLTWH(-23, -26, 46, 29);
    c.drawRect(wall, shade(wall, const Color(0xFFB9A39C)));
    for (var i = 0; i < 9; i++) {
      final r = Rect.fromLTWH(-22 + (i % 3) * 15.0, -25 + (i ~/ 3) * 9.4, 13, 7.6);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(2.4)), line(const Color(0xFF7D6570), 1.2));
    }
    for (final x in const [-20.0, 20.0]) {
      c.drawLine(Offset(x, -24), Offset(x, -60), line(const Color(0xFF7A4630), 4));
    }
    c.drawPath(Path()..moveTo(-33, -56)..lineTo(0, -80)..lineTo(33, -56)..close(), shade(const Rect.fromLTWH(-33, -80, 66, 24), coral));
    c.drawLine(const Offset(0, -58), const Offset(0, -38), line(cream, 1.6));
    const b = Rect.fromLTWH(-6, -39, 12, 11);
    c.drawRect(b, shade(b, const Color(0xFF9C5D3C)));
  }

  static void _mast(Canvas c, double t) {
    c.drawLine(const Offset(0, 2), const Offset(0, -176), line(const Color(0xFF7A4630), 5));
    c.drawLine(const Offset(1.4, 0), const Offset(1.4, -174), line(const Color(0xFFC98C5C), 1.4));
    for (var i = 0; i < 7; i++) {
      final k = i / 6, o = Offset(k * 96, -172 + k * 74 + sin(k * pi) * 26);
      c.drawPath(Path()..moveTo(o.dx - 6, o.dy)..lineTo(o.dx + 6, o.dy)..lineTo(o.dx + sin(t * .07 + i) * 2, o.dy + 14)..close(), fill(const [coral, amber, teal, cream][i % 4]));
    }
    c.save();
    c.translate(24 + sin(t * .02) * 6, -226 + cos(t * .027) * 5);
    c.drawLine(const Offset(0, 14), Offset(-24 - sin(t * .02) * 6, 52), line(ink.withValues(alpha: .5), 1));
    kite(c, t);
    c.restore();
  }

  static void _mill(Canvas c, double t) {
    final p = Path()..moveTo(-24, 40)..lineTo(-15, -84)..lineTo(15, -84)..lineTo(24, 40)..close();
    c.drawPath(p, shade(const Rect.fromLTWH(-24, -84, 48, 124), const Color(0xFFF1DCC0)));
    c.drawArc(const Rect.fromLTWH(-19, -106, 38, 44), pi, pi, true, shade(const Rect.fromLTWH(-19, -106, 38, 24), coral));
    c.save();
    c.translate(0, -82);
    for (var i = 0; i < 4; i++) {
      c.save();
      c.rotate(i * pi / 2 + t * .012);
      c.drawRect(const Rect.fromLTWH(0, -1.5, 62, 3), fill(const Color(0xFF7A4630)));
      c.drawRect(const Rect.fromLTWH(14, 1, 46, 13), fill(i.isEven ? cream : amber));
      c.restore();
    }
    c.drawCircle(Offset.zero, 5, fill(const Color(0xFF7A4630)));
    c.restore();
  }

  static void _dome(Canvas c, double t) {
    const base = Rect.fromLTWH(-30, -34, 60, 74), d = Rect.fromLTWH(-34, -70, 68, 72);
    c.drawRect(base, shade(base, const Color(0xFFE9CDA9)));
    c.save();
    c.translate(12, -52);
    c.rotate(-.9);
    const tube = Rect.fromLTWH(0, -7, 46, 14);
    c.drawRect(tube, shade(tube, const Color(0xFFC98C3C)));
    c.drawRect(const Rect.fromLTWH(42, -9, 7, 18), fill(amber));
    c.restore();
    c.drawArc(d, pi, pi, true, shade(d, const Color(0xFF39407A)));
    for (var i = 0; i < 7; i++) {
      c.drawCircle(Offset(-22 + noise(i, 3) * 40, -58 + noise(i, 8) * 20), 1.5, fill(amber.withValues(alpha: .6 + .4 * sin(t * .05 + i))));
    }
  }

  static void _arch(Canvas c, double t) {
    glow(c, const Offset(0, -92), 110, amber, .4);
    final a = Path()..moveTo(-70, 2)..lineTo(-70, -58)..arcToPoint(const Offset(70, -58), radius: const Radius.circular(70))..lineTo(70, 2);
    c.drawPath(a, line(const Color(0xFFA9623B), 14));
    c.drawPath(a, line(const Color(0xFFFFD873), 8));
    for (var i = 0; i < 9; i++) {
      final an = pi + i * pi / 8, o = const Offset(0, -58) + Offset.fromDirection(an, 86);
      c.drawLine(o, o + Offset.fromDirection(an, 10 + sin(t * .05 + i) * 3), line(amber, 5));
    }
  }
}
