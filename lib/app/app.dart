import 'package:flutter/material.dart';

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Project Aegis',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Project Aegis'),
        ),
        body: const Center(
          child: Text('Welcome to Project Aegis'),
        ),
      ),
    );
  }
}