import 'package:flutter/material.dart';
import '../widgets/competency_tab.dart';
import '../widgets/competency_view.dart';

class CompetencyScreen extends StatelessWidget {
  final String employeeId;
  final String employeeName;
  /// Показывать ли карандаш для перехода к редактированию (только админ).
  final bool canEdit;

  const CompetencyScreen({
    super.key,
    required this.employeeId,
    required this.employeeName,
    this.canEdit = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Компетенции: $employeeName'),
        actions: [
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Редактировать компетенции',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (context) => CompetencyEditScreen(
                      employeeId: employeeId,
                      employeeName: employeeName,
                    ),
                  ),
                );
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: CompetencyView(employeeId: employeeId),
      ),
    );
  }
}

/// Карточка редактирования компетенций ТО сотрудника.
class CompetencyEditScreen extends StatefulWidget {
  const CompetencyEditScreen({
    super.key,
    required this.employeeId,
    required this.employeeName,
  });

  final String employeeId;
  final String employeeName;

  @override
  State<CompetencyEditScreen> createState() => _CompetencyEditScreenState();
}

class _CompetencyEditScreenState extends State<CompetencyEditScreen> {
  final GlobalKey<CompetencyTabState> _tabKey =
      GlobalKey<CompetencyTabState>();
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await _tabKey.currentState?.saveChanges();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Редактирование компетенций: ${widget.employeeName}'),
        actions: [
          IconButton(
            icon: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
            tooltip: 'Сохранить',
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
      body: CompetencyTab(
        key: _tabKey,
        employeeId: widget.employeeId,
      ),
    );
  }
}
