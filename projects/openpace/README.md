# OpenPace

Records runs, rides, walks and hikes. No account: every route stays on the phone and leaves it only as GPX files.

- `lib/domain` plain Dart: distances, splits, personal bests, GPX. No Flutter.
- `lib/data` the database on the phone (drift). After a change to the tables: `dart run build_runner build`.
- `lib/recording` GPS, permissions, the recorder and its automatic pause.
- `lib/ui` screens. `first_run.dart` is the first launch, `home_shell.dart` the bottom bar.
- `assets/lottie` our own animations, drawn by `python3 tools/lottie/make.py openpace projects/openpace/assets/lottie` (from the repository root) and coloured by the theme.

## Checks

- `flutter analyze` and `flutter test`
- `flutter test test/shots` writes phone pictures to `build/shots`
- `tool/e2e.sh` runs the whole app on an Android emulator while the phone moves

GitHub runs all of them on every pull request. A tag `openpace-v*` sends a release to Google Play (internal testing).
