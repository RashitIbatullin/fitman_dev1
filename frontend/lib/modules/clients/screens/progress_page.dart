import 'package:flutter/material.dart';
import 'progress_screen.dart';

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, this.trackCalories = true});

  /// Показывать ли блоки учёта калорий (флаг клиента «Отслеживать калории»).
  final bool trackCalories;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Прогресс'),
      ),
      body: ProgressScreen(trackCalories: trackCalories),
    );
  }
}
