// Draws the icon from the game itself: flutter test tool/art.dart
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart' hide Hero;
import 'package:flutter_test/flutter_test.dart';
import 'package:tufftail/render/figures.dart';
import 'package:tufftail/render/look.dart';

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

void main() => testWidgets('icons', (t) async => t.runAsync(() async {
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
}));
