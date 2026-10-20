import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
      routes: {'/record': (_) => const RecordScreen()},
      home: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('OpenPace')),
          body: const Center(child: Text('Every Strava feature, free')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => Navigator.pushNamed(context, '/record'),
            icon: const Icon(Icons.fiber_manual_record),
            label: const Text('Record'),
          ),
        ),
      ),
    );
  }
}
