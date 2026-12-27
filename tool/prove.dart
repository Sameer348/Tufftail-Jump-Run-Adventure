// ignore_for_file: avoid_print
// Quick check of blocks or levels: dart run tool/prove.dart a B 12 ...
import 'package:tufftail/sim/levels.dart';
import '../test/bot.dart';

void main(List<String> a) {
  for (final id in a) {
    final n = int.tryParse(id), t = Stopwatch()..start();
    print('$id ${prove(n == null ? openPlan(id) : openLevel(n - 1)) ?? 'ok'} ${t.elapsedMilliseconds}ms');
  }
}
