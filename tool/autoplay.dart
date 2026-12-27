// The game playing itself on a real device: flutter run --release -t tool/autoplay.dart
// Each line also goes to tmp/autoplay.txt in the app's container, since release builds may not print.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:io';
import 'dart:ui';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tufftail/audio.dart';
import 'package:tufftail/main.dart';
import 'package:tufftail/sim/world.dart';
import 'package:tufftail/store.dart';
import 'package:tufftail/ui/play.dart';
import 'package:tufftail/ui/widgets.dart';
import '../test/bot.dart' show search;

final _log = File('${Directory.systemTemp.path}/autoplay.txt');
void say(String line) {
  debugPrint(line);
  _log.writeAsStringSync('${DateTime.now().toIso8601String()} $line\n', mode: FileMode.append, flush: true);
}

Element? find(bool Function(Widget) test) {
  Element? hit;
  void walk(Element e) {
    if (test(e.widget)) hit = e; // the last match is the one on top
    e.visitChildren(walk);
  }
  WidgetsBinding.instance.rootElement!.visitChildren(walk);
  return hit;
}

Rect rect(Element e) {
  final b = e.findRenderObject()! as RenderBox;
  return b.localToGlobal(Offset.zero) & b.size;
}

var _pointer = 1;
Future<void> drag(Offset a, Offset b) async {
  final g = GestureBinding.instance, p = _pointer++;
  g.handlePointerEvent(PointerDownEvent(pointer: p, position: a));
  for (var n = 1; n <= 4 && a != b; n++) {
    await wait(12);
    g.handlePointerEvent(PointerMoveEvent(pointer: p, position: Offset.lerp(a, b, n / 4)!, delta: (b - a) / 4));
  }
  await wait(30);
  g.handlePointerEvent(PointerUpEvent(pointer: p, position: b));
}

Future<void> wait(int ms) => Future.delayed(Duration(milliseconds: ms));
Future<bool> tap(Pattern label) async {
  for (var n = 0; n < 20; n++) {
    final e = find((w) => w is Press && w.onTap != null && label.allMatches(w.label).isNotEmpty);
    if (e != null) {
      final o = rect(e).center;
      await drag(o, o);
      await wait(700);
      for (var f = 0; f < 3; f++) {
        WidgetsBinding.instance.scheduleFrame(); // on a slow device the next page may still be sliding in
        await WidgetsBinding.instance.endOfFrame;
      }
      return true;
    }
    await wait(150);
  }
  say('AUTOPLAY missing: $label');
  return false;
}

final _times = <FrameTiming>[];
void report(String what) {
  if (_times.isEmpty) return;
  double at(List<int> v, double q) => (v..sort())[(q * (v.length - 1)).round()] / 1000;
  final ui = [for (final f in _times) f.buildDuration.inMicroseconds], gpu = [for (final f in _times) f.rasterDuration.inMicroseconds];
  say('AUTOPLAY $what: ${_times.length} frames, build p50 ${at(ui, .5)} p99 ${at(ui, .99)} ms, raster p50 ${at(gpu, .5)} p99 ${at(gpu, .99)} ms');
  _times.clear();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _log.writeAsStringSync('');
  SharedPreferences.setMockInitialValues({'seeds': 900}); // the player's own save is left alone
  final store = Store(await SharedPreferences.getInstance()), sound = Sound(store);
  FlutterError.onError = (d) => say('AUTOPLAY ERROR ${d.exceptionAsString()}');
  PlatformDispatcher.instance.onError = (e, s) {
    say('AUTOPLAY ERROR $e\n$s');
    return true;
  };
  sound.init().ignore();
  WidgetsBinding.instance.addTimingsCallback(_times.addAll);
  runApp(Tufftail(store: store, sound: sound));
  await wait(2500);
  await tap('Burrow');
  await tap(RegExp('^Build Door lanterns'));
  await tap('Back');
  await tap('Runners');
  await tap(RegExp('^Invite Fig'));
  await tap('Back');
  report('menus');
  await tap('Play');
  await play('level 1');
  await tap('Next level');
  await play('level 2');
  await tap('Restart'); // now against its own ghost
  await play('level 2 with ghost');
  await tap('Leave');
  // One level from each other realm.
  for (final n in const [7, 13, 19]) {
    (await SharedPreferences.getInstance()).setInt('cleared', n - 1).ignore();
    store.buzz = !store.buzz; // redraws the title page
    await wait(400);
    await tap('Play level $n');
    await play('level $n');
    await tap('Leave');
  }
  await tap('Race the Sunset');
  await play('race', enough: 25);
  say('AUTOPLAY done: cleared ${store.cleared}, petals ${store.allPetals}, seeds ${store.seeds}');
}

/// Plays with real touches, planning again from what is on screen every few steps.
Future<void> play(String what, {int? enough}) async {
  while (find((w) => w is Press && w.label == 'Go') != null) {
    await tap('Go');
  }
  final s = (find((w) => w is Play)! as StatefulElement).state as PlayState, g = GestureBinding.instance;
  final v = PlatformDispatcher.instance.views.first, at = (v.physicalSize / v.devicePixelRatio).center(Offset.zero);
  var plan = const <bool>[], from = 0, planned = 0.0, holding = false, p = 0;
  while (!s.w.over && (enough == null || s.w.metres < enough)) {
    await WidgetsBinding.instance.endOfFrame;
    final w = s.w, i = (w.clock - from) ~/ 5;
    if (i >= plan.length || i > 5 || w.x < planned - 400) {
      final end = w.x + 12 * tile;
      plan = search(w, (q) => q.won > 0 || (q.x > end && q.ground), budget: 4000)?.$2 ?? [!holding];
      from = w.clock;
      planned = w.x;
    }
    final want = plan[((w.clock - from) ~/ 5).clamp(0, plan.length - 1)];
    if (want == holding) {
      WidgetsBinding.instance.scheduleFrame();
      continue;
    }
    holding = want;
    g.handlePointerEvent(want ? PointerDownEvent(pointer: p = _pointer++, position: at) : PointerUpEvent(pointer: p, position: at));
  }
  if (holding) g.handlePointerEvent(PointerUpEvent(pointer: p, position: at));
  say('AUTOPLAY $what: ${s.w.won > 0 || enough != null && s.w.metres >= enough ? 'won' : 'not won'}, hearts ${s.w.hearts}, petals ${s.w.found.length}');
  report(what);
  await wait(2600);
}
