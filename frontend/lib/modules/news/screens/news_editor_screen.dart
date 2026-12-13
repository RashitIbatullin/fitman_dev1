import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';

/// Редактор новости: заголовок, текст и публикация.
class NewsEditorScreen extends ConsumerStatefulWidget {
  const NewsEditorScreen({super.key, this.news});

  final LoginNews? news;

  @override
  ConsumerState<NewsEditorScreen> createState() => _NewsEditorScreenState();
}

class _NewsEditorScreenState extends ConsumerState<NewsEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _isPublished = false;
  bool _saving = false;

  bool get _isEdit => widget.news?.id != null;

  @override
  void initState() {
    super.initState();
    final news = widget.news;
    if (news != null) {
      _titleController.text = news.title;
      _bodyController.text = news.body;
      _isPublished = news.isPublished;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Редактировать новость' : 'Новая новость'),
        actions: [
          IconButton(
            tooltip: 'Сохранить',
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _titleController,
              maxLength: 200,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Заголовок',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Укажите заголовок';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bodyController,
              minLines: 10,
              maxLines: 20,
              maxLength: 20000,
              decoration: const InputDecoration(
                labelText: 'Текст новости',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Введите текст новости';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _isPublished,
              title: const Text('Опубликовать'),
              subtitle: const Text(
                'Опубликованная новость сразу появляется на странице входа.',
              ),
              onChanged: (value) => setState(() => _isPublished = value),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final id = widget.news?.id;
      if (id == null) {
        await ApiService.createNews(
          title: _titleController.text.trim(),
          body: _bodyController.text.trim(),
          isPublished: _isPublished,
        );
      } else {
        await ApiService.updateNews(
          id: id,
          title: _titleController.text.trim(),
          body: _bodyController.text.trim(),
          isPublished: _isPublished,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ошибка сохранения: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
