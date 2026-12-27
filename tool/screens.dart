// ignore_for_file: invalid_use_of_visible_for_testing_member
// Pictures of every screen without a device: flutter test tool/screens.dart
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tufftail/audio.dart';
import 'package:tufftail/main.dart';
import 'package:tufftail/store.dart';
import 'package:tufftail/ui/home.dart';
import 'package:tufftail/ui/play.dart';
import 'package:tufftail/ui/settings.dart';

void main() => testWidgets('screens', (t) async {
  final icons = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf').readAsBytesSync();
  for (final (f, data) in [('Fredoka', rootBundle.load('assets/fonts/Fredoka-SemiBold.ttf')), ('Nunito', rootBundle.load('assets/fonts/Nunito-ExtraBold.ttf')), ('MaterialIcons', Future.value(ByteData.sublistView(icons)))]) {
    await t.runAsync(() => (FontLoader(f)..addFont(data)).load());
  }
  SharedPreferences.setMockInitialValues({'cleared': 7, 'seeds': 415, 'petals.0': 7, 'petals.1': 3, 'petals.2': 5, 'built': 255, 'run.0': '0,2391,5,20'});
  t.view
    ..physicalSize = const Size(780, 1688)
    ..devicePixelRatio = 2;
  final store = Store(await SharedPreferences.getInstance());
  Directory('build/shots').createSync(recursive: true);
  for (final (name, page) in const [('home', Home()), ('levels', Levels()), ('yard', Yard()), ('runners', Runners()), ('settings', Settings()), ('intro', Play(0)), ('play', Play(1)), ('rush', Play.rush())]) {
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(key: key, child: Tufftail(key: UniqueKey(), store: store, sound: Sound(store), home: page)));
    for (var i = 0; i < 120; i++) {
      await t.pump(const Duration(microseconds: 16667));
    }
    await t.runAsync(() async {
      final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 1.5);
      File('build/shots/ui_$name.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });
    await t.pumpWidget(const SizedBox());
  }
});
