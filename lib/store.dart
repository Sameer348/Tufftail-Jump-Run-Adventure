import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'render/look.dart';
import 'sim/levels.dart';
import 'sim/world.dart';

/// What can be built in the burrow, with its price in seeds.
const builds = [('Door lanterns', 60), ('Flower beds', 120), ('Tea stall', 220), ('Stone well', 340), ('Kite mast', 480), ('Windmill', 650), ('Star dome', 900), ('Sunrise arch', 1300)];

/// A finished run as the moments the screen was pressed and let go.
class Replay {
  Replay(this.hero, this.steps, this.taps);
  final int hero, steps;
  final List<int> taps;

  @override
  String toString() => [hero, steps, ...taps].join(',');

  /// Null when the text is damaged.
  static Replay? parse(Object? s) {
    if (s is! String || s.length > 20000) return null;
    final n = [for (final p in s.split(',')) int.tryParse(p) ?? -1];
    return n.length < 2 || n.any((v) => v < 0) || n[0] >= heroes.length ? null : Replay(n[0], n[1], n.sublist(2));
  }
}

/// Settings and progress. Everything stays on this device.
class Store extends ChangeNotifier {
  Store(this._p);
  final SharedPreferences _p;
  static const perPetal = 15;

  bool _b(String k, bool d) {
    final v = _p.get(k);
    return v is bool ? v : d;
  }

  int _i(String k, int hi) {
    final v = _p.get(k);
    return v is int ? v.clamp(0, hi) : 0;
  }

  void _put(String k, Object v) => (switch (v) { final bool b => _p.setBool(k, b), final int i => _p.setInt(k, i), _ => _p.setString(k, '$v') }).ignore();
  void _set(String k, Object v) {
    _put(k, v);
    notifyListeners();
  }

  bool get sfx => _b('sfx', true);
  set sfx(bool v) => _set('sfx', v);
  bool get music => _b('music', true);
  set music(bool v) => _set('music', v);
  bool get buzz => _b('buzz', true);
  set buzz(bool v) => _set('buzz', v);

  /// No shaking or freezing, fewer sparks.
  bool get calm => _b('calm', false);
  set calm(bool v) => _set('calm', v);
  bool get ghost => _b('ghost', true);
  set ghost(bool v) => _set('ghost', v);

  int get cleared => _i('cleared', levels.length);
  int get next => cleared.clamp(0, levels.length - 1);
  bool isOpen(int level) => level <= cleared;
  Set<int> petals(int level) {
    final bits = _i('petals.$level', 7);
    return {for (var i = 0; i < 3; i++) if (bits & 1 << i != 0) i};
  }

  int get allPetals => [for (var i = 0; i < levels.length; i++) petals(i).length].fold(0, (a, b) => a + b);
  int get seeds => _i('seeds', 999999);

  Replay? best(int level) => Replay.parse(_p.get('run.$level'));

  int get _builtBits => _i('built', (1 << builds.length) - 1);
  bool isBuilt(int i) => _builtBits & 1 << i != 0;
  int get builtCount => [for (var i = 0; i < builds.length; i++) if (isBuilt(i)) i].length;
  bool build(int i) => !isBuilt(i) && _pay(builds[i].$2, 'built', _builtBits | 1 << i);

  int get _heroBits => _i('heroes', (1 << heroes.length) - 1) | 1;
  bool owns(int i) => _heroBits & 1 << i != 0;
  int get hero {
    final h = _i('hero', heroes.length - 1);
    return owns(h) ? h : 0;
  }

  void choose(int i) {
    if (owns(i)) _set('hero', i);
  }

  bool meet(int i) {
    if (owns(i) || !_pay(heroes[i].price, 'heroes', _heroBits | 1 << i)) return false;
    choose(i);
    return true;
  }

  bool _pay(int cost, String key, int value) {
    if (cost > seeds) return false;
    _put('seeds', seeds - cost);
    _set(key, value);
    return true;
  }

  /// Saves a finished level. Returns the seeds paid and whether the time is a new best.
  (int, bool) finish(int level, World w, List<int> taps, int steps) {
    final had = petals(level), paid = w.seeds + w.found.difference(had).length * perPetal, old = best(level), fast = old == null || steps < old.steps;
    _put('seeds', seeds + paid);
    if (level >= cleared) _put('cleared', level + 1);
    if (fast) _put('run.$level', Replay(hero, steps, taps));
    _set('petals.$level', had.union(w.found).fold<int>(0, (a, f) => a | 1 << f));
    return (paid, fast && old != null);
  }

  int get rushBest => _i('rush', 99999);
  int rushToday(int day) => _i('rushDay', 99999999) == day ? _i('rushToday', 99999) : 0;

  /// Saves a sunset race. True when it beats every earlier one.
  bool race(int day, World w) {
    final m = w.metres, record = m > rushBest;
    if (m > rushToday(day)) _put('rushToday', m);
    _put('rushDay', day);
    if (record) _put('rush', m);
    _set('seeds', seeds + w.seeds);
    return record;
  }

  Future<void> reset() async {
    const keep = {'sfx', 'music', 'buzz', 'calm', 'ghost'};
    for (final k in _p.getKeys().difference(keep)) {
      await _p.remove(k);
    }
    notifyListeners();
  }
}
