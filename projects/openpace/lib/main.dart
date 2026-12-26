import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tvc_core/tvc_core.dart';

import 'ui/activity_screen.dart';
import 'ui/data_screen.dart';
import 'ui/first_run.dart';
import 'ui/home_shell.dart';
import 'ui/palette.dart';
import 'ui/record_screen.dart';
import 'ui/routes_screen.dart';
import 'ui/shoes_screen.dart';

void main() {
  runApp(const ProviderScope(child: OpenPaceApp()));
}

class OpenPaceApp extends StatelessWidget {
  const OpenPaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OpenPace',
      theme: tvcTheme(openPaceLight),
      darkTheme: tvcTheme(openPaceDark),
      themeMode: ThemeMode.system,
      routes: {
        '/': (_) => const FirstRun(child: HomeShell()),
        '/record': (_) => const RecordScreen(),
        '/settings': (_) => const DataScreen(),
        '/shoes': (_) => const ShoesScreen(),
        '/routes': (_) => const RoutesScreen(),
      },
      onGenerateRoute: (settings) {
        final name = settings.name ?? '';
        if (name.startsWith('/activity/')) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) =>
                ActivityScreen(id: name.substring('/activity/'.length)),
          );
        }
        return null;
      },
    );
  }
}
