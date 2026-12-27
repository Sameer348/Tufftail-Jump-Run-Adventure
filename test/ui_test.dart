import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tufftail/audio.dart';
import 'package:tufftail/main.dart';
import 'package:tufftail/sim/levels.dart';
import 'package:tufftail/sim/world.dart';
import 'package:tufftail/store.dart';
import 'package:tufftail/ui/home.dart';
import 'package:tufftail/ui/play.dart';
import 'package:tufftail/ui/settings.dart';
import 'bot.dart';

Future<Store> open(WidgetTester t, {Widget home = const Home(), Size size = const Size(390, 844), Map<String, Object> saved = const {}, double text = 1}) async {
  SharedPreferences.setMockInitialValues(saved);
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  final store = Store(await SharedPreferences.getInstance());
  await t.pumpWidget(Tufftail(store: store, sound: Sound(store), home: home));
  await t.pump(const Duration(milliseconds: 300));
  return store;
}

Future<void> frames(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(microseconds: 16667));
  }
}

void main() {
  setUpAll(() async {
    for (final (f, a) in const [('Fredoka', 'Fredoka-SemiBold'), ('Nunito', 'Nunito-ExtraBold')]) {
      await (FontLoader(f)..addFont(rootBundle.load('assets/fonts/$a.ttf'))).load();
    }
  });

  for (final size in const [Size(320, 568), Size(390, 844), Size(1024, 1366)]) {
    testWidgets('every screen fits $size with large text', (t) async {
      for (final page in const [Home(), Levels(), Yard(), Runners(), Settings(), Play(0), Play(1), Play(15), Play.rush()]) {
        await open(t, home: page, size: size, text: 1.3, saved: {'cleared': 24, 'seeds': 99999, 'hero': 3, 'heroes': 15, 'built': 170});
        expect(t.takeException(), null, reason: '$page');
        await t.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('start, read the story, jump and pause', (t) async {
    await open(t);
    await t.tap(find.text('Play'));
    await frames(t, 30);
    await t.tap(find.text('Go'));
    await frames(t, 40);
    final s = t.state<PlayState>(find.byType(Play));
    expect(s.w.x, greaterThan(120));
    final g = await t.startGesture(const Offset(200, 600));
    await frames(t, 4);
    expect(s.w.ground, false);
    await g.up();
    await t.tap(find.bySemanticsLabel('Pause'));
    await frames(t, 20);
    final clock = s.w.clock;
    await frames(t, 20);
    expect(s.w.clock, clock);
    await t.tap(find.text('Leave'));
    await frames(t, 30);
    expect(find.text('Play'), findsOneWidget);
  });

  testWidgets('winning saves the run, and its ghost replays it to the same finish', (t) async {
    final (_, choices) = search(openLevel(1), (w) => w.won > 0)!;
    final store = await open(t, home: const Play(1));
    final s = t.state<PlayState>(find.byType(Play));
    TestGesture? g;
    // The bot plays through real touches.
    while (s.w.won == 0) {
      final hold = choices[(s.w.clock ~/ 5).clamp(0, choices.length - 1)];
      if (hold && g == null) g = await t.startGesture(const Offset(200, 600));
      if (!hold && g != null) {
        await g.up();
        g = null;
      }
      await t.pump(const Duration(microseconds: 16667));
      expect(s.w.lost, 0);
    }
    await g?.up();
    final steps = s.w.clock - s.w.won;
    await frames(t, 130);
    expect(find.text('Lantern lit!'), findsOneWidget);
    expect(store.cleared, 2);
    expect(store.petals(1), s.w.found);
    final best = store.best(1)!;
    expect((best.steps - steps).abs(), lessThan(2));

    await t.pumpWidget(Tufftail(key: UniqueKey(), store: store, sound: Sound(store), home: const Play(1)));
    final again = t.state<PlayState>(find.byType(Play));
    while (again.scene.ghost!.won == 0 && again.scene.ghost!.clock < best.steps + 60) {
      again.advance();
    }
    expect(again.scene.ghost!.clock, closeTo(best.steps, 1));
  });

  testWidgets('very quick taps replay exactly', (t) async {
    await open(t, home: const Play(1));
    final s = t.state<PlayState>(find.byType(Play));
    for (var i = 0; i < 12; i++) {
      final g = await t.startGesture(const Offset(200, 600));
      await g.up();
      if (i.isOdd) {
        final h = await t.startGesture(const Offset(200, 600));
        await frames(t, 9);
        await h.up();
      }
      await frames(t, 37);
    }
    final copy = openLevel(1);
    var k = 0;
    while (copy.clock < s.w.clock) {
      while (k < s.taps.length && s.taps[k] <= copy.clock) {
        (k++).isEven ? copy.press() : copy.release();
      }
      copy.step();
    }
    expect((copy.x, copy.y, copy.hearts), (s.w.x, s.w.y, s.w.hearts));
  });

  testWidgets('locked levels stay shut', (t) async {
    await open(t, home: const Levels());
    await t.tap(find.text('Beetle Road'));
    await frames(t, 30);
    expect(find.byType(Play), findsNothing);
  });

  testWidgets('privacy and terms open; damaged saves do no harm', (t) async {
    final s = await open(t, home: const Settings(), saved: {'cleared': 'x', 'petals.0': 99, 'seeds': -4, 'hero': 3, 'music': 3, 'run.0': '1,2,zebra', 'run.1': '9,1', 'run.2': 7});
    expect((s.best(0), s.best(1), s.best(2), s.hero, s.seeds), (null, null, null, 0, 0));
    for (final p in ['Privacy policy', 'Terms of service']) {
      await t.scrollUntilVisible(find.text(p), 80);
      await t.pump();
      await t.tap(find.text(p));
      await frames(t, 30);
      expect(find.textContaining('Last updated'), findsOneWidget);
      await t.tap(find.bySemanticsLabel('Back'));
      await frames(t, 30);
    }
  });

  testWidgets('buildings and runners cost seeds once', (t) async {
    final s = await open(t, home: const Yard(), saved: {'seeds': 320});
    await t.tap(find.bySemanticsLabel('Build Door lanterns for 60 seeds'));
    await t.pump(const Duration(milliseconds: 300));
    expect((s.seeds, s.isBuilt(0), s.build(0)), (260, true, false));
    expect((s.meet(1), s.seeds, s.hero), (true, 10, 1));
    expect((s.meet(1), s.meet(3), s.seeds), (false, false, 10));
  });

  test('a petal pays only once; a slower run keeps the old best; reset keeps settings', () async {
    SharedPreferences.setMockInitialValues({'music': false});
    final s = Store(await SharedPreferences.getInstance()), w = openLevel(0);
    w
      ..seeds = 30
      ..taken.addAll(w.petals.take(2));
    expect(s.finish(0, w, const [1, 2], 900), (60, false));
    expect(s.finish(0, w, const [3, 4], 950), (30, false));
    expect(s.best(0)!.taps, [1, 2]);
    expect(s.finish(0, w, const [5, 6], 800), (30, true));
    expect((s.cleared, s.allPetals, s.seeds), (1, 2, 120));
    await s.reset();
    expect((s.cleared, s.allPetals, s.seeds, s.music, s.best(0)), (0, 0, 0, false, null));
  });

  test('a sunset race keeps the longest distance', () async {
    SharedPreferences.setMockInitialValues({});
    final s = Store(await SharedPreferences.getInstance()), w = openRush(1)..safeX = 103 * tile;
    expect((s.race(20261227, w), s.rushBest, s.rushToday(20261227), s.rushToday(20261228)), (true, 100, 100, 0));
    w.safeX = 53 * tile;
    expect((s.race(20261228, w), s.rushBest, s.rushToday(20261228)), (false, 100, 50));
  });
}
