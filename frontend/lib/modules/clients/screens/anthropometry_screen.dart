import 'package:fitman_app/modules/clients/screens/anthropometry_edit_screen.dart';
import 'package:fitman_app/modules/clients/widgets/fixed_values_view.dart';
import 'package:fitman_app/modules/clients/screens/anthropometry_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../users/providers/auth_provider.dart';

class AnthropometryScreen extends ConsumerStatefulWidget {
  final String? clientId;
  final bool isEmbedded;

  const AnthropometryScreen({super.key, this.clientId, this.isEmbedded = false});

  @override
  ConsumerState<AnthropometryScreen> createState() =>
      _AnthropometryScreenState();
}

class _AnthropometryScreenState extends ConsumerState<AnthropometryScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _showFab = false;
  bool _initialTabChecked = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) {
        setState(() {
          _showFab = _tabController.index == 1;
        });
      }
    });
    // Set initial state
    _showFab = _tabController.index == 1;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant AnthropometryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.clientId != widget.clientId) {
      _initialTabChecked = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.asData?.value.user;
    final currentUserId = user?.id;
    final targetClientId = widget.clientId ?? currentUserId;

    if (targetClientId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Антропометрия')),
        body: const Center(child: Text('Не удалось определить ID клиента.')),
      );
    }

    final roles = user?.roles.map((r) => r.name).toSet() ?? {};
    final canEdit = roles.contains('admin') ||
        roles.contains('trainer') ||
        roles.contains('instructor') ||
        roles.contains('manager');
    
    final showArchived = ref.watch(showArchivedProvider);
    final fixedAsync = ref.watch(fixedAnthropometryProvider(targetClientId));

    // Без постоянных данных открываем вкладку «Постоянные данные»,
    // с заполненными данными — вкладку «Замеры».
    if (!_initialTabChecked && fixedAsync.hasValue) {
      _initialTabChecked = true;
      final targetTab = fixedAsync.value == null ? 0 : 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _tabController.index != targetTab) {
          _tabController.animateTo(targetTab);
        }
      });
    }

    final tabBar = TabBar(
      controller: _tabController,
      tabs: const [
        Tab(text: 'Постоянные данные'),
        Tab(text: 'Замеры'),
      ],
    );

    return Scaffold(
      appBar: widget.isEmbedded
          ? AppBar(
              automaticallyImplyLeading: false,
              title: Container(),
              titleSpacing: 0,
              bottom: tabBar,
            )
          : AppBar(
              title: const Text('Антропометрия'),
              actions: [
                if (_showFab) ...[
                  const Center(
                      child:
                          Text('Архив', style: TextStyle(fontSize: 14))),
                  Switch(
                    value: showArchived,
                    onChanged: (value) {
                      ref.read(showArchivedProvider.notifier).state = value;
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ],
              bottom: tabBar,
            ),
      body: TabBarView(
        controller: _tabController,
        children: [
          FixedValuesView(clientId: targetClientId),
          AnthropometryListScreen(clientId: targetClientId),
        ],
      ),
      floatingActionButton: _showFab && canEdit
          ? FloatingActionButton(
              heroTag: 'add_periodic_measurement',
              onPressed: () {
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) =>
                        AnthropometryEditScreen(clientId: targetClientId)));
              },
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
