import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';
import '../../public_info/providers/public_info_providers.dart';

/// Форма заявки на пробное занятие для будущего лендинга и ручных сценариев.
///
/// С публичных экранов приложения не открывается.
class TrialLessonSheet extends ConsumerStatefulWidget {
  const TrialLessonSheet({super.key});

  @override
  ConsumerState<TrialLessonSheet> createState() => _TrialLessonSheetState();
}

class _TrialLessonSheetState extends ConsumerState<TrialLessonSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _commentController = TextEditingController();
  String? _directionId;
  bool _consent = false;
  bool _sending = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final directions = ref.watch(publicDirectionsProvider).valueOrNull ?? [];

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 4,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Пробное занятие',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Оставьте контакты — администратор свяжется и подберёт '
                'удобное время.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.outline,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Имя',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 2) {
                    return 'Укажите имя';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Телефон',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 7) {
                    return 'Укажите телефон';
                  }
                  return null;
                },
              ),
              if (directions.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _directionId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Направление',
                    prefixIcon: Icon(Icons.fitness_center),
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Не выбрано'),
                    ),
                    for (final direction in directions)
                      DropdownMenuItem(
                        value: direction.id,
                        child: Text(
                          direction.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() => _directionId = value);
                  },
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _commentController,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                decoration: const InputDecoration(
                  labelText: 'Комментарий',
                  hintText: 'Удобное время, пожелания',
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _consent,
                onChanged: (value) => setState(() => _consent = value ?? false),
                title: const Text(
                  'Согласен на обработку персональных данных',
                  style: TextStyle(fontSize: 13),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _sending ? null : _submit,
                  child: _sending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Отправить заявку'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_consent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Подтвердите согласие на обработку данных'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _sending = true);
    try {
      await ApiService.createLead(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        direction: _directionName,
        comment: _commentController.text.trim(),
        consent: _consent,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось отправить заявку: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String get _directionName {
    final id = _directionId;
    if (id == null || id.isEmpty) return '';
    final directions = ref.read(publicDirectionsProvider).valueOrNull ?? [];
    for (final direction in directions) {
      if (direction.id == id) return direction.name;
    }
    return '';
  }
}
