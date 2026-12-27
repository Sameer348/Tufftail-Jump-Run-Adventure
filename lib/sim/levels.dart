import 'dart:math';
import 'world.dart';

/// Building blocks of every level. The last ground tile of one meets the first of the next.
/// # ground  = ledge  C crumbling ledge  M lift  ^ thorns  u updraft  S spring flower  G gust pad
/// R rest stone  J clay jar  o sunseed  P moon petal  m beetle  h burr hog  b moth  X the magpie
const chunks = {
  // Saffron Dunes
  'a': ['.........P......', '................', '.......====.....', '....oo......oo..', '...o..o.........', '################'],
  'b': ['......P......', '.....oo......', '....o..o.....', '.............', '#####...#####', '#####...#####'],
  'c': ['.........P......', '................', '......o....o....', '.......m...m....', '################'],
  'd': ['........P.......', '.......ooo......', '................', '................', '.......o........', '.....S....J.....', '################'],
  'e': ['...........P....', '................', '.........oo.####', '......oo.#######', '...oo.##########', '################'],
  'f': ['......oo........', '####....o.......', '####.....o......', '####......P.....', '####............', '################'],
  'g': ['.......P........', '....oo...oo.....', '................', '................', '#####..##..#####', '#####..##..#####'],
  'h': ['.......P.o.......', '......o....o.....', '.................', '....R............', '######.....######', '######.....######'],
  // Mosswood
  'i': ['.............P..', '................', '.....##....#####', '.....##..o.#####', '.....##....#####', '.....##.o..#####', '.....##....#####', '.........o.#####', '...........#####', '################'],
  'j': ['........P.......', '.......ooo......', '................', '........h....J..', '################'],
  'k': ['.......P.......', '...o...o..o....', '...............', '####.CC.CC.####', '####.......####'],
  'l': ['.......P..........', '..................', '....o...o..o......', '......b..b..b.....', '..................', '#####........#####', '#####........#####'],
  'm': ['....o.o.o.P.....', '................', '...=======......', '................', '......h...m.....', '################'],
  'n': ['.......o........', '......o.o.......', '.....###........', '.....###..P.....', '.....###........', '################'],
  // Glowdeep
  'o': ['...########.....', '................', '......o..o..P...', '................', '.....^...^......', '################'],
  'p': ['........P...........', '.......ooo..........', '.......uuuu.####....', '.......uuuu.####....', '.......uuuu.####....', '.......uuuu.########', '#######uuuu.########', '#######uuuu.########'],
  'q': ['.......P.........', '.................', '......o..o.......', '.................', '.....M.....M.....', '####.........####', '####.........####'],
  'r': ['...########.......', '..................', '.........o..P.....', '....R.....m.......', '##################'],
  's': ['.......P..o......', '.....o...........', '.................', '####..##...##.###', '####^^##^^^##^###', '#################'],
  't': ['....ooo.........', '####....####....', '####.o..####....', '####..o.####....', '####....####....', '####.P..####....', '####............', '####............', '################'],
  // Skyloom
  'u': ['........o........', '.......o.P.......', '.................', '...G.............', '######.......####', '######.......####'],
  'v': ['.............P....', '..........o.......', '.......o...==.....', '....o..==.....o...', '....==............', '###............###', '###............###'],
  'w': ['.........P..o.....', '..........o.......', '.......b..b.......', '..................', '....S.............', '######......######', '######......######'],
  'x': ['..........P.....', '................', '.........CC..###', '......CC.....###', '...CC........###', '###..........###'],
  'y': ['..........P.......', '..........uu......', '..........uu.o####', '......o...uu..####', '.....M....uu..####', '####......uu..####'],
  'z': ['............P.......', '.......o.o..........', '....................', '..G...h...J..b......', '##########....######', '##########....######'],
  '!': ['................', '.......ooo......', '................', '........X.......', '................', '################'],
};

const realms = ['Saffron Dunes', 'Mosswood', 'Glowdeep', 'Skyloom'];
const perRealm = 6;

/// Name and blocks. A capital letter carries one of the three petals.
const levels = [
  ('First Light', 'aBaedCfbA'),
  ('Beetle Road', 'cabCdgfAceB'),
  ('Flower Springs', 'dbDcaEfgdcG'),
  ('Glider Gap', 'habcHgedFbH'),
  ('Twin Pillars', 'gceGhfaDbcfhE'),
  ('The Thief at Noon', 'c!bHd!gFce!hC'),
  ('Under the Leaves', 'jaNcJbnfMk'),
  ('Bark and Burrs', 'mjKnbfiMftJ'),
  ('The Hollow Trunk', 'ibfNmtIkjfcK'),
  ('Moth Lane', 'lcMjLgkfhnaL'),
  ('Rotten Logs', 'kmjKiftNlhkeM'),
  ('The Thief in the Trees', 'j!lIft!mKnh!cL'),
  ('Lantern Door', 'oaROsbrftS'),
  ('Thorn Hall', 'sOjrqofSmoR'),
  ('The Lifts', 'qgoQtRbqeftP'),
  ('Warm Wind', 'pstPorhkfQtS'),
  ('Deep and Down', 'eitTpfosTlqR'),
  ('The Thief Below', 'o!qSpt!rTjs!lO'),
  ('Cloud Steps', 'vaUxfbwVfT'),
  ('Windmill Gap', 'uczXthuWfvU'),
  ('Moth Bazaar', 'wlVyfzkWtxL'),
  ('Falling Bridges', 'xtkXuyftvZqcY'),
  ('Above the Rain', 'yftiZwusVtlzX'),
  ('The Last Sunrise', 'z!uYft!wIftx!vZ'),
];

(int, int) _ends(List<String> c) {
  int top(int x) {
    var y = c.length - 1;
    while (y > 0 && c[y - 1][x] == '#') {
      y--;
    }
    return y;
  }
  return (top(0), top(c[0].length - 1));
}

/// Joins blocks into one grid, lining up the ground.
List<String> build(String plan) {
  final parts = <(List<String>, int)>[]; // block, row of its first line
  var level = 0, lo = 0, hi = 0;
  void add(List<String> c) {
    final (a, b) = _ends(c);
    final at = level - a;
    parts.add((c, at));
    lo = min(lo, at);
    hi = max(hi, at + c.length);
    level = at + b;
  }
  add(['........', '########']);
  for (final id in plan.split('')) {
    final low = id.toLowerCase(), petal = id != low;
    add([for (final r in chunks[low]!) petal ? r : r.replaceAll('P', '.')]);
  }
  add(['.....oo...E......', '#################']);
  lo -= 7;
  hi += 5;
  return [for (var y = lo; y < hi; y++) [
    for (final (c, at) in parts)
      y < at ? '.' * c[0].length : y < at + c.length ? c[y - at] : c.last.replaceAll(RegExp('[^#]'), '.'),
  ].join()];
}

World openPlan(String plan) => World(build(plan));
World openLevel(int i) => openPlan(levels[i].$2);

/// An endless run that gets harder; the same [seed] always gives the same road.
World openRush(int seed) {
  final r = Random(seed), plan = StringBuffer();
  var last = '', height = 0;
  for (var i = 0; i < 90; i++) {
    final pool = 'abcdegfhjnmkgoisqrltpuvwxyz'.substring(0, min(27, 8 + i ~/ 2)).split('')..remove(last);
    // Climbing and falling blocks take turns, so the road never leaves the map.
    if (height < -8) pool.removeWhere('eipxy'.contains);
    if (height > 8) pool.removeWhere('ft'.contains);
    last = pool[r.nextInt(pool.length)];
    final (a, b) = _ends(chunks[last]!);
    height += b - a;
    plan.write(i % 4 == 3 ? last.toUpperCase() : last);
  }
  return World(build('$plan'), rush: true);
}
