import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../modules/users/access_policy.dart';
import '../../../modules/users/providers/auth_provider.dart';
import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../../rooms/screens/room/room_detail_screen.dart';
import '../widgets/closure_restore_dialog.dart';

/// Разовые закрытия помещений: приостановка эксплуатации и техзакрытие.
///
/// Праздничных видов у помещения нет. Если в интервал попадают занятия
/// этого помещения, они отменяются вместе с закрытием.
class RoomClosuresScreen extends ConsumerStatefulWidget {
  const RoomClosuresScreen({super.key});

  @override
  ConsumerState<RoomClosuresScreen> createState() => _RoomClosuresScreenState();
}

class _RoomClosuresScreenState extends ConsumerState<RoomClosuresScreen> {
  List<Map<String, dynamic>> _closures = [];
  Map<String, String> _rooms = {};
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ApiService.getRoomClosures(),
        ApiService.getAllRooms(isArchived: false),
      ]);
      if (!mounted) return;
      setState(() {
        _closures = [
          for (final row in results[0]) (row as Map).cast<String, dynamic>(),
        ];
        _rooms = {for (final room in results[1]) room.id: room.name};
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _openCreate() async {
    if (_rooms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала добавьте помещения')),
      );
      return;
    }
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _CreateRoomClosureDialog(rooms: _rooms),
    );
    if (result == null || !mounted) return;
    await _load();
    if (!mounted) return;
    final cancelled = result['cancelled_lessons'] as int? ?? 0;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          cancelled == 0
              ? 'Закрытие помещения создано'
              : 'Закрытие создано, отменено занятий: $cancelled',
        ),
      ),
    );
  }

  Future<void> _cancelClosure(Map<String, dynamic> closure) async {
    final cancelled = closure['cancelled_lessons_count'] as int? ?? 0;
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => _CancelRoomClosureDialog(cancelledCount: cancelled),
    );
    if (reason == null || !mounted) return;
    try {
      final updated = await ApiService.cancelRoomClosure(
        closure['id'].toString(),
        reason: reason,
      );
      await _load();
      if (!mounted) return;
      final canRestore =
          (updated['cancelled_lessons_count'] as int? ?? cancelled) > 0;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Закрытие помещения отменено'),
          action: canRestore
              ? SnackBarAction(
                  label: 'Восстановить занятия',
                  onPressed: () => _restoreClosure(closure),
                )
              : null,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось отменить закрытие: $error')),
      );
    }
  }

  Future<void> _restoreClosure(Map<String, dynamic> closure) async {
    final result = await showClosureRestoreDialog(
      context,
      closureId: closure['id'].toString(),
      isRoomClosure: true,
    );
    if (result == null || !mounted) return;
    await _load();
    if (!mounted) return;
    final restored = result['restored'] as int? ?? 0;
    final skipped = result['skipped'] as int? ?? 0;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          skipped == 0
              ? 'Восстановлено занятий: $restored'
              : 'Восстановлено занятий: $restored, пропущено: $skipped',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).value?.user;
    final canEdit = AppAccess.isManagerOrAdmin(user);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Закрытия помещений',
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: _openCreate,
              icon: const Icon(Icons.event_busy),
              label: const Text('Закрыть помещение'),
              shape: const StadiumBorder(),
            )
          : null,
      body: _buildBody(canEdit: canEdit),
    );
  }

  Widget _buildBody({required bool canEdit}) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Повторить')),
            ],
          ),
        ),
      );
    }
    if (_closures.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.event_busy, size: 64, color: Colors.grey),
              SizedBox(height: 12),
              Text('Закрытий помещений нет'),
              SizedBox(height: 4),
              Text(
                'Приостановка эксплуатации или ремонт',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
        itemCount: _closures.length,
        itemBuilder: (context, index) => _RoomClosureCard(
          closure: _closures[index],
          canEdit: canEdit,
          onCancel: () => _cancelClosure(_closures[index]),
          onRestore: () => _restoreClosure(_closures[index]),
        ),
      ),
    );
  }
}

class _RoomClosureCard extends StatelessWidget {
  const _RoomClosureCard({
    required this.closure,
    required this.canEdit,
    required this.onCancel,
    required this.onRestore,
  });

  final Map<String, dynamic> closure;
  final bool canEdit;
  final VoidCallback onCancel;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final kind = closure['kind'] as int? ?? 1;
    final style = _roomKindStyle(kind);
    final active = closure['is_active'] == true;
    final startsAt = DateTime.tryParse(closure['starts_at']?.toString() ?? '');
    final endsAt = DateTime.tryParse(closure['ends_at']?.toString() ?? '');
    final cancelled = closure['cancelled_lessons_count'] as int? ?? 0;
    final restored = closure['restored_lessons_count'] as int? ?? 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: style.color.withAlpha(30),
              child: Icon(style.icon, color: style.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          closure['room_name']?.toString() ?? 'Помещение',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: (active ? style.color : Colors.grey).withAlpha(
                            30,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          active ? 'Действует' : 'Отменено',
                          style: TextStyle(
                            fontSize: 12,
                            color: active ? style.color : Colors.grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    closure['title']?.toString() ?? style.label,
                    style: TextStyle(color: Colors.grey.shade800),
                  ),
                  Text(
                    _periodText(startsAt, endsAt),
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  if (closure['reason'] != null)
                    Text(
                      closure['reason'].toString(),
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 12,
                    children: [
                      Text(
                        'Вид: ${style.label}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                      if (cancelled > 0)
                        Text(
                          'Отменено занятий: $cancelled',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      if (restored > 0)
                        Text(
                          'Восстановлено: $restored',
                          style: TextStyle(
                            color: Colors.green.shade700,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                  if (active && canEdit)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: onCancel,
                        child: const Text('Отменить закрытие'),
                      ),
                    )
                  else if (!active && canEdit && cancelled > 0)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: onRestore,
                        icon: const Icon(Icons.restore, size: 18),
                        label: const Text('Восстановить занятия'),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _periodText(DateTime? startsAt, DateTime? endsAt) {
    if (startsAt == null) return '';
    final from = CenterTime.format(startsAt, 'dd.MM.yyyy HH:mm');
    if (endsAt == null) return 'с $from — до особого распоряжения';
    return 'с $from по ${CenterTime.format(endsAt, 'dd.MM.yyyy HH:mm')}';
  }
}

class _CreateRoomClosureDialog extends StatefulWidget {
  const _CreateRoomClosureDialog({required this.rooms});

  final Map<String, String> rooms;

  @override
  State<_CreateRoomClosureDialog> createState() =>
      _CreateRoomClosureDialogState();
}

class _CreateRoomClosureDialogState extends State<_CreateRoomClosureDialog> {
  late String _roomId;
  int _kind = 1;
  late DateTime _startsAt;
  DateTime? _endsAt;
  bool _openEnded = false;
  bool _isSubmitting = false;
  bool _previewLoading = false;
  String? _error;
  List<Map<String, dynamic>> _affected = [];
  final _reasonController = TextEditingController();
  int _previewToken = 0;

  @override
  void initState() {
    super.initState();
    _roomId = widget.rooms.keys.first;
    final now = CenterTime.now();
    _startsAt = tz.TZDateTime(
      CenterTime.location,
      now.year,
      now.month,
      now.day,
      now.hour,
    ).add(const Duration(hours: 1));
    _endsAt = _endOfDay(_startsAt);
    _refreshPreview();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  DateTime _endOfDay(DateTime start) {
    return tz.TZDateTime(
      CenterTime.location,
      start.year,
      start.month,
      start.day,
    ).add(const Duration(days: 1));
  }

  DateTime? get _effectiveEnd => _openEnded ? null : _endsAt;

  String _iso(DateTime value) => value.toUtc().toIso8601String();

  Future<void> _refreshPreview() async {
    final token = ++_previewToken;
    setState(() => _previewLoading = true);
    try {
      final rows = await ApiService.previewRoomClosure(
        roomId: _roomId,
        startAt: _iso(_startsAt),
        endsAt: _effectiveEnd == null ? null : _iso(_effectiveEnd!),
      );
      if (!mounted || token != _previewToken) return;
      setState(() {
        _affected = [
          for (final row in rows) (row as Map).cast<String, dynamic>(),
        ];
        _previewLoading = false;
      });
    } catch (error) {
      if (!mounted || token != _previewToken) return;
      setState(() {
        _previewLoading = false;
        _error = 'Не удалось проверить занятия: $error';
      });
    }
  }

  void _setNextHour() {
    final now = CenterTime.now();
    setState(() {
      _startsAt = tz.TZDateTime(
        CenterTime.location,
        now.year,
        now.month,
        now.day,
        now.hour,
      ).add(const Duration(hours: 1));
      _endsAt = _endOfDay(_startsAt);
      _openEnded = false;
    });
    _refreshPreview();
  }

  void _setTomorrow() {
    final now = CenterTime.now();
    final tomorrow = tz.TZDateTime(
      CenterTime.location,
      now.year,
      now.month,
      now.day,
    ).add(const Duration(days: 1));
    setState(() {
      _startsAt = tomorrow;
      _endsAt = _endOfDay(tomorrow);
      _openEnded = false;
    });
    _refreshPreview();
  }

  void _setEndOfDay() {
    setState(() {
      _endsAt = _endOfDay(_startsAt);
      _openEnded = false;
    });
    _refreshPreview();
  }

  void _setOpenEnded() {
    setState(() {
      _openEnded = true;
      _endsAt = null;
    });
    _refreshPreview();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final current = isStart ? _startsAt : (_endsAt ?? _startsAt);
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
      locale: const Locale('ru'),
    );
    if (date == null) return;
    setState(() {
      final updated = tz.TZDateTime(
        CenterTime.location,
        date.year,
        date.month,
        date.day,
        current.hour,
        current.minute,
      );
      if (isStart) {
        _startsAt = updated;
        if (!_openEnded && (_endsAt == null || !_endsAt!.isAfter(updated))) {
          _endsAt = _endOfDay(updated);
        }
      } else {
        _endsAt = updated;
        _openEnded = false;
      }
    });
    _refreshPreview();
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _startsAt : (_endsAt ?? _startsAt);
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null) return;
    setState(() {
      final updated = tz.TZDateTime(
        CenterTime.location,
        current.year,
        current.month,
        current.day,
        time.hour,
        time.minute,
      );
      if (isStart) {
        _startsAt = updated;
        if (!_openEnded && (_endsAt == null || !_endsAt!.isAfter(updated))) {
          _endsAt = _endOfDay(updated);
        }
      } else {
        _endsAt = updated;
        _openEnded = false;
      }
    });
    _refreshPreview();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (_reasonController.text.trim().isEmpty) {
      setState(() => _error = 'Укажите причину закрытия');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      final result = await ApiService.createRoomClosure({
        'room_id': _roomId,
        'kind': _kind,
        'reason': _reasonController.text.trim(),
        'starts_at': _iso(_startsAt),
        'ends_at': _effectiveEnd == null ? null : _iso(_effectiveEnd!),
      });
      if (!mounted) return;
      final cancelled = (result['cancelled_lessons'] as List?)?.length ?? 0;
      Navigator.pop(context, {'cancelled_lessons': cancelled});
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _error = 'Не удалось создать закрытие: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      title: const Text('Закрыть помещение'),
      content: SizedBox(
        width: width > 720 ? 640 : width - 48,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _roomId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Помещение',
                  suffixIcon: IconButton(
                    tooltip: 'Открыть карточку помещения',
                    icon: const Icon(Icons.search),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RoomDetailScreen(roomId: _roomId),
                      ),
                    ),
                  ),
                ),
                items: [
                  for (final entry in widget.rooms.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _roomId = value);
                  _refreshPreview();
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: _kind,
                decoration: const InputDecoration(labelText: 'Вид закрытия'),
                items: const [
                  DropdownMenuItem(
                    value: 1,
                    child: Text('Приостановка эксплуатации'),
                  ),
                  DropdownMenuItem(
                    value: 2,
                    child: Text('Техническое закрытие (ремонт/авария)'),
                  ),
                ],
                onChanged: (value) => setState(() => _kind = value ?? 1),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _reasonController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Причина',
                  helperText: 'Например: ремонт, авария, предписание',
                ),
              ),
              const Divider(height: 28),
              Text('Начало', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Через час'),
                    selected: false,
                    onSelected: (_) => _setNextHour(),
                  ),
                  ChoiceChip(
                    label: const Text('С завтрашнего дня'),
                    selected: false,
                    onSelected: (_) => _setTomorrow(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickDate(isStart: true),
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: Text(
                        '${_startsAt.day.toString().padLeft(2, '0')}.'
                        '${_startsAt.month.toString().padLeft(2, '0')}.'
                        '${_startsAt.year}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickTime(isStart: true),
                      icon: const Icon(Icons.schedule, size: 18),
                      label: Text(
                        '${_startsAt.hour.toString().padLeft(2, '0')}:'
                        '${_startsAt.minute.toString().padLeft(2, '0')}',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Окончание', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('До конца дня'),
                    selected: !_openEnded,
                    onSelected: (_) => _setEndOfDay(),
                  ),
                  ChoiceChip(
                    label: const Text('До особого распоряжения'),
                    selected: _openEnded,
                    onSelected: (_) => _setOpenEnded(),
                  ),
                ],
              ),
              if (!_openEnded) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isStart: false),
                        icon: const Icon(Icons.calendar_today, size: 18),
                        label: Text(
                          '${_endsAt!.day.toString().padLeft(2, '0')}.'
                          '${_endsAt!.month.toString().padLeft(2, '0')}.'
                          '${_endsAt!.year}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickTime(isStart: false),
                        icon: const Icon(Icons.schedule, size: 18),
                        label: Text(
                          '${_endsAt!.hour.toString().padLeft(2, '0')}:'
                          '${_endsAt!.minute.toString().padLeft(2, '0')}',
                        ),
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '«До конца дня» закрывает помещение до 00:00 следующего дня.',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ),
              ],
              const Divider(height: 28),
              if (_previewLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(),
                )
              else
                _buildAffected(),
              if (_affected.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Занятия из списка будут отменены автоматически с причиной '
                    'закрытия; резервы услуг и брони оборудования освободятся.',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                  ),
                ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: Text(_isSubmitting ? 'Создаём…' : 'Закрыть помещение'),
        ),
      ],
    );
  }

  Widget _buildAffected() {
    if (_affected.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text('В интервал не попадает ни одно занятие этого помещения.'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'В интервал попадают занятия: ${_affected.length}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 200),
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: _affected.length,
            separatorBuilder: (_, _) => const Divider(height: 8),
            itemBuilder: (context, index) {
              final lesson = _affected[index];
              final start = DateTime.tryParse(
                lesson['start_plan_at']?.toString() ?? '',
              );
              final finish = DateTime.tryParse(
                lesson['finish_plan_at']?.toString() ?? '',
              );
              final time = start == null
                  ? ''
                  : '${CenterTime.format(start, 'dd.MM HH:mm')}'
                        '${finish == null ? '' : '–${CenterTime.format(finish, 'HH:mm')}'}';
              final who =
                  [
                        lesson['trainer_name'],
                        if ((lesson['participants_count'] as int? ?? 0) > 0)
                          'участников: ${lesson['participants_count']}',
                      ]
                      .whereType<String>()
                      .where((part) => part.isNotEmpty)
                      .join(' · ');
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_note_outlined, size: 20),
                title: Text(time),
                subtitle: who.isEmpty ? null : Text(who),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _CancelRoomClosureDialog extends StatefulWidget {
  const _CancelRoomClosureDialog({required this.cancelledCount});

  final int cancelledCount;

  @override
  State<_CancelRoomClosureDialog> createState() =>
      _CancelRoomClosureDialogState();
}

class _CancelRoomClosureDialogState extends State<_CancelRoomClosureDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _controller.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Укажите причину отмены');
      return;
    }
    Navigator.pop(context, reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Отменить закрытие помещения?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.cancelledCount > 0
                ? 'Помещение снова начнёт работать по обычному расписанию. '
                      'После отмены можно восстановить отменённые занятия: '
                      'доступные вернутся в расписание, конфликтующие — нет.'
                : 'Помещение снова начнёт работать по обычному расписанию.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Причина',
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Назад'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Отменить закрытие'),
        ),
      ],
    );
  }
}

class _RoomKindStyle {
  const _RoomKindStyle(this.label, this.icon, this.color);

  final String label;
  final IconData icon;
  final Color color;
}

_RoomKindStyle _roomKindStyle(int kind) {
  return switch (kind) {
    2 => const _RoomKindStyle(
      'Техническое закрытие',
      Icons.build_circle_outlined,
      Colors.orange,
    ),
    _ => const _RoomKindStyle(
      'Приостановка эксплуатации',
      Icons.pause_circle_outline,
      Colors.redAccent,
    ),
  };
}
