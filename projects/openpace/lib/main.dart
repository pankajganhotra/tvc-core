import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ui/history_screen.dart';
import 'ui/record_screen.dart';

void main() {
  runApp(const ProviderScope(child: OpenPaceApp()));
}

class OpenPaceApp extends StatelessWidget {
  const OpenPaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OpenPace',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        useMaterial3: true,
      ),
      routes: {
        '/': (_) => const HistoryScreen(),
        '/record': (_) => const RecordScreen(),
      },
    );
  }
}
