// Random taps on many roads: dart run tool/fuzz.dart <part> <of>. Looks for hangs, bad positions and dead ends.
// ignore_for_file: avoid_print
import 'dart:math';
import 'package:tufftail/sim/levels.dart';

void main(List<String> a) {
  final part = int.parse(a[0]), of = int.parse(a[1]), r = Random(part);
  var runs = 0, won = 0, stuck = 0;
  for (var i = part; i < 400; i += of) {
    final w = i % 40 < 24 ? openLevel(i % 40) : openRush(20261200 + i);
    var x = w.x, since = 0;
    for (var s = 0; s < 9000 && !w.over; s++) {
      if (r.nextInt(14) == 0) w.press();
      if (r.nextInt(18) == 0) w.release();
      w.step();
      if (!w.x.isFinite || !w.y.isFinite || w.x < 0) throw StateError('run $i at ${w.x}, ${w.y}');
      if ((w.x - x).abs() > 40) (x, since) = (w.x, s);
      if (s - since > 1500) {
        stuck++;
        print('stuck: run $i, tile ${w.x ~/ 32}, ${w.y ~/ 32}');
        break;
      }
    }
    runs++;
    if (w.won > 0) won++;
  }
  print('part $part: $runs runs, $won won, $stuck stuck');
}
