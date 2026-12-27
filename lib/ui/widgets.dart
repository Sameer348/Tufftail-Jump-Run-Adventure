import 'package:flutter/material.dart';
import '../audio.dart';
import '../render/figures.dart';
import '../render/look.dart';
import '../store.dart';

const easeOut = Cubic(.23, 1, .32, 1), paper = Color(0xFFFFF6E6);

TextStyle head(double s, [Color c = ink]) => TextStyle(fontFamily: 'Fredoka', fontWeight: FontWeight.w600, fontSize: s, color: c, height: 1.12);
TextStyle body([double s = 16, Color c = const Color(0xFF6A5164)]) => TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: s, color: c, height: 1.35);

/// Shared by every screen.
class Game extends InheritedWidget {
  const Game({super.key, required this.store, required this.sound, required super.child});
  final Store store;
  final Sound sound;
  static Game of(BuildContext c) => c.getInheritedWidgetOfExactType<Game>()!;
  @override
  bool updateShouldNotify(Game oldWidget) => false;
}

Future<T?> go<T>(BuildContext c, Widget page, {bool replace = false}) {
  final r = PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 260), reverseTransitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (_, _, _) => page,
    transitionsBuilder: (c, a, _, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: easeOut), child: child));
  return replace ? Navigator.of(c).pushReplacement(r) : Navigator.of(c).push(r);
}

/// Anything pressable: sinks at once under the finger.
class Press extends StatefulWidget {
  const Press({super.key, required this.onTap, required this.child, required this.label});
  final VoidCallback? onTap;
  final Widget child;
  final String label;
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  void _set(bool v) => setState(() => _down = v);
  void _tap() {
    Game.of(context).sound.tap();
    widget.onTap!();
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    return Semantics(
      container: true, button: true, enabled: on, label: widget.label, excludeSemantics: true, onTap: on ? _tap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: on ? (_) => _set(true) : null, onTapCancel: () => _set(false), onTapUp: (_) => _set(false), onTap: on ? _tap : null,
        child: AnimatedScale(scale: _down ? .96 : 1, duration: Duration(milliseconds: _down ? 70 : 180), curve: easeOut, child: widget.child)));
  }
}

/// A chunky button with a lit top and a solid base.
class Chunk extends StatelessWidget {
  const Chunk(this.text, {super.key, required this.onTap, this.color = teal, this.icon, this.big = false, this.label, this.wide = false});
  final String text;
  final String? label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color color;
  final bool big, wide;
  @override
  Widget build(BuildContext context) {
    final col = onTap == null ? const Color(0xFF9C8C98) : color, size = big ? 25.0 : 17.5;
    return Press(onTap: onTap, label: label ?? text, child: Container(
      constraints: BoxConstraints(minHeight: big ? 66 : 50), padding: EdgeInsets.symmetric(horizontal: big ? 30 : 18, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(big ? 24 : 18),
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [lit(col, .1), dark(col, .1)]),
        boxShadow: [BoxShadow(color: dark(col, .48), offset: Offset(0, big ? 6 : 4)), BoxShadow(color: ink.withValues(alpha: .18), offset: const Offset(0, 9), blurRadius: 12)]),
      child: Row(mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
        if (icon != null) ...[Icon(icon, color: Colors.white, size: size * 1.25), const SizedBox(width: 8)],
        Flexible(child: Text(text, textAlign: TextAlign.center, style: head(size, Colors.white))),
      ])));
  }
}

class RoundIcon extends StatelessWidget {
  const RoundIcon(this.icon, this.label, {super.key, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Press(label: label, onTap: onTap, child: SizedBox.square(dimension: 50, child: Center(child: Container(
    width: 44, height: 44, decoration: BoxDecoration(shape: BoxShape.circle, color: paper, boxShadow: [BoxShadow(color: ink.withValues(alpha: .28), offset: const Offset(0, 3))]),
    child: Icon(icon, color: ink, size: 24)))));
}

/// A page with a back button and a title.
class Sheet extends StatelessWidget {
  const Sheet({super.key, required this.title, required this.child, this.trailing});
  final String title;
  final Widget child;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(bottom: false, minimum: const EdgeInsets.symmetric(horizontal: 14), child: Column(children: [
    Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Row(children: [
      RoundIcon(Icons.arrow_back_rounded, 'Back', onTap: () => Navigator.of(context).maybePop()),
      const SizedBox(width: 10),
      Expanded(child: Semantics(header: true, child: Text(title, style: head(25), maxLines: 1, overflow: TextOverflow.ellipsis))),
      ?trailing,
    ])),
    Expanded(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 620), child: child))),
  ])));
}

/// A small picture from the game, drawn around the middle of a [field]-sized square.
class Mark extends StatelessWidget {
  const Mark(this.draw, {super.key, this.size = 22, this.field = 36});
  final void Function(Canvas) draw;
  final double size, field;
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _MarkPaint(draw, field));
}

class _MarkPaint extends CustomPainter {
  const _MarkPaint(this.draw, this.field);
  final void Function(Canvas) draw;
  final double field;
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / field);
    c.translate(field / 2, field / 2);
    draw(c);
  }

  @override
  bool shouldRepaint(_MarkPaint o) => o.draw != draw;
}

void seedMark(Canvas c) {
  c.scale(1.5);
  seed(c, Offset.zero, 0);
}

void _have(Canvas c) => petal(c, Offset.zero, 0, size: 1.1);
void _miss(Canvas c) => petal(c, Offset.zero, 0, size: 1.1, ghost: true);

class Petals extends StatelessWidget {
  const Petals(this.found, {super.key, this.size = 24});
  final Set<int> found;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(label: '${found.length} of 3 petals', child: Row(mainAxisSize: MainAxisSize.min, children: [
    for (var i = 0; i < 3; i++) Mark(found.contains(i) ? _have : _miss, size: size),
  ]));
}

class Purse extends StatelessWidget {
  const Purse(this.seeds, {super.key, this.size = 18, this.prefix = ''});
  final int seeds;
  final double size;
  final String prefix;
  @override
  Widget build(BuildContext context) => Semantics(label: '$seeds seeds', excludeSemantics: true, child: Container(
    padding: EdgeInsets.fromLTRB(size * .4, size * .25, size * .7, size * .25),
    decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(99), boxShadow: [BoxShadow(color: ink.withValues(alpha: .28), offset: const Offset(0, 3))]),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Mark(seedMark, size: size * 1.4), SizedBox(width: size * .2),
      Text('$prefix$seeds', style: head(size).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
    ])));
}

class Panel extends StatelessWidget {
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.color = Colors.white});
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(padding: padding, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: const Color(0xFF7A4B2A).withValues(alpha: .16), offset: const Offset(0, 4), blurRadius: 10)]), child: child);
}
