import 'package:flutter/material.dart';
import '../legal.dart';
import '../render/look.dart';
import 'widgets.dart';

class Settings extends StatelessWidget {
  const Settings({super.key});
  @override
  Widget build(BuildContext context) {
    final s = Game.of(context).store;
    return Sheet(title: 'Settings', child: ListenableBuilder(listenable: s, builder: (context, _) {
      Widget sw(String t, String note, bool v, ValueChanged<bool> set) => SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8), activeTrackColor: teal, title: Text(t, style: head(18)), subtitle: Text(note, style: body(14.5)), value: v, onChanged: set);
      Widget link(String t, VoidCallback f) => ListTile(contentPadding: const EdgeInsets.symmetric(horizontal: 8), title: Text(t, style: head(18)), trailing: const Icon(Icons.chevron_right_rounded, color: ink), onTap: f);
      return Material(type: MaterialType.transparency, child: ListView(padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom), children: [
        sw('Music', 'A tune for every land', s.music, (v) => s.music = v),
        sw('Sound effects', 'Hops, seeds and jars', s.sfx, (v) => s.sfx = v),
        sw('Vibration', 'Small taps on stomps and petals', s.buzz, (v) => s.buzz = v),
        sw('Ghost runner', 'Race your own best run', s.ghost, (v) => s.ghost = v),
        sw('Calm effects', 'No screen shake or flicker, fewer sparks', s.calm, (v) => s.calm = v),
        link('Privacy policy', () => go(context, const Legal('Privacy policy', privacyPolicy))),
        link('Terms of service', () => go(context, const Legal('Terms of service', terms))),
        link('Open source licences', () => showLicensePage(context: context, applicationName: appName, applicationVersion: '1.0.0')),
        link('Reset progress', () async {
          final yes = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
            backgroundColor: paper, title: Text('Reset progress?', style: head(23)),
            content: Text('This clears every level, petal, seed, building and runner. It cannot be undone.', style: body(16.5)),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text('Keep it', style: head(17))),
              TextButton(onPressed: () => Navigator.pop(c, true), child: Text('Reset', style: head(17, const Color(0xFFB92B17)))),
            ]));
          if (yes ?? false) await s.reset();
        }),
      ]));
    }));
  }
}

class Legal extends StatelessWidget {
  const Legal(this.title, this.parts, {super.key});
  final String title;
  final List<(String, String)> parts;
  @override
  Widget build(BuildContext context) => Sheet(title: title, child: ListView(padding: EdgeInsets.fromLTRB(8, 0, 8, 28 + MediaQuery.paddingOf(context).bottom), children: [
    Text('Last updated $legalDate', style: body(15)),
    for (final (h, t) in parts) ...[const SizedBox(height: 16), Text(h, style: head(19)), const SizedBox(height: 3), Text(t, style: body(16.5))],
  ]));
}
