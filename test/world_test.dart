import 'package:flutter_test/flutter_test.dart';
import 'package:tufftail/sim/levels.dart';
import 'package:tufftail/sim/world.dart';

void run(World w, int n) {
  for (var i = 0; i < n; i++) {
    w.step();
  }
}

void main() {
  test('a held jump goes higher than a tap, and gliding goes further', () {
    double peak(int held) {
      final w = openPlan('a')..press();
      final y = w.y;
      var top = y;
      for (var i = 0; i < 60; i++) {
        if (i == held) w.release();
        w.step();
        if (w.y < top) top = w.y;
      }
      return y - top;
    }
    expect(peak(2), lessThan(70));
    expect(peak(60), greaterThan(96));
    int air(bool glide) {
      final w = World(['.' * 60, '.' * 60, '.' * 60, '.' * 60, '.' * 60, '#' * 60])..press();
      var n = 0;
      do {
        if (!glide && w.vy > 0) w.release();
        w.step();
        n++;
      } while (!w.ground);
      return n;
    }
    expect(air(true), greaterThan(air(false) + 15));
  });

  test('one step up is hopped, a tall wall stops, then a kick turns around', () {
    final w = World(['.' * 40, '............##${'.' * 26}', '............##${'.' * 26}', '............##${'.' * 26}', '............##${'.' * 26}', '............##${'.' * 26}', '............##${'.' * 26}', '........######${'.' * 26}', '#' * 40]);
    run(w, 140);
    expect(w.y, w.rows.indexWhere((r) => r[8] == '#') * tile);
    expect(w.x, closeTo(12 * tile - World.halfW, 1));
    w.press();
    run(w, 14);
    expect((w.ground, w.wall), (false, 1), reason: 'y ${w.y} x ${w.x} vy ${w.vy}');
    w.release();
    w.press();
    run(w, 3);
    expect(w.dir, -1);
    expect(w.vx, lessThan(0));
  });

  test('a stomp clears a beetle; running into one costs a heart once', () {
    final w = openPlan('c');
    run(w, 170);
    expect(w.hearts, 2);
    expect(w.over, false);
    final s = openPlan('c');
    final (fx, fy) = s.foes.first.at(1);
    s
      ..x = fx
      ..y = fy - 30
      ..ground = false
      ..vy = 4;
    run(s, 3);
    expect((s.stomps, s.hearts, s.down.length), (1, 3, 1));
    expect(s.vy, lessThan(0));
  });

  test('a fall costs a heart, a kite returns the runner and waits; the third fall ends the run', () {
    final w = openPlan('b');
    for (var hearts = 2; hearts > 0; hearts--) {
      while (w.kite == 0) {
        w.step();
      }
      expect(w.hearts, hearts);
      run(w, 120);
      expect((w.waiting, w.x, w.y), (true, w.safeX, w.safeY));
      w.press();
    }
    run(w, 400);
    expect(w.lost, greaterThan(0));
  });

  test('the same taps always replay the same run', () {
    World play() {
      final w = openLevel(9);
      for (var i = 0; i < 1500; i++) {
        if (i % 47 == 0) w.press();
        if (i % 47 == 30) w.release();
        w.step();
      }
      return w;
    }
    final a = play(), b = play();
    expect((a.x, a.y, a.seeds, a.hearts), (b.x, b.y, b.seeds, b.hearts));
  });

  test('the sunset race runs out of daylight, and its road is long and repeatable', () {
    final w = openRush(20261227);
    expect(w.rows, openRush(20261227).rows);
    expect(w.cols, greaterThan(1000));
    w.time = 5;
    run(w, 6);
    expect(w.lost, greaterThan(0));
  });

  test('running into the left edge of the map does not hang', () {
    final w = openPlan('a')..x = 9;
    w
      ..dir = -1
      ..ground = false
      ..y -= 40
      ..vx = -3;
    run(w, 60);
    expect(w.x, greaterThan(0));
  });

  test('a winner stops by the lantern on solid ground', () {
    for (var i = 0; i < levels.length; i++) {
      final w = openLevel(i);
      w
        ..x = w.endX - 4
        ..y = (w.rows.indexWhere((r) => r.contains('E')) + 1) * tile;
      run(w, 400);
      expect((w.won > 0, w.ground, w.vx.abs() < .01), (true, true, true), reason: 'level ${i + 1}');
      expect(w.x, lessThan(w.endX + 3 * tile), reason: 'level ${i + 1}');
    }
  });
}
