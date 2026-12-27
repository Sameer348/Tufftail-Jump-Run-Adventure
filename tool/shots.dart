// Frames of play and a pose sheet, without a device:
// flutter test tool/shots.dart --dart-define=LEVELS=1,7,13,19
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart' hide Hero;
import 'package:flutter_test/flutter_test.dart';
import 'package:tufftail/render/figures.dart';
import 'package:tufftail/render/look.dart';
import 'package:tufftail/render/scene.dart';
import 'package:tufftail/sim/levels.dart';
import 'package:tufftail/sim/world.dart';

Future<void> save(String path, Size s, void Function(Canvas) draw) async {
  final r = ui.PictureRecorder();
  draw(Canvas(r));
  final img = await r.endRecording().toImage(s.width.round(), s.height.round());
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
}

void main() {
  testWidgets('poses', (t) async => t.runAsync(() async => save('build/shots/poses.png', const Size(1400, 1000), (c) {
    c.drawColor(const Color(0xFF9CCFC9), BlendMode.src);
    c.scale(3.4);
    void at(double x, double y, void Function() f) {
      c.save();
      c.translate(x, y);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: 26, height: 5), fill(Colors.black12));
      f();
      c.restore();
    }
    for (var i = 0; i < 6; i++) {
      at(40 + i * 66, 75, () => runner(c, heroes[0], Pose(dist: i * 7.7, t: i * 9 + 20)));
    }
    final poses = const [Pose(t: 30, speed: 0), Pose(t: 30, ground: false, vy: -7), Pose(t: 30, ground: false, vy: 5), Pose(t: 30, ground: false, vy: 1.2, glide: true), Pose(t: 30, ground: false, wall: 1, vy: 1), Pose(t: 30, hurt: true, ground: false, vy: -3)];
    for (final (i, p) in poses.indexed) {
      at(40 + i * 66, 160, () => runner(c, heroes[i % 4], p));
    }
    for (final (i, k) in Kind.values.indexed) {
      at(40 + i * 75, 225, () => foe(c, k, 12, i == 3 ? -1 : 1));
    }
    at(350, 262, () => lantern(c, Offset.zero, 1, 3));
    seed(c, const Offset(20, 265), 0);
    petal(c, const Offset(55, 262), 0);
    petal(c, const Offset(95, 262), 0, ghost: true);
    jar(c, const Offset(130, 280));
    bloom(c, const Offset(175, 280), 0, 0);
    bloom(c, const Offset(215, 280), 1, 0);
    windPad(c, const Offset(255, 280), 9);
    restStone(c, const Offset(300, 280), 0);
  })));
  for (final n in const String.fromEnvironment('LEVELS', defaultValue: '1,7,13,19').split(',').map(int.parse)) {
    testWidgets('level $n', (t) async => t.runAsync(() async {
      final w = openLevel(n - 1), s = Scene(w, (n - 1) ~/ perRealm);
      if (const bool.fromEnvironment('END')) {
        w
          ..x = w.endX - 300
          ..y = (w.rows.indexWhere((r) => r.contains('E')) + 1) * tile;
        s.camX = w.x - 120;
        s.camY = w.y;
      }
      for (var i = 0; i < const int.fromEnvironment('STEPS', defaultValue: 330); i++) {
        if (i % 50 == 30) w.press();
        if (i % 50 == 12) w.release();
        w.step();
        s.tick();
      }
      await save('build/shots/l$n.png', const Size(585, 1266), (c) => s.paint(c, const Size(585, 1266)));
    }));
  }
}
