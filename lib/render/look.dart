import 'dart:math';
import 'package:flutter/material.dart';

const ink = Color(0xFF2B1B33), cream = Color(0xFFFFF3DC), amber = Color(0xFFFFB92E), coral = Color(0xFFE8503A), teal = Color(0xFF1F8A86);

/// Colours of one realm. The sun always stands high on the right.
class Look {
  const Look({required this.sky, required this.sun, required this.sunAt, required this.far, required this.mid, required this.near, required this.cap, required this.capLit, required this.soil, required this.deep, required this.plant, required this.mote, this.night = false});
  final List<Color> sky;
  final Color sun, far, mid, near, cap, capLit, soil, deep, plant, mote;
  final Offset sunAt;
  final bool night;
}

const looks = [
  Look(sky: [Color(0xFF3E8FB8), Color(0xFF9CCFC9), Color(0xFFFFE0A3), Color(0xFFFFB870)], sun: Color(0xFFFFF2C4), sunAt: Offset(.74, .2),
    far: Color(0xFFE3A983), mid: Color(0xFFD08457), near: Color(0xFFAD5A3C), cap: Color(0xFFF0B84F), capLit: Color(0xFFFFE08C), soil: Color(0xFFC06A3A), deep: Color(0xFF6E2F2C), plant: Color(0xFF5E8F56), mote: Color(0xFFFFEBB0)),
  Look(sky: [Color(0xFF1E6B6E), Color(0xFF58A98A), Color(0xFFC4DE98), Color(0xFFF2EDB0)], sun: Color(0xFFFFFBD0), sunAt: Offset(.7, .16),
    far: Color(0xFF7DB594), mid: Color(0xFF3F846C), near: Color(0xFF22564F), cap: Color(0xFF6DB23F), capLit: Color(0xFFC3E565), soil: Color(0xFF7A5436), deep: Color(0xFF2E2430), plant: Color(0xFF2F8A55), mote: Color(0xFFF4FFB0)),
  Look(sky: [Color(0xFF140F33), Color(0xFF2A1E5C), Color(0xFF3F3A86), Color(0xFF2F6A8C)], sun: Color(0xFF8FF3E4), sunAt: Offset(.72, .24),
    far: Color(0xFF453B86), mid: Color(0xFF322760), near: Color(0xFF1F1843), cap: Color(0xFF3FA79C), capLit: Color(0xFF9BF5DA), soil: Color(0xFF55407F), deep: Color(0xFF1C1337), plant: Color(0xFFD36BC6), mote: Color(0xFF9FFFE6), night: true),
  Look(sky: [Color(0xFF4A63B8), Color(0xFF97A5DE), Color(0xFFF6C7CF), Color(0xFFFFE3C0)], sun: Color(0xFFFFFAE6), sunAt: Offset(.72, .18),
    far: Color(0xFFC3BEE6), mid: Color(0xFFA79BD4), near: Color(0xFF8278BC), cap: Color(0xFFEEF1FF), capLit: Color(0xFFFFFFFF), soil: Color(0xFF8E7FC4), deep: Color(0xFF453C82), plant: Color(0xFFE77F96), mote: Color(0xFFFFFFFF)),
];

/// A runner's colours, price and one small talent.
class Hero {
  const Hero(this.name, this.fur, this.belly, this.scarf, this.tuft, this.price, this.talent, {this.hearts = 3, this.glide = 34});
  final String name, talent;
  final Color fur, belly, scarf, tuft;
  final int price, hearts, glide;
}

const heroes = [
  Hero('Pim', Color(0xFFDD9A55), Color(0xFFFFE9C9), teal, Color(0xFF4A2B3A), 0, 'Ready for anything'),
  Hero('Fig', Color(0xFF8C5B7C), Color(0xFFF3D7E0), Color(0xFFF2B233), Color(0xFFFFF3DC), 250, 'Glides longer', glide: 48),
  Hero('Sorrel', Color(0xFFB8502F), Color(0xFFFFD9B0), Color(0xFF2F5FA8), Color(0xFF2B1B33), 600, 'One extra heart', hearts: 4),
  Hero('Luna', Color(0xFFB9BEDB), Color(0xFFFFFFFF), Color(0xFFD9447A), Color(0xFF39407A), 1200, 'Extra heart and longer glide', hearts: 4, glide: 48),
];

Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
Color dark(Color c, [double t = .3]) => mix(c, const Color(0xFF1E1033), t);
Color lit(Color c, [double t = .3]) => mix(c, const Color(0xFFFFF6D8), t);
Paint fill(Color c) => Paint()..color = c;
Paint line(Color c, double w) => Paint()..color = c..style = PaintingStyle.stroke..strokeWidth = w..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;

/// Lit from the upper right.
Paint shade(Rect r, Color c, {double hi = .35, double lo = .38}) => Paint()..shader = LinearGradient(begin: const Alignment(.7, -1), end: const Alignment(-.7, 1), colors: [lit(c, hi), c, dark(c, lo)], stops: const [0, .45, 1]).createShader(r);
Paint down(Rect r, List<Color> c, [List<double>? stops]) => Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: c, stops: stops).createShader(r);
void glow(Canvas c, Offset o, double r, Color col, double a) =>
  c.drawCircle(o, r, Paint()..shader = RadialGradient(colors: [col.withValues(alpha: a), col.withValues(alpha: a * .35), col.withValues(alpha: 0)], stops: const [0, .4, 1]).createShader(Rect.fromCircle(center: o, radius: r)));

/// Steady pseudo-random number in 0..1 for a place.
double noise(int a, [int b = 0]) {
  final v = sin(a * 127.1 + b * 311.7) * 43758.5453;
  return v - v.floorToDouble();
}
