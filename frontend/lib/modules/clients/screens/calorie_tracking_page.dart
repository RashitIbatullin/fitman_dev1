import 'package:flutter/material.dart';
import 'calorie_tracking_screen.dart';

class CalorieTrackingPage extends StatelessWidget {
  final String? clientId;

  const CalorieTrackingPage({super.key, this.clientId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Учет калорий'),
      ),
      body: CalorieTrackingScreen(clientId: clientId),
    );
  }
}
