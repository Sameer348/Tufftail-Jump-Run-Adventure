import 'package:flutter/material.dart' hide Hero;
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../render/look.dart';
import '../render/scene.dart';
import '../sim/levels.dart';
import '../sim/world.dart';
import '../store.dart';
import 'home.dart';
import 'widgets.dart';

const _tips = {
  0: 'Tap to jump. Hold to jump higher.',
  1: 'Land on a beetle to bounce off it.',
  3: 'Keep holding in the air to glide on your tail. On a stone, tap when you are ready.',
  6: 'At a tall wall, jump, then tap again to kick off.',
  7: 'Burrs have spikes. Jump over them.',
  9: 'Bounce from moth to moth.',
  15: 'Hold in the warm wind to rise.',
  18: 'A wind pad makes your next jump longer.',
};

const _story = {
  0: 'A brass-eyed magpie has stolen the light from the sun lanterns. Pim the jerboa packs a satchel and sets off to light them again.',
  6: 'The dunes are bright again. The thief flew into Mosswood, where the leaves let nothing through.',
  12: 'Under the roots lies Glowdeep. Only crystals shine here now.',
  18: 'The last lanterns hang above the clouds. So does the magpie\'s nest.',
};

class Play extends StatefulWidget {
  const Play(int this.level, {super.key});
  const Play.rush({super.key}) : level = null;

  /// Null for a sunset race.
  final int? level;
  @override
  State<Play> createState() => PlayState();
}

class PlayState extends State<Play> with SingleTickerProviderStateMixin {
  final _frame = ValueNotifier(0);
  late Scene scene;
  late final Ticker _ticker = createTicker(_tick);
  late final AppLifecycleListener _life;
  Duration _last = Duration.zero;
  bool _ready = false, paused = false, ended = false, _record = false, _quick = false;
  int _paid = 0, _day = 0, _finger = -1, _told = 0;
  late bool _intro = _story.containsKey(widget.level);

  /// Clock readings at which the screen was pressed, released, pressed...
  final taps = <int>[];
  Replay? _old;
  World get w => scene.w;
  bool get _rush => widget.level == null;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onInactive: _pause);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final g = Game.of(context), s = g.store, h = heroes[s.hero], calm = s.calm || MediaQuery.disableAnimationsOf(context);
    World gear(List<String> rows, Hero h) => World(rows, rush: _rush, maxHearts: h.hearts, maxGlide: h.glide);
    if (_rush) {
      final d = DateTime.now();
      _day = d.year * 10000 + d.month * 100 + d.day;
      scene = Scene(gear(openRush(_day).rows, h), _day % realms.length, hero: s.hero, calm: calm);
    } else {
      final rows = openLevel(widget.level!).rows;
      _old = s.best(widget.level!);
      scene = Scene(gear(rows, h), widget.level! ~/ perRealm, hero: s.hero, calm: calm, ghost: s.ghost && _old != null ? gear(rows, heroes[_old!.hero]) : null);
    }
    g.sound.music(_rush ? 'rush' : 'realm${scene.realm}');
    _ticker.start();
  }

  @override
  void dispose() {
    _life.dispose();
    _ticker.dispose();
    _frame.dispose();
    scene.dispose();
    super.dispose();
  }

  void _tick(Duration now) {
    // A long stall is dropped rather than played back in a rush.
    if (now - _last > const Duration(milliseconds: 100)) _last = now - const Duration(milliseconds: 17);
    var moved = false;
    while (now - _last >= const Duration(microseconds: 16000)) {
      _last += const Duration(microseconds: 16667);
      if (paused || _intro) continue;
      moved = true;
      if (scene.freeze > 0) {
        scene.freeze--;
        continue;
      }
      advance();
    }
    if (moved) _frame.value++;
    if ((w.won > 95 || w.lost > 45) && !ended) _finish();
  }

  void advance() {
    if (scene.ghost case final g?) {
      final old = _old!.taps;
      while (_told < old.length && old[_told] <= g.clock) {
        (_told++).isEven ? g.press() : g.release();
      }
      g.step();
    }
    if (_quick && w.clock == taps.last) {
      _quick = false;
      w.release();
    }
    w.step();
    final foot = scene.tick(), sound = Game.of(context).sound;
    sound.cues(w.cues);
    if (foot) sound.cues(const [Cue.step]);
  }

  int _steps = 0;
  void _finish() {
    final s = Game.of(context).store;
    if (_rush) {
      _record = s.race(_day, w);
      _paid = w.seeds;
    } else if (w.won > 0) {
      _steps = w.clock - w.won;
      final (paid, record) = s.finish(widget.level!, w, taps, _steps);
      _paid = paid;
      _record = record;
    }
    setState(() => ended = true);
  }

  void _press(int finger) {
    if (paused || ended || _intro || _finger >= 0) return;
    _finger = finger;
    // Lifted and pressed again within one step: the lift is already written for the next one.
    if (_quick) taps.removeLast();
    if (!_quick) taps.add(w.clock);
    _quick = false;
    w.press();
  }

  void _release(int finger) {
    if (finger != _finger) return;
    _finger = -1;
    // A tap shorter than one step is held for one, so a replay matches exactly.
    _quick = w.clock == taps.last;
    if (!_quick) w.release();
    taps.add(_quick ? w.clock + 1 : w.clock);
  }

  void _pause() {
    if (paused || ended || _intro || !mounted) return;
    if (_finger >= 0) _release(_finger);
    setState(() => paused = true);
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e.logicalKey == LogicalKeyboardKey.space) {
      if (e is KeyDownEvent) _press(1 << 20);
      if (e is KeyUpEvent) _release(1 << 20);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.escape && e is KeyDownEvent) {
      _pause();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final card = _intro || paused || ended;
    return PopScope(
      canPop: card, onPopInvokedWithResult: (did, _) => did ? null : _pause(),
      child: Scaffold(backgroundColor: ink, body: Focus(autofocus: true, onKeyEvent: _key, child: Stack(fit: StackFit.expand, children: [
        Semantics(label: 'Tap to jump, hold to go higher', button: true, child: Listener(
          behavior: HitTestBehavior.opaque, onPointerDown: (e) => _press(e.pointer), onPointerUp: (e) => _release(e.pointer), onPointerCancel: (e) => _release(e.pointer),
          child: RepaintBoundary(child: CustomPaint(painter: _View(scene, _frame))))),
        if (!card) _hud(),
        IgnorePointer(ignoring: !card, child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), switchInCurve: easeOut, child: !card ? const SizedBox.shrink() : _card())),
      ]))));
  }

  Widget _hud() => SafeArea(minimum: const EdgeInsets.fromLTRB(14, 10, 14, 0), child: Align(alignment: Alignment.topCenter, child: ListenableBuilder(listenable: _frame, builder: (_, _) {
    final tip = _tips[widget.level];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: IgnorePointer(child: Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Semantics(label: '${w.hearts} of ${w.maxHearts} hearts', child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < w.maxHearts; i++) Icon(Icons.favorite_rounded, color: i < w.hearts ? coral : ink.withValues(alpha: .4), size: 27, shadows: const [Shadow(color: cream, blurRadius: 3)]),
          ])),
          Purse(w.seeds, size: 17),
          if (_rush) Text('${w.metres} m', style: head(23, Colors.white).copyWith(shadows: const [Shadow(color: ink, blurRadius: 6)])) else Petals(w.found, size: 27),
        ]))),
        RoundIcon(Icons.pause_rounded, 'Pause', onTap: _pause),
      ]),
      if (_rush) IgnorePointer(child: Semantics(label: '${w.time ~/ 60} seconds of daylight left', child: Container(
        margin: const EdgeInsets.only(top: 8), height: 17, padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: ink.withValues(alpha: .6), borderRadius: BorderRadius.circular(9)), alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: (w.time / 2100).clamp(0, 1), child: DecoratedBox(decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), gradient: LinearGradient(colors: [w.time < 500 ? coral : const Color(0xFFF08A2C), amber])), child: const SizedBox.expand()))))),
      if (tip != null) IgnorePointer(child: AnimatedOpacity(opacity: w.clock < 400 ? 1 : 0, duration: const Duration(milliseconds: 200), child: Container(
        margin: const EdgeInsets.only(top: 14), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10), constraints: const BoxConstraints(maxWidth: 420),
        decoration: BoxDecoration(color: paper, borderRadius: BorderRadius.circular(18)), child: Text(tip, textAlign: TextAlign.center, style: head(17))))),
    ]);
  })));

  Widget _card() {
    final n = widget.level ?? 0, won = w.won > 0, last = n == levels.length - 1;
    final (title, text) = _intro ? (realms[n ~/ perRealm], _story[n]!)
      : paused ? ('Paused', _rush ? 'Race the Sunset' : 'Level ${n + 1}: ${levels[n].$1}')
      : _rush ? ('${w.metres} metres', _record ? 'Your longest race yet!' : 'Best ${Game.of(context).store.rushBest} m. The road changes every day.')
      : !won ? ('Out of hearts', 'Take a breath and try again.')
      : last ? ('Sunrise', 'The last lantern is lit. High on the windmill the magpie tucks its head under a wing, and Pim turns for home.')
      : ('Lantern lit!', levels[n].$1);
    void restart() => go(context, _rush ? const Play.rush() : Play(n), replace: true);
    return ColoredBox(key: ValueKey((_intro, paused, ended)), color: ink.withValues(alpha: .5), child: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(22), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 400), child: Panel(
      color: paper, padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Semantics(header: true, child: Text(title, textAlign: TextAlign.center, style: head(32))),
        const SizedBox(height: 8),
        Text(text, textAlign: TextAlign.center, style: body(17)),
        if (ended && won && !_rush) ...[
          const SizedBox(height: 14), Petals(w.found, size: 58), const SizedBox(height: 10),
          Text(_record ? 'New best ${clock(_steps)}' : 'Time ${clock(_steps)}', style: head(20, _record ? const Color(0xFFB92B17) : ink)),
        ],
        if (ended && _paid > 0) ...[const SizedBox(height: 14), Purse(_paid, size: 21, prefix: '+')],
        const SizedBox(height: 22),
        if (_intro) Chunk('Go', big: true, wide: true, color: coral, icon: Icons.play_arrow_rounded, onTap: () => setState(() => _intro = false)),
        if (paused) Chunk('Resume', big: true, wide: true, color: coral, icon: Icons.play_arrow_rounded, onTap: () => setState(() => paused = false)),
        if (ended && won && !_rush && !last) Chunk('Next level', big: true, wide: true, color: coral, icon: Icons.arrow_forward_rounded, onTap: () => go(context, Play(n + 1), replace: true)),
        if (ended && (!won || _rush)) Chunk('Try again', big: true, wide: true, color: coral, icon: Icons.replay_rounded, onTap: restart),
        const SizedBox(height: 14),
        Row(children: [
          if (paused || (ended && won && !_rush)) ...[Expanded(child: Chunk('Restart', icon: Icons.replay_rounded, onTap: restart)), const SizedBox(width: 12)],
          Expanded(child: Chunk('Leave', icon: Icons.cottage_rounded, onTap: () => Navigator.of(context).pop())),
        ]),
      ])))))));
  }
}

class _View extends CustomPainter {
  _View(this.scene, Listenable frame) : super(repaint: frame);
  final Scene scene;
  @override
  void paint(Canvas canvas, Size size) => scene.paint(canvas, size);
  @override
  bool shouldRepaint(_View oldDelegate) => oldDelegate.scene != scene;
}
