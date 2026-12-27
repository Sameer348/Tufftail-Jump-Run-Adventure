import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'look.dart';

/// Distant scenery: three strips per realm, painted once and then only moved.
class Backdrop {
  Backdrop(this.realm, {double res = 2}) : _strips = [for (var d = 0; d < 3; d++) _bake(realm, d, res)];
  static const span = 768.0, high = 620.0;
  final int realm;
  final List<ui.Image> _strips;

  void dispose() {
    for (final s in _strips) {
      s.dispose();
    }
  }

  static ui.Image _bake(int realm, int depth, double res) {
    final r = ui.PictureRecorder(), c = Canvas(r)..scale(res);
    _paint(c, realm, depth);
    final p = r.endRecording(), img = p.toImageSync((span * res).round(), (high * res).round());
    p.dispose();
    return img;
  }

  /// [cam] is the view's left edge, [rise] how high the runner stands, both in world units.
  void paint(Canvas c, Size s, double cam, double rise, double t, {double dusk = 0}) {
    final l = looks[realm], full = Offset.zero & s;
    c.drawRect(full, down(full, [for (final (i, k) in l.sky.indexed) mix(k, const [Color(0xFF2B2A6B), Color(0xFF7B3C86), Color(0xFFE8604C), Color(0xFFFFB04F)][i], dusk)], const [0, .3, .55, .8]));
    final sun = Offset(s.width * l.sunAt.dx, s.height * (l.sunAt.dy + dusk * .3)), sc = mix(l.sun, const Color(0xFFFF7A3D), dusk * .8);
    if (l.night || dusk > .5) {
      for (var i = 0; i < 40; i++) {
        c.drawCircle(Offset(noise(i, 3) * s.width, noise(i, 8) * s.height * .45), .6 + noise(i) * .9, fill(cream.withValues(alpha: (.25 + .35 * sin(t * .03 + i).abs()) * (l.night ? 1 : dusk))));
      }
    }
    glow(c, sun, s.width * .75, sc, l.night ? .4 : .65);
    c.drawCircle(sun, l.night ? 24 : 32, fill(sc));
    if (!l.night) {
      for (var i = 0; i < 5; i++) {
        final x = (noise(i, realm) * 700 + t * (.05 + i * .012) - cam * .02) % (s.width + 260) - 130, y = s.height * (.08 + noise(i, 5) * .26), k = .6 + noise(i, 9) * .7;
        cloud(c, Offset(x, y), k, mix(Colors.white, l.sky[2], .25), mix(l.sky[1], l.sky[2], .5), .72);
      }
    }
    for (final (d, img) in _strips.indexed) {
      final f = const [.08, .2, .42][d], y = s.height * .66 - const [512.0, 492.0, 462.0][d] + (rise - 480) * const [.02, .05, .1][d];
      final x0 = -((cam * f) % span), src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
      for (var x = x0; x < s.width; x += span) {
        c.drawImageRect(img, src, Rect.fromLTWH(x, y, span + .5, high), Paint()
          ..filterQuality = FilterQuality.medium
          ..isAntiAlias = false); // soft edges would show as a line where strips meet
      }
      if (realm == 2 && y > 0) c.drawRect(Rect.fromLTRB(0, 0, s.width, y + 1), fill([l.far, l.mid, l.near][d]));
      if (y + high < s.height) c.drawRect(Rect.fromLTRB(0, y + high - 1, s.width, s.height), fill([l.far, l.mid, l.near][d]));
      // Air between the layers.
      final haze = Rect.fromLTWH(0, s.height * .45, s.width, s.height * .55);
      c.drawRect(haze, down(haze, [l.sky[2].withValues(alpha: 0), mix(l.sky[2], l.sky[3], .5).withValues(alpha: const [.34, .2, .1][d])]));
    }
    // Gaps fall away into the dark, so they always read as gaps.
    final pit = Rect.fromLTRB(0, s.height * .66, s.width, s.height);
    c.drawRect(pit, down(pit, [dark(l.deep, .4).withValues(alpha: .1), dark(l.deep, .4).withValues(alpha: .92)], const [0, .7]));
    if (dusk > 0) c.drawRect(full, fill(const Color(0xFF3A1650).withValues(alpha: dusk * .3)));
  }
}

void cloud(Canvas c, Offset o, double k, Color top, Color base, double a) {
  c.save();
  c.translate(o.dx, o.dy);
  c.scale(k);
  final p = Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-62, -8, 124, 20), const Radius.circular(10)));
  for (final (x, y, r) in const [(-36.0, -10.0, 17.0), (-10.0, -21.0, 25.0), (21.0, -15.0, 21.0), (43.0, -5.0, 14.0)]) {
    p.addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
  }
  const r = Rect.fromLTWH(-62, -46, 124, 58);
  c.drawPath(p, down(r, [top.withValues(alpha: a), top.withValues(alpha: a), base.withValues(alpha: a * .8)], const [0, .5, 1]));
  c.restore();
}

/// A ridge that meets itself at both ends of a strip.
Path _ridge(double base, List<(double, int, double)> waves) {
  final p = Path()..moveTo(-2, Backdrop.high);
  for (var x = -2.0; x <= Backdrop.span + 2; x += 6) {
    p.lineTo(x, base + waves.fold(0.0, (a, w) => a + w.$1 * sin(2 * pi * w.$2 * x / Backdrop.span + w.$3)));
  }
  return p..lineTo(Backdrop.span + 2, Backdrop.high)..close();
}

void _paint(Canvas c, int realm, int d) {
  final l = looks[realm], col = [l.far, l.mid, l.near][d], base = lit(col, .16), low = [l.far, l.mid, l.near][d];
  // Draws a shape so that it also continues over the strip's edges.
  void at(double x, double y, void Function() f) {
    for (final w in const [-Backdrop.span, 0.0, Backdrop.span]) {
      c.save();
      c.translate(x + w, y);
      f();
      c.restore();
    }
  }
  void ground(Path p) => c.drawPath(p, down(const Rect.fromLTWH(0, 330, Backdrop.span, 290), [base, low]));
  void block(double x, double y, double w, double h, double slope) {
    final p = Path()..moveTo(x - w / 2 - slope, y)..lineTo(x - w / 2, y - h)..lineTo(x + w / 2, y - h)..lineTo(x + w / 2 + slope, y)..close();
    c.drawPath(p, fill(low));
    c.drawPath(Path()..moveTo(x + w * .16, y)..lineTo(x + w * .1, y - h)..lineTo(x + w / 2, y - h)..lineTo(x + w / 2 + slope, y)..close(), fill(lit(low, .28)));
    for (var i = 1; i < 4; i++) {
      final yy = y - h + h * i * .2;
      c.drawLine(Offset(x - w / 2 - slope * i * .2, yy), Offset(x + w / 2 + slope * i * .2, yy + 3), line(dark(low, .1).withValues(alpha: .5), 3));
    }
  }

  switch (realm) {
    case 0:
      if (d == 0) {
        for (final (x, w, h) in const [(90.0, 120.0, 150.0), (250.0, 56.0, 210.0), (430.0, 170.0, 120.0), (590.0, 66.0, 175.0), (690.0, 90.0, 95.0)]) {
          at(x, 400, () => block(0, 0, w, h, 26));
        }
        ground(_ridge(392, const [(9, 2, 0), (6, 5, 1)]));
      } else if (d == 1) {
        for (final (y, ph) in const [(345.0, 0.0), (400.0, 2.1)]) {
          final waves = [(30.0, 2, ph), (12.0, 3, ph + 1)];
          final p = _ridge(y, waves);
          c.drawPath(p, down(Rect.fromLTWH(0, y - 45, Backdrop.span, 220), [lit(col, .34), low]));
          c.save();
          c.clipPath(p);
          // The side turned from the sun.
          c.translate(-46, 26);
          c.drawPath(_ridge(y, waves), fill(dark(low, .12).withValues(alpha: .55)));
          c.translate(Backdrop.span, 0);
          c.drawPath(_ridge(y, waves), fill(dark(low, .12).withValues(alpha: .55)));
          c.restore();
        }
      } else {
        ground(_ridge(418, const [(14, 2, .4), (5, 5, 0)]));
        for (final (x, w, h, dome) in const [(70.0, 74.0, 84.0, true), (134.0, 60.0, 52.0, false), (390.0, 90.0, 66.0, false), (448.0, 58.0, 112.0, true), (640.0, 70.0, 74.0, true)]) {
          at(x, 432, () {
            final r = Rect.fromLTWH(-w / 2, -h, w, h + 14), wall = lit(col, .2);
            if (dome) c.drawArc(Rect.fromCenter(center: Offset(0, -h), width: w * .84, height: w * .86), pi, pi, true, shade(Rect.fromCenter(center: Offset(0, -h), width: w, height: w), teal.withValues(alpha: 1), hi: .3));
            c.drawRect(r, shade(r, wall, hi: .22, lo: .3));
            c.drawRect(Rect.fromLTWH(-w / 2 - 3, -h - 3, w + 6, 6), fill(lit(wall, .25)));
            for (var i = 0; i < (w ~/ 26); i++) {
              final wr = Rect.fromLTWH(-w / 2 + 11 + i * 25, -h + 18, 10, 17);
              c.drawRRect(RRect.fromRectAndCorners(wr, topLeft: const Radius.circular(5), topRight: const Radius.circular(5)), fill(dark(wall, .55)));
            }
            if (!dome) {
              for (var i = 0; i < 5; i++) {
                c.drawPath(Path()..moveTo(-w / 2 + i * w / 5, -h + 42)..lineTo(-w / 2 + (i + 1) * w / 5, -h + 42)..lineTo(-w / 2 + (i + 1) * w / 5 - 7, -h + 56)..lineTo(-w / 2 + i * w / 5 - 7, -h + 56)..close(), fill(i.isEven ? coral : cream));
              }
            }
          });
        }
        for (final (x, h) in const [(215.0, 104.0), (252.0, 78.0), (540.0, 116.0), (728.0, 88.0)]) {
          at(x, 432, () {
            c.drawPath(Path()..moveTo(0, 6)..quadraticBezierTo(-7, -h * .5, 7, -h), line(dark(col, .2), 7));
            c.drawPath(Path()..moveTo(2, 6)..quadraticBezierTo(-5, -h * .5, 9, -h), line(lit(col, .25), 2));
            for (var i = 0; i < 8; i++) {
              final a = -pi + i * pi / 7, e = Offset(7 + cos(a) * 40, -h + sin(a) * 17 + 15);
              c.drawPath(Path()..moveTo(7, -h)..quadraticBezierTo(7 + cos(a) * 27, -h - 21 + sin(a) * 8, e.dx, e.dy)..quadraticBezierTo(7 + cos(a) * 17, -h - 9 + sin(a) * 4, 7, -h), fill(mix(l.plant, i > 4 ? l.sun : dark(l.near), i > 4 ? .24 : .35)));
            }
          });
        }
      }
    case 1:
      if (d < 2) {
        final n = d == 0 ? 13 : 7;
        for (var i = 0; i < n; i++) {
          at((i + noise(i, d) * .5) * Backdrop.span / n, 440, () {
            final h = (d == 0 ? 150 : 235) + noise(i, 7 + d) * 95, w = d == 0 ? 12.0 : 25.0;
            final trunk = Rect.fromLTWH(-w / 2, -h, w, h + 20);
            c.drawPath(Path()..moveTo(-w, 20)..quadraticBezierTo(-w * .4, -h * .3, -w * .4, -h)..lineTo(w * .4, -h)..quadraticBezierTo(w * .4, -h * .3, w, 20)..close(), Paint()..shader = LinearGradient(colors: [dark(low, .15), low, lit(low, .28)]).createShader(trunk));
            // Leaves in three passes: shade, body, then sunlit clumps on the right.
            final leaf = mix(low, l.plant, .28), size = d == 0 ? .62 : 1.0;
            for (final (pass, tone) in [dark(leaf, .16), leaf, lit(leaf, .2)].indexed) {
              final p = Path();
              for (var k = 0; k < 26; k++) {
                final a = noise(k, i) * 2 * pi, m = sqrt(noise(i, k + 40));
                final o = Offset(cos(a) * m * 74 + pass * 9, sin(a) * m * 50 - pass * 11 - h);
                if (pass == 2 && cos(a) - sin(a) < .3) continue;
                p.addOval(Rect.fromCircle(center: Offset(o.dx * size, -h + (o.dy + h) * size), radius: (const [25.0, 20.0, 8.5][pass] + noise(k, 9) * 7) * size));
              }
              c.drawPath(p, fill(tone));
            }
          });
        }
        ground(_ridge(d == 0 ? 410 : 424, const [(10, 3, 0), (6, 7, 1)]));
        if (d == 1) {
          for (var i = 0; i < 5; i++) {
            at(90 + i * 154, 0, () => c.drawPath(Path()..moveTo(90, 60)..lineTo(128, 60)..lineTo(-10, 520)..lineTo(-92, 520)..close(), Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00FFFFFF), Color(0x38FFFBC4), Color(0x00FFFFFF)]).createShader(const Rect.fromLTWH(-92, 60, 220, 460))));
          }
        }
      } else {
        for (var i = 0; i < 9; i++) {
          at(i * 86 + noise(i) * 34, 440, () {
            for (var k = 0; k < 9; k++) {
              final a = -pi * .93 + k * pi * .108, len = 52 + noise(i, k) * 42, e = Offset(cos(a) * len, sin(a) * len + 20);
              final f = Path()..moveTo(0, 10)..quadraticBezierTo(cos(a) * len * .5 - 5, sin(a) * len * .95, e.dx, e.dy)..quadraticBezierTo(cos(a) * len * .45 + 6, sin(a) * len * .6, 0, 10);
              c.drawPath(f, fill(mix(low, l.plant, .15 + k * .055)));
            }
          });
        }
        ground(_ridge(432, const [(9, 3, .4), (5, 8, 0)]));
      }
    case 2:
      c.drawRect(Rect.fromLTWH(0, 0, Backdrop.span, const [121.0, 67.0, 0.0][d]), fill(low));
      for (var i = 0; i < const [7, 6, 8][d]; i++) {
        final n = const [7, 6, 8][d], x = (i + noise(i, 20 + d) * .6) * Backdrop.span / n;
        at(x, 0, () {
          final roof = const [120.0, 66.0, -4.0][d];
          final w = 34 + noise(i, d) * 46, hang = roof + 40 + noise(i, 4 + d) * const [150, 130, 90][d], rise = 70 + noise(i, 11 + d) * 130;
          Paint p(Rect r) => Paint()..shader = LinearGradient(colors: [dark(low, .2), low, lit(low, .2)]).createShader(r);
          c.drawPath(Path()..moveTo(-w, roof)..quadraticBezierTo(-w * .3, roof + (hang - roof) * .4, 0, hang)..quadraticBezierTo(w * .3, roof + (hang - roof) * .4, w, roof)..close(), p(Rect.fromLTWH(-w, 0, w * 2, hang)));
          c.drawPath(Path()..moveTo(-w + 20, 460)..quadraticBezierTo(8, 450 - rise * .4, 20, 440 - rise)..quadraticBezierTo(34, 450 - rise * .4, w + 20, 460)..close(), p(Rect.fromLTWH(-w, 440 - rise, w * 2, rise)));
          if (d > 0) {
            final o = Offset(w * .8 + 16, 434), cc = i.isEven ? const Color(0xFF69E3D6) : const Color(0xFFE07BD8);
            glow(c, o - const Offset(0, 22), 84, cc, .38);
            for (final (dx, h, lean) in const [(-13.0, 36.0, -9.0), (0.0, 58.0, 2.0), (12.0, 31.0, 11.0)]) {
              final q = Path()..moveTo(o.dx + dx - 7, o.dy)..lineTo(o.dx + dx - 6 + lean, o.dy - h + 11)..lineTo(o.dx + dx + lean, o.dy - h)..lineTo(o.dx + dx + 7 + lean, o.dy - h + 9)..lineTo(o.dx + dx + 7, o.dy)..close();
              c.drawPath(q, shade(Rect.fromLTWH(o.dx + dx - 8, o.dy - h, 18, h), cc, hi: .55, lo: .5));
              c.drawLine(Offset(o.dx + dx + lean, o.dy - h), Offset(o.dx + dx + 1, o.dy), line(Colors.white.withValues(alpha: .4), 1.2));
            }
          }
        });
      }
      ground(_ridge(428, const [(13, 2, 1), (6, 5, 0)]));
    default:
      if (d == 1) {
        for (final (x, y, k) in const [(130.0, 270.0, 1.0), (410.0, 345.0, .75), (640.0, 235.0, .9)]) {
          at(x, y, () {
            c.scale(k);
            c.drawPath(Path()..moveTo(-92, 0)..quadraticBezierTo(-52, 56, -10, 104)..quadraticBezierTo(34, 62, 92, 0)..close(), shade(const Rect.fromLTWH(-92, 0, 184, 104), low));
            c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-96, -9, 192, 19), const Radius.circular(10)), shade(const Rect.fromLTWH(-96, -9, 192, 19), const Color(0xFF8CC3A0)));
            c.drawPath(Path()..moveTo(-19, -4)..lineTo(-12, -78)..lineTo(12, -78)..lineTo(19, -4)..close(), shade(const Rect.fromLTWH(-19, -78, 38, 74), cream));
            c.drawArc(const Rect.fromLTWH(-15, -96, 30, 36), pi, pi, true, fill(coral));
            c.drawRRect(RRect.fromRectAndCorners(const Rect.fromLTWH(-6, -24, 12, 20), topLeft: const Radius.circular(6), topRight: const Radius.circular(6)), fill(const Color(0xFF6A4B7E)));
            for (var i = 0; i < 4; i++) {
              c.save();
              c.translate(0, -76);
              c.rotate(i * pi / 2 + x * .01);
              c.drawRect(const Rect.fromLTWH(0, -1.5, 54, 3), fill(const Color(0xFF7D5B77)));
              c.drawRect(const Rect.fromLTWH(13, 1, 39, 11), fill(i.isEven ? const Color(0xFFFFD98A) : const Color(0xFFF59B9B)));
              c.restore();
            }
            c.drawCircle(const Offset(56, -26), 22, shade(const Rect.fromLTWH(34, -48, 44, 44), l.plant));
            c.drawRect(const Rect.fromLTWH(53, -10, 6, 10), fill(const Color(0xFF7D5B77)));
          });
        }
      }
      for (var row = 0; row < 2; row++) {
        for (var i = 0; i < 9; i++) {
          at(i * 86 + noise(i, d * 9 + row) * 40, 400 + row * 44 + noise(i, 40 + d) * 24, () => cloud(c, Offset.zero, 1.1 + noise(i, d + 3) * .8, lit(col, .5 - row * .12), low, 1));
        }
      }
      c.drawRect(const Rect.fromLTWH(0, 452, Backdrop.span, 170), down(const Rect.fromLTWH(0, 440, Backdrop.span, 180), [lit(col, .16), low]));
  }
}
