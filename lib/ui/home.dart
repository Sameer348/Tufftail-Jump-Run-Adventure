import 'package:flutter/material.dart' hide Hero;
import 'package:flutter/scheduler.dart';
import '../render/backdrop.dart';
import '../render/burrow.dart';
import '../render/figures.dart';
import '../render/look.dart';
import '../sim/levels.dart';
import '../store.dart';
import 'play.dart';
import 'settings.dart';
import 'widgets.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with SingleTickerProviderStateMixin {
  final _t = ValueNotifier(0.0);
  final _burrow = Burrow(Backdrop(0));
  late final Ticker _ticker = createTicker((d) => _t.value = d.inMicroseconds / 16667);
  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Game.of(context).sound.music('home');
    if (MediaQuery.disableAnimationsOf(context)) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _t.dispose();
    _burrow.back.dispose();
    super.dispose();
  }

  Future<void> _open(Widget page) async {
    await go(context, page);
    if (mounted) Game.of(context).sound.music('home');
  }

  @override
  Widget build(BuildContext context) {
    final s = Game.of(context).store;
    return Scaffold(body: ListenableBuilder(listenable: s, builder: (context, _) => Stack(fit: StackFit.expand, children: [
      RepaintBoundary(child: CustomPaint(painter: _HomePaint(_burrow, _t, s))),
      SafeArea(minimum: const EdgeInsets.fromLTRB(16, 10, 16, 20), child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 520), child: Column(children: [
        Row(children: [Purse(s.seeds), const Spacer(), RoundIcon(Icons.settings_rounded, 'Settings', onTap: () => _open(const Settings()))]),
        Expanded(flex: 5, child: Align(alignment: const Alignment(0, -.75), child: FittedBox(child: Semantics(header: true, label: 'Tufftail', excludeSemantics: true, child: const Logo())))),
        const Spacer(flex: 4),
        Flexible(flex: 0, child: Column(mainAxisSize: MainAxisSize.min, children: [
          Chunk(s.cleared == 0 ? 'Play' : 'Play level ${s.next + 1}', big: true, wide: true, color: coral, icon: Icons.play_arrow_rounded, onTap: () => _open(Play(s.next))),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: Chunk('Levels', icon: Icons.map_rounded, onTap: () => _open(const Levels()))),
            const SizedBox(width: 12),
            Expanded(child: Chunk('Sunset', label: 'Race the Sunset', icon: Icons.wb_twilight_rounded, color: const Color(0xFFB4511F), onTap: () => _open(const Play.rush()))),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Chunk('Burrow', icon: Icons.cottage_rounded, onTap: () => _open(const Yard()))),
            const SizedBox(width: 12),
            Expanded(child: Chunk('Runners', icon: Icons.pets_rounded, onTap: () => _open(const Runners()))),
          ]),
        ])),
      ])))),
    ])));
  }
}

class _HomePaint extends CustomPainter {
  _HomePaint(this.b, this.t, this.s) : super(repaint: t);
  final Burrow b;
  final ValueNotifier<double> t;
  final Store s;
  @override
  void paint(Canvas canvas, Size size) => b.paint(canvas, size, t.value, s.isBuilt, s.hero, ground: .63);
  @override
  bool shouldRepaint(_HomePaint o) => true;
}

/// The name, its last letters ending in the runner's tail.
class Logo extends StatelessWidget {
  const Logo({super.key, this.sub = true});
  final bool sub;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(340, sub ? 128 : 96), painter: _LogoPaint(sub));
}

class _LogoPaint extends CustomPainter {
  const _LogoPaint(this.sub);
  final bool sub;
  @override
  void paint(Canvas c, Size s) => paintLogo(c, sub: sub);
  @override
  bool shouldRepaint(_LogoPaint o) => o.sub != sub;
}

/// Draws the logo on a 340 by 128 field.
void paintLogo(Canvas c, {bool sub = true}) {
  TextPainter word(String s, double size, Paint p) => TextPainter(text: TextSpan(text: s, style: TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: size, height: 1, foreground: p)), textDirection: TextDirection.ltr)..layout();
  const text = 'Tufftail', size = 78.0;
  final wide = word(text, size, fill(ink)).width, x = (340 - wide) / 2 - 8, r = const Rect.fromLTWH(0, 14, 340, 62);
  final tail = Path()..moveTo(x + wide - 6, 74)..cubicTo(x + wide + 24, 80, x + wide + 28, 48, x + wide + 15, 26);
  for (final (o, p, q) in [
    (const Offset(0, 6), line(dark(coral, .55), 13), line(dark(coral, .55), 17)),
    (Offset.zero, line(ink, 12), line(ink, 16)),
    (Offset.zero, fill(cream)..shader = down(r, const [Color(0xFFFFF8E2), Color(0xFFFFD36B), Color(0xFFF79A3A)]).shader, line(const Color(0xFFF79A3A), 6)),
  ]) {
    c.drawPath(tail.shift(o), q);
    word(text, size, p).paint(c, Offset(x, 8) + o);
  }
  c.save();
  c.translate(x + wide + 14, 26);
  c.rotate(-.25);
  final tuft = Path()..moveTo(0, 6)..cubicTo(-13, 0, -9, -15, 0, -24)..cubicTo(10, -14, 12, 0, 0, 6);
  c.drawPath(tuft, line(ink, 7));
  c.drawPath(tuft, fill(const Color(0xFF6A3A55)));
  c.drawPath(Path()..moveTo(-6, -12)..quadraticBezierTo(0, -7, 6.5, -12)..quadraticBezierTo(5, -19, 0, -24)..quadraticBezierTo(-5, -19, -6, -12), fill(cream));
  c.restore();
  if (!sub) return;
  final under = word('Jump Run Adventure', 23, line(ink, 7)), over = word('Jump Run Adventure', 23, fill(Colors.white));
  under.paint(c, Offset((340 - under.width) / 2, 99));
  over.paint(c, Offset((340 - over.width) / 2, 99));
}

class Levels extends StatelessWidget {
  const Levels({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Game.of(context).store;
    return ListenableBuilder(listenable: s, builder: (context, _) => Sheet(title: 'Levels', trailing: Semantics(label: '${s.allPetals} of 72 petals', excludeSemantics: true, child: Row(children: [const Petals({0, 1, 2}, size: 20), const SizedBox(width: 6), Text('${s.allPetals}/72', style: head(18))])),
      child: ListView.builder(padding: EdgeInsets.fromLTRB(2, 4, 2, 24 + MediaQuery.paddingOf(context).bottom), itemCount: realms.length, itemBuilder: (context, r) {
        final l = looks[r];
        return Container(margin: const EdgeInsets.only(bottom: 16), padding: const EdgeInsets.all(14), decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [dark(l.sky[0], .25), dark(l.near, .2)])),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(realms[r], style: head(22, Colors.white)),
            const SizedBox(height: 10),
            for (var i = r * perRealm; i < (r + 1) * perRealm; i++) Padding(padding: const EdgeInsets.only(bottom: 8), child: _tile(context, s, i)),
          ]));
      })));
  }

  Widget _tile(BuildContext context, Store s, int i) {
    final open = s.isOpen(i), best = s.best(i), name = levels[i].$1;
    return Press(label: open ? 'Level ${i + 1}, $name, ${s.petals(i).length} of 3 petals' : 'Level ${i + 1}, $name, locked', onTap: open ? () => go(context, Play(i)) : null, child: Container(
      constraints: const BoxConstraints(minHeight: 56), padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: paper.withValues(alpha: open ? 1 : .3), borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        SizedBox(width: 32, child: open ? Text('${i + 1}', style: head(23, i == s.cleared ? const Color(0xFFC8371F) : ink)) : const Icon(Icons.lock_rounded, color: Colors.white, size: 22)),
        const SizedBox(width: 6),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: head(17, open ? ink : Colors.white)),
          if (best != null) Text('Best ${clock(best.steps)}', style: body(13)),
        ])),
        if (open) Petals(s.petals(i), size: 23),
      ])));
  }
}

String clock(int steps) => '${steps ~/ 3600}:${(steps / 60 % 60).toStringAsFixed(1).padLeft(4, '0')}';

/// The burrow, where seeds become buildings.
class Yard extends StatefulWidget {
  const Yard({super.key});
  @override
  State<Yard> createState() => _YardState();
}

class _YardState extends State<Yard> {
  final _burrow = Burrow(Backdrop(0));
  final _t = ValueNotifier(120.0);
  @override
  void dispose() {
    _burrow.back.dispose();
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = Game.of(context), s = g.store;
    return ListenableBuilder(listenable: s, builder: (context, _) => Sheet(title: 'Burrow', trailing: Purse(s.seeds), child: Column(children: [
      Expanded(flex: 4, child: ClipRRect(borderRadius: BorderRadius.circular(24), child: CustomPaint(size: Size.infinite, painter: _BurrowPaint(_burrow, s)))),
      const SizedBox(height: 10),
      Expanded(flex: 5, child: ListView(padding: EdgeInsets.fromLTRB(2, 4, 2, 20 + MediaQuery.paddingOf(context).bottom), children: [
        for (final (i, (name, price)) in builds.indexed) Padding(padding: const EdgeInsets.only(bottom: 10), child: Panel(padding: const EdgeInsets.fromLTRB(16, 9, 10, 12), child: Row(children: [
          Expanded(child: Text(name, style: head(18))),
          if (s.isBuilt(i)) const Padding(padding: EdgeInsets.all(11), child: Icon(Icons.check_circle_rounded, color: teal, size: 28, semanticLabel: 'Built'))
          else Chunk('$price', icon: Icons.construction_rounded, label: price <= s.seeds ? 'Build $name for $price seeds' : '$name costs $price seeds', color: const Color(0xFFB4511F), onTap: price > s.seeds ? null : () {
            if (s.build(i)) g.sound.sfx('build');
          }),
        ]))),
      ])),
    ])));
  }
}

class _BurrowPaint extends CustomPainter {
  _BurrowPaint(this.b, this.s);
  final Burrow b;
  final Store s;
  @override
  void paint(Canvas canvas, Size size) {
    // The same scene as the title page, cropped to the buildings.
    final k = size.height / 420, w = size.width / k;
    canvas.scale(k);
    canvas.clipRect(Rect.fromLTWH(0, 0, w, 420));
    canvas.translate(0, -300);
    b.paint(canvas, Size(w, 1000), 120, s.isBuilt, s.hero);
  }

  @override
  bool shouldRepaint(_BurrowPaint o) => true;
}

class Runners extends StatelessWidget {
  const Runners({super.key});
  @override
  Widget build(BuildContext context) {
    final g = Game.of(context), s = g.store;
    return ListenableBuilder(listenable: s, builder: (context, _) => Sheet(title: 'Runners', trailing: Purse(s.seeds), child: ListView(padding: EdgeInsets.fromLTRB(2, 6, 2, 24 + MediaQuery.paddingOf(context).bottom), children: [
      for (final (i, h) in heroes.indexed) Padding(padding: const EdgeInsets.only(bottom: 14), child: Panel(child: Row(children: [
        Container(width: 104, height: 112, decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [lit(h.scarf, .55), lit(h.scarf, .25)])),
          child: Mark((c) {
            c.translate(4, 25);
            c.drawOval(const Rect.fromLTWH(-15, -2, 30, 5), fill(ink.withValues(alpha: .22)));
            runner(c, h, const Pose(t: 40, speed: 0));
          }, size: 104, field: 72)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(h.name, style: head(22)),
          Text(h.talent, style: body(15)),
          const SizedBox(height: 9),
          if (s.hero == i) Text('Running now', style: head(17, teal))
          else if (s.owns(i)) Chunk('Choose', label: 'Choose ${h.name}', onTap: () => s.choose(i))
          else Chunk('${h.price} seeds', label: h.price <= s.seeds ? 'Invite ${h.name} for ${h.price} seeds' : '${h.name} costs ${h.price} seeds', color: const Color(0xFFB4511F), onTap: h.price > s.seeds ? null : () {
            if (s.meet(i)) g.sound.sfx('petal');
          }),
        ])),
      ]))),
    ])));
  }
}
