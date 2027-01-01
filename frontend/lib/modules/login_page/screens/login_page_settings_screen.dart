import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../services/api_service.dart';
import '../../../utils/center_time.dart';
import '../login_page_theme.dart';
import '../providers/login_page_providers.dart';
import '../widgets/login_page_preview.dart';

/// Админская настройка публичной страницы входа.
class LoginPageSettingsScreen extends ConsumerStatefulWidget {
  const LoginPageSettingsScreen({super.key});

  @override
  ConsumerState<LoginPageSettingsScreen> createState() =>
      _LoginPageSettingsScreenState();
}

class _LoginPageSettingsScreenState
    extends ConsumerState<LoginPageSettingsScreen> {
  static const _maxSlides = 5;

  final _headlineController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _contactAddressController = TextEditingController();
  final _contactHoursController = TextEditingController();
  bool _enabled = true;
  bool _saving = false;
  bool _initialized = false;
  bool _previewExpanded = false;
  LoginPageCarouselMode _carouselMode = LoginPageCarouselMode.manual;
  List<LoginPageSlide> _slides = [];
  List<LoginPageGroupOption> _groups = [];
  String? _selectedGroupId;

  @override
  void dispose() {
    _headlineController.dispose();
    _contactPhoneController.dispose();
    _contactAddressController.dispose();
    _contactHoursController.dispose();
    super.dispose();
  }

  void _initialize(LoginPageAdminData data) {
    _enabled = data.settings.isEnabled;
    _carouselMode = data.settings.carouselMode;
    _headlineController.text = data.settings.headline;
    _contactPhoneController.text = data.settings.contactPhone;
    _contactAddressController.text = data.settings.contactAddress;
    _contactHoursController.text = data.settings.contactHours;
    _slides = List.of(data.slides);
    _groups = List.of(data.groups);
    _selectedGroupId = _groups.isEmpty ? null : _groups.first.id;
    _initialized = true;
  }

  @override
  Widget build(BuildContext context) {
    final admin = ref.watch(loginPageAdminProvider);
    final data = admin.valueOrNull;
    if (!_initialized && data != null) {
      _initialize(data);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Настройка страницы входа'),
        actions: [
          IconButton(
            tooltip: 'Сохранить',
            onPressed: data == null || _saving ? null : _save,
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
      body: admin.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Не удалось загрузить настройки: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (_) => _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1000;
        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 12, 32),
                  children: [_buildFormContent()],
                ),
              ),
              Expanded(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Предпросмотр',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Так страница выглядит на смартфоне',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.contain,
                          child: SizedBox(
                            width: 330,
                            height: 715,
                            child: _buildPreview(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildFormContent(),
            const SizedBox(height: 8),
            Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                initiallyExpanded: _previewExpanded,
                onExpansionChanged: (value) =>
                    setState(() => _previewExpanded = value),
                leading: const Icon(Icons.phone_android),
                title: const Text('Предпросмотр на смартфоне'),
                children: [
                  SizedBox(
                    height: 560,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: SizedBox(
                          width: 300,
                          height: 650,
                          child: _buildPreview(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFormContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildAppearanceCard(),
        const SizedBox(height: 12),
        _buildContactsCard(),
        const SizedBox(height: 12),
        _buildCarouselCard(),
      ],
    );
  }

  Widget _buildAppearanceCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Оформление', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Заголовок используется, когда слайдов нет: на градиенте '
              'с логотипом.',
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _headlineController,
              maxLength: 120,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Заголовок',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _enabled,
              title: const Text('Показывать карусель'),
              subtitle: const Text(
                'Если выключить, на странице входа останется градиент '
                'с логотипом.',
              ),
              onChanged: (value) => setState(() => _enabled = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Контакты', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Показываются внизу страницы входа. Пустые поля скрываются.',
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _contactPhoneController,
              decoration: const InputDecoration(
                labelText: 'Телефон',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _contactAddressController,
              decoration: const InputDecoration(
                labelText: 'Адрес',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _contactHoursController,
              decoration: const InputDecoration(
                labelText: 'Часы работы',
                prefixIcon: Icon(Icons.schedule),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCarouselCard() {
    final group = _selectedGroup;
    final isAuto = _carouselMode == LoginPageCarouselMode.auto;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Карусель',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (!isAuto)
                  Text(
                    '${_slides.length}/$_maxSlides',
                    style: TextStyle(
                      color: _slides.length >= _maxSlides
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.outline,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<LoginPageCarouselMode>(
              segments: const [
                ButtonSegment(
                  value: LoginPageCarouselMode.manual,
                  label: Text('Вручную'),
                  icon: Icon(Icons.tune),
                ),
                ButtonSegment(
                  value: LoginPageCarouselMode.auto,
                  label: Text('Авто'),
                  icon: Icon(Icons.auto_awesome),
                ),
              ],
              selected: {_carouselMode},
              onSelectionChanged: (selection) =>
                  setState(() => _carouselMode = selection.first),
            ),
            const SizedBox(height: 12),
            Text(
              isAuto
                  ? 'Автоматически показывается галерея активной группы, '
                        'у которой ближайшее занятие по расписанию.'
                  : 'Выберите активную группу, затем фотографии из её '
                        'галереи. Файлы не копируются.',
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
            const SizedBox(height: 12),
            if (isAuto)
              _buildAutoCarouselInfo()
            else ...[
              if (_groups.isEmpty)
                const _EmptyHint(
                  'Нет активных групп. Создайте группу и добавьте фотографии '
                  'в её галерею.',
                )
              else
                DropdownButtonFormField<String>(
                  key: ValueKey('group-${_selectedGroupId ?? ''}'),
                  initialValue: _selectedGroupId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Группа',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final option in _groups)
                      DropdownMenuItem(
                        value: option.id,
                        child: Text(
                          option.photoUrls.isEmpty
                              ? '${option.name} · нет фото'
                              : '${option.name} · '
                                    '${option.photoUrls.length} фото',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedGroupId = value);
                    }
                  },
                ),
              if (group != null) ...[
                const SizedBox(height: 12),
                if (group.photoUrls.isEmpty)
                  _EmptyHint(
                    'В галерее группы «${group.name}» пока нет фотографий. '
                    'Добавьте их в карточке группы.',
                  )
                else
                  _buildPhotoGrid(group),
              ],
              const SizedBox(height: 20),
              Text(
                'Выбранные слайды',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Перетаскивайте за ручку слева, чтобы изменить порядок.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.outline,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 8),
              if (_slides.isEmpty)
                const _EmptyHint(
                  'Слайдов пока нет. Страница входа покажет градиент '
                  'с логотипом.',
                )
              else
                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: _slides.length,
                  onReorder: _reorder,
                  itemBuilder: (context, index) {
                    final slide = _slides[index];
                    return _SlideEditorCard(
                      key: ValueKey('slide-${slide.photoUrl}'),
                      index: index,
                      slide: slide,
                      onActiveChanged: (value) =>
                          _updateActive(slide.photoUrl, value),
                      onRemove: () => _removeSlide(slide.photoUrl),
                    );
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAutoCarouselInfo() {
    final nearest = _nearestScheduledGroup;
    final hintStyle = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Показываются до $_maxSlides фотографий из галереи группы с '
            'ближайшим занятием. Ручной список слайдов сохраняется и '
            'применится после переключения обратно.',
            style: hintStyle,
          ),
          const SizedBox(height: 8),
          if (nearest == null)
            Text(
              'Сейчас нет активных групп с ближайшими занятиями и фото — '
              'на странице входа будет градиент с логотипом.',
              style: hintStyle,
            )
          else ...[
            Text(
              'Сейчас выбрана группа: ${nearest.name}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Ближайшее занятие: '
              '${DateFormat('d MMMM yyyy, HH:mm', 'ru').format(CenterTime.from(nearest.nextLessonAt!))}',
              style: hintStyle,
            ),
          ],
        ],
      ),
    );
  }

  LoginPageGroupOption? get _nearestScheduledGroup {
    LoginPageGroupOption? best;
    for (final group in _groups) {
      final next = group.nextLessonAt;
      if (next == null || group.photoUrls.isEmpty) continue;
      if (best == null || next.isBefore(best.nextLessonAt!)) {
        best = group;
      }
    }
    return best;
  }

  List<LoginPageSlide> get _previewSlides {
    if (_carouselMode != LoginPageCarouselMode.auto) return _slides;
    final group = _nearestScheduledGroup;
    if (group == null) return const [];
    final photos = group.photoUrls.take(_maxSlides).toList();
    return [
      for (var index = 0; index < photos.length; index++)
        LoginPageSlide(
          groupId: group.id,
          groupName: group.name,
          groupDescription: group.description,
          photoUrl: photos[index],
          sortOrder: index,
          nextLessonAt: group.nextLessonAt,
        ),
    ];
  }

  LoginPageGroupOption? get _selectedGroup {
    for (final group in _groups) {
      if (group.id == _selectedGroupId) return group;
    }
    return null;
  }

  Widget _buildPhotoGrid(LoginPageGroupOption group) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560 ? 5 : 3;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: group.photoUrls.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1,
          ),
          itemBuilder: (context, index) {
            final url = group.photoUrls[index];
            final selected = _slides.any((slide) => slide.photoUrl == url);
            return _PhotoTile(
              url: url,
              selected: selected,
              onTap: () => _togglePhoto(group, url),
            );
          },
        );
      },
    );
  }

  void _togglePhoto(LoginPageGroupOption group, String photoUrl) {
    final existing = _slides.indexWhere((slide) => slide.photoUrl == photoUrl);
    if (existing >= 0) {
      _removeSlide(photoUrl);
      return;
    }
    if (_slides.length >= _maxSlides) {
      _showMessage('В карусели может быть не более $_maxSlides слайдов');
      return;
    }
    setState(() {
      _slides = [
        ..._slides,
        LoginPageSlide(
          groupId: group.id,
          groupName: group.name,
          photoUrl: photoUrl,
          sortOrder: _slides.length,
        ),
      ];
    });
  }

  void _removeSlide(String photoUrl) {
    setState(() {
      _slides = [
        for (final slide in _slides)
          if (slide.photoUrl != photoUrl) slide,
      ];
    });
  }

  void _updateActive(String photoUrl, bool isActive) {
    setState(() {
      _slides = [
        for (final slide in _slides)
          if (slide.photoUrl == photoUrl)
            slide.copyWith(isActive: isActive)
          else
            slide,
      ];
    });
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex -= 1;
      final item = _slides.removeAt(oldIndex);
      _slides.insert(newIndex, item);
    });
  }

  Widget _buildPreview() {
    return LoginPagePreview(
      headline: _headlineController.text,
      slides: _previewSlides,
      isEnabled: _enabled,
    );
  }

  Future<void> _save() async {
    final headline = _headlineController.text.trim();
    if (headline.isEmpty) {
      _showMessage('Укажите заголовок страницы входа', error: true);
      return;
    }
    if (_slides.length > _maxSlides) {
      _showMessage('В карусели может быть не более $_maxSlides слайдов');
      return;
    }

    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await ApiService.saveAdminLoginPage(
        isEnabled: _enabled,
        carouselMode: _carouselMode,
        headline: headline,
        contactPhone: _contactPhoneController.text.trim(),
        contactAddress: _contactAddressController.text.trim(),
        contactHours: _contactHoursController.text.trim(),
        slides: _slides,
      );
      if (!mounted) return;
      setState(() {
        _saving = false;
        _initialized = true;
        _enabled = saved.settings.isEnabled;
        _carouselMode = saved.settings.carouselMode;
        _headlineController.text = saved.settings.headline;
        _contactPhoneController.text = saved.settings.contactPhone;
        _contactAddressController.text = saved.settings.contactAddress;
        _contactHoursController.text = saved.settings.contactHours;
        _slides = List.of(saved.slides);
        _groups = List.of(saved.groups);
        if (_groups.isEmpty) {
          _selectedGroupId = null;
        } else if (!_groups.any((group) => group.id == _selectedGroupId)) {
          _selectedGroupId = _groups.first.id;
        }
      });
      ref.invalidate(publicLoginPageProvider);
      messenger.clearSnackBars();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Настройки страницы входа сохранены'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Ошибка сохранения: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showMessage(String text, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: error ? Colors.red : null),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.url,
    required this.selected,
    required this.onTap,
  });

  final String url;
  final bool selected;
  final VoidCallback onTap;

  String get _fullUrl {
    if (url.startsWith('http')) return url;
    final base = ApiService.baseUrl;
    return '$base/${url.startsWith('/') ? url.substring(1) : url}';
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              _fullUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => ColoredBox(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: const Icon(Icons.broken_image, size: 22),
              ),
            ),
          ),
          if (selected)
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent, width: 3),
                color: accent.withAlpha(38),
              ),
            ),
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? accent : Colors.black.withAlpha(90),
              ),
              child: Icon(
                selected ? Icons.check : Icons.add,
                size: 15,
                color: selected ? LoginPageTheme.ink : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideEditorCard extends StatelessWidget {
  const _SlideEditorCard({
    super.key,
    required this.index,
    required this.slide,
    required this.onActiveChanged,
    required this.onRemove,
  });

  final int index;
  final LoginPageSlide slide;
  final ValueChanged<bool> onActiveChanged;
  final VoidCallback onRemove;

  String get _fullUrl {
    if (slide.photoUrl.startsWith('http')) return slide.photoUrl;
    final base = ApiService.baseUrl;
    return '$base/${slide.photoUrl.startsWith('/') ? slide.photoUrl.substring(1) : slide.photoUrl}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.only(top: 18, right: 4),
                    child: Icon(Icons.drag_handle),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    _fullUrl,
                    width: 54,
                    height: 54,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 54,
                      height: 54,
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.broken_image, size: 20),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slide.groupName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Фото слайда',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Убрать слайд',
                  onPressed: onRemove,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Row(
              children: [
                const SizedBox(width: 56),
                const Expanded(child: Text('Показывать на странице')),
                Switch(value: slide.isActive, onChanged: onActiveChanged),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    );
  }
}
