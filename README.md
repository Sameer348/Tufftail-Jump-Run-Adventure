# Tufftail: Jump Run Adventure

An original one-thumb platformer for Android and iOS, written in Flutter. Pim the jerboa runs by himself; you jump, glide and kick off walls. Offline, no ads, no purchases, no data collected.

![Tufftail](store/feature_graphic_1024x500.png)

- `lib/sim` the rules and levels, pure Dart, 60 steps a second, fully repeatable
- `lib/render` all art, drawn in code
- `lib/ui` screens
- `test` a bot proves that every level and petal can be reached unhurt

```
flutter test                      # rules, levels, screens
dart run tool/fuzz.dart 0 4       # random play, looks for hangs
flutter test tool/art.dart        # icons and store pictures
dart run tool/audio.dart <out>    # sounds and music
dart run tool/site.dart           # docs/ and policy text from lib/legal.dart
```

Release signing reads `android/key.properties`, which is not in the repository.

Fonts: Fredoka and Nunito, SIL Open Font License (`assets/fonts/OFL.txt`). Everything else is original. All rights reserved.
