import 'package:flutter/material.dart';

import '../../modules/timesheets/screens/timesheet_screen.dart';

class TimesheetPage extends StatelessWidget {
  final bool personal;
  final String? employeeId;

  const TimesheetPage({super.key, this.personal = false, this.employeeId});

  @override
  Widget build(BuildContext context) {
    return TimesheetScreen(personal: personal, employeeId: employeeId);
  }
}
