import 'package:flutter/material.dart';

import '../../modules/timesheets/screens/timesheet_screen.dart';

class TimesheetView extends StatelessWidget {
  const TimesheetView({super.key});

  @override
  Widget build(BuildContext context) {
    return const TimesheetScreen(personal: true);
  }
}
