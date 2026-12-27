import 'package:flutter_test/flutter_test.dart';
import 'package:tufftail/sim/levels.dart';
import 'bot.dart';

void proveRealm(int realm) {
  for (var i = realm * perRealm; i < (realm + 1) * perRealm; i++) {
    test('level ${i + 1} gives all three petals and a clean run', () {
      final w = openLevel(i);
      expect(w.petals.length, 3);
      expect(prove(w), null);
    });
  }
}
