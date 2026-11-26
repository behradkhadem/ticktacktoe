import 'package:flutter/material.dart';

import 'features/tic_tac_toe/view/home_page.dart';

class TickTackToeApp extends StatelessWidget {
  const TickTackToeApp({super.key});

  static const _title = 'Tick Tack Toe';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: _title,
      locale: const Locale('en'),
      theme: ThemeData.dark(useMaterial3: true),
      home: const HomePage(title: _title),
    );
  }
}
