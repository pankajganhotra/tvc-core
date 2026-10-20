import 'package:flutter/material.dart';

void main() {
  runApp(const OpenPaceApp());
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
      home: Scaffold(
        appBar: AppBar(title: const Text('OpenPace')),
        body: const Center(child: Text('Every Strava feature, free')),
      ),
    );
  }
}
