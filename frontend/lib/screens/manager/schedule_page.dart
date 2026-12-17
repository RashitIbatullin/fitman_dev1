import 'package:flutter/material.dart';
import 'schedule_view.dart';

class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key, this.userId, this.managerId, this.title});

  final String? userId;
  final String? managerId;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title ?? (managerId == null ? 'Занятия' : 'Мои занятия')),
      ),
      body: ScheduleView(userId: userId, managerId: managerId),
    );
  }
}
