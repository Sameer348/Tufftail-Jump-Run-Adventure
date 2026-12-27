import 'package:flutter_test/flutter_test.dart';
import 'package:tufftail/sim/levels.dart';
import 'bot.dart';

void main() {
  for (final id in chunks.keys) {
    test('block $id can be crossed unhurt, with and without its petal', () {
      expect(prove(openPlan(id)), null);
      if (id != '!') expect(prove(openPlan(id.toUpperCase())), null);
      expect({for (final r in chunks[id]!) r.length}.length, 1);
    });
  }
}
