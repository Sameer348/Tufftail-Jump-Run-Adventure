// Draws the icon and every store picture from the game itself: flutter test tool/art.dart
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart' hide Hero;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tufftail/render/backdrop.dart';
import 'package:tufftail/render/burrow.dart';
import 'package:tufftail/render/figures.dart';
import 'package:tufftail/render/look.dart';
import 'package:tufftail/render/scene.dart';
import 'package:tufftail/sim/levels.dart';
import 'package:tufftail/sim/world.dart';
import 'package:tufftail/ui/home.dart';
import '../test/bot.dart';

Future<void> save(String path, double w, double h, void Function(Canvas) draw) async {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  final img = await r.endRecording().toImage(w.round(), h.round());
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}

void iconBack(Canvas c, double s) {
  final r = Rect.fromLTWH(0, 0, s, s), o = Offset(s * .56, s * .46);
  c.drawRect(r, down(r, const [Color(0xFF1F8FA8), Color(0xFF6CC5BE), Color(0xFFFFDD94)]));
  c.save();
  c.translate(o.dx, o.dy);
  for (var i = 0; i < 14; i++) {
    c.rotate(2 * pi / 14);
    c.drawPath(Path()..moveTo(0, 0)..lineTo(-s * .085, -s)..lineTo(s * .085, -s)..close(), fill(cream.withValues(alpha: .16)));
  }
  c.restore();
  glow(c, o, s * .6, cream, .75);
  c.drawCircle(o, s * .34, fill(const Color(0xFFFFC94A)));
  c.drawCircle(o, s * .34, line(const Color(0xFFFFE9A8), s * .016));
}

/// Pim in mid-leap, filling [s] by [k].
void iconHero(Canvas c, double s, double k) {
  c.save();
  c.translate(s * .5, s * .5);
  c.scale(s * k / 62);
  c.translate(5, 28);
  for (final p in const [Pose(t: 30, ground: false, vy: 1.4)]) {
    runner(c, heroes[0], p);
  }
  c.restore();
}

/// Real play: the bot finds a way to [when], then the scene follows the same taps.
Scene stage(int level, bool Function(World) when, {int hero = 0}) {
  final found = search(openLevel(level - 1), (w) => when(w) && w.hearts == w.maxHearts, budget: 80000);
  if (found == null) throw StateError('level $level never gets there');
  final w = openLevel(level - 1), s = Scene(w, (level - 1) ~/ perRealm, hero: hero);
  for (final hold in found.$2) {
    if (hold && !w.hold) w.press();
    if (!hold && w.hold) w.release();
    for (var i = 0; i < 5 && !when(w); i++) {
      w.step();
      s.tick();
    }
  }
  return s;
}

Scene dusk() {
  final w = openRush(20261229), s = Scene(w, 0, hero: 1);
  while (w.x < 21 * tile) {
    w.step();
    s.tick();
  }
  w.press();
  for (var i = 0; i < 17; i++) {
    w.step();
    s.tick();
  }
  w.time = 330;
  return s;
}

void caption(Canvas c, String text, double w, double h) {
  final size = min(w * .112, h * .062);
  for (final p in [line(ink, size * .3), fill(cream)]) {
    TextPainter(text: TextSpan(text: text, style: TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: size, height: 1.08, foreground: p)), textAlign: TextAlign.center, textDirection: TextDirection.ltr)
      ..layout(minWidth: w * .9, maxWidth: w * .9)
      ..paint(c, Offset(w * .05, h * .065));
  }
}

bool nearPetal(World w, int i, double d) => (w.x - (w.petals[i] % w.cols + .5) * tile).abs() < d && !w.taken.contains(w.petals[i]) && ((w.petals[i] ~/ w.cols + .5) * tile - w.y).abs() < 110;

void banner(Canvas c) {
  final back = Backdrop(0);
  c.save();
  c.scale(1.25);
  c.translate(0, -64);
  back.paint(c, const Size(820, 560), 330, 480, 60);
  c.restore();
  final l = looks[0];
  final g = Path()..moveTo(0, 424)..lineTo(1024, 424)..lineTo(1024, 500)..lineTo(0, 500)..close();
  c.drawPath(g, down(const Rect.fromLTWH(0, 424, 1024, 76), [l.soil, dark(l.soil, .35)]));
  final cap = Path()..moveTo(0, 418)..lineTo(1024, 418);
  for (var x = 1024.0; x > -8; x -= 8) {
    cap.lineTo(x, 444 + sin(x * .05) * 5 + sin(x * .021) * 4);
  }
  c.drawPath(cap.shift(const Offset(-2, 7)), fill(dark(l.soil, .4)));
  c.drawPath(cap..close(), down(const Rect.fromLTWH(0, 418, 1024, 32), [l.capLit, l.cap, dark(l.cap, .25)]));
  void at(double x, double y, double k, void Function() f) {
    c.save();
    c.translate(x, y);
    c.scale(k);
    f();
    c.restore();
  }
  at(890, 420, 2.5, () => foe(c, Kind.beetle, 12, -1));
  for (final (x, y) in const [(560.0, 330.0), (612.0, 262.0), (850.0, 205.0), (908.0, 262.0)]) {
    at(x, y, 2.1, () => seed(c, Offset.zero, 4));
  }
  at(935, 130, 2.0, () => petal(c, Offset.zero, 10));
  at(725, 372, 4.1, () => runner(c, heroes[0], const Pose(t: 30, ground: false, vy: 1.2, glide: true)));
  at(62, 128, 1.36, () => paintLogo(c));
}

void main() => testWidgets('art', (t) async => t.runAsync(() async {
  await (FontLoader('Fredoka')..addFont(rootBundle.load('assets/fonts/Fredoka-SemiBold.ttf'))).load();
  const res = 'android/app/src/main/res', ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  void full(Canvas c, double s) {
    iconBack(c, s);
    iconHero(c, s, .92);
  }
  await save('store/icon_1024.png', 1024, 1024, (c) => full(c, 1024));
  await save('store/play_icon_512.png', 512, 512, (c) => full(c, 512));
  await save('docs/icon.png', 256, 256, (c) => full(c, 256));
  for (final f in Directory(ios).listSync().whereType<File>().where((f) => f.path.endsWith('.png'))) {
    final s = f.readAsBytesSync().buffer.asByteData().getUint32(16).toDouble();
    await save(f.path, s, s, (c) => full(c, s));
  }
  for (final (d, k) in const [('mdpi', 1.0), ('hdpi', 1.5), ('xhdpi', 2.0), ('xxhdpi', 3.0), ('xxxhdpi', 4.0)]) {
    await save('$res/mipmap-$d/ic_launcher.png', 48 * k, 48 * k, (c) => full(c, 48 * k));
    await save('$res/mipmap-$d/ic_launcher_background.png', 108 * k, 108 * k, (c) => iconBack(c, 108 * k));
    await save('$res/mipmap-$d/ic_launcher_foreground.png', 108 * k, 108 * k, (c) => iconHero(c, 108 * k, .6));
  }
  await save('store/feature_graphic_1024x500.png', 1024, 500, banner);
  await save('docs/banner.png', 1024, 500, banner);

  final shots = <(String, void Function(Canvas, Size))>[
    for (final (text, scene) in [
      ('One tap to run and jump', stage(1, (w) => !w.ground && w.vy < 0 && w.dir == 1 && w.x > 10 * tile && w.safeY - w.y > 45)),
      ('Glide on your tail', stage(4, (w) => w.gliding && w.glide < 22 && w.x > 40 * tile)),
      ('Bounce on beetles', stage(2, (w) => w.stomps == 1 && w.vy > -5)),
      ('Kick up tall walls', stage(9, (w) => w.dir == -1 && w.vy < -3 && w.vy > -6 && w.safeY - w.y > 110)),
      ('Explore glowing caves', stage(13, (w) => !w.ground && w.vy.abs() < 2 && w.x > 46 * tile && w.cell(w.x ~/ tile + 2, w.y ~/ tile + 2) != '.')),
      ('Catch the magpie thief', stage(24, (w) => !w.ground && w.vy > -4 && w.foes.any((f) => f.kind == Kind.magpie && (f.x0 - w.x - 45).abs() < 45 && f.y0 - w.y > 12), hero: 3)),
      ('Race the sunset', dusk()),
    ]) (text, scene.paint),
    ('Build your own burrow', (c, s) => Burrow(Backdrop(0)).paint(c, s, 120, (_) => true, 0, ground: .66)),
  ];
  for (final (dir, w, h) in const [('play_phone', 1080.0, 1920.0), ('play_tablet_7', 1200.0, 1920.0), ('play_tablet_10', 1600.0, 2560.0), ('ios_iphone_6.9', 1320.0, 2868.0), ('ios_ipad_13', 2064.0, 2752.0)]) {
    for (final (i, (text, paint)) in shots.indexed) {
      await save('store/screenshots/$dir/${i + 1}.png', w, h, (c) {
        c.save();
        paint(c, Size(w, h));
        c.restore();
        caption(c, text, w, h);
      });
    }
  }
}));
