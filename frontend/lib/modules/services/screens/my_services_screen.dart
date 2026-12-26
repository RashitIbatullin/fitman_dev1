import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/services_api.dart';
import '../../users/access_policy.dart';
import '../../users/providers/auth_provider.dart';
import '../providers/services_provider.dart';
import '../utils/purchase_ui.dart';
import '../utils/service_category.dart';
import '../utils/service_type_visuals.dart';
import '../widgets/service_payment_dialog.dart';
import '../widgets/service_sale_dialog.dart';
import 'service_purchase_detail_screen.dart';
import 'service_purchase_edit_screen.dart';
import 'services_dashboard_screen.dart';

/// Оформленные услуги клиента.
///
/// Для самого клиента — «Мои услуги», для сотрудника в карточке клиента —
/// «Услуги клиента». Создание позиции каталога живёт в разделе «Услуги»,
/// здесь только просмотр и оформление покупки.
class MyServicesScreen extends ConsumerStatefulWidget {
  const MyServicesScreen({super.key, required this.clientId});

  final String clientId;

  @override
  ConsumerState<MyServicesScreen> createState() => _MyServicesScreenState();
}

class _MyServicesScreenState extends ConsumerState<MyServicesScreen> {
  final TextEditingController _searchController = TextEditingController();

  ServiceCategory? _selectedCategory;
  bool _onlyArchived = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isStaff() {
    final selectedRole = ref.watch(authProvider).value?.selectedRole;
    return AppAccess.isManagerOrAdminSelected(selectedRole);
  }

  void _reload() {
    ref.invalidate(clientServicesProvider(widget.clientId));
  }

  Future<void> _openSale() async {
    final created = await showDialog<bool>(
      context: context,
      builder: (context) => ServiceSaleDialog(clientId: widget.clientId),
    );
    if (created == true) {
      _reload();
    }
  }

  Future<void> _openDetail(ServicePurchase purchase) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) =>
            ServicePurchaseDetailScreen(purchase: purchase),
      ),
    );
    if (changed == true) {
      _reload();
    }
  }

  Future<void> _openPayment(ServicePurchase purchase) async {
    final paid = await showDialog<bool>(
      context: context,
      builder: (context) => ServicePaymentDialog(purchase: purchase),
    );
    if (paid == true) {
      _reload();
    }
  }

  Future<void> _openEdit(ServicePurchase purchase) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) =>
            ServicePurchaseEditScreen(purchase: purchase),
      ),
    );
    if (saved == true) {
      _reload();
    }
  }

  Future<void> _archive(ServicePurchase purchase) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => _PurchaseArchiveDialog(purchase: purchase),
    );
    if (reason == null) {
      return;
    }

    try {
      await ServicesApiService().archivePurchase(
        purchase.id,
        reason: reason,
      );
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Услуга «${purchase.serviceName}» в архиве')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось архивировать: $error')),
      );
    }
  }

  Future<void> _unarchive(ServicePurchase purchase) async {
    try {
      await ServicesApiService().unarchivePurchase(purchase.id);
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Услуга «${purchase.serviceName}» восстановлена')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось восстановить: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final purchasesAsync = ref.watch(clientServicesProvider(widget.clientId));
    final currentUser = ref.watch(authProvider).value?.user;
    final selectedRole = ref.watch(authProvider).value?.selectedRole;
    final canManage = AppAccess.isManagerOrAdminSelected(selectedRole);
    final isOwn = currentUser?.id == widget.clientId;

    return Scaffold(
      appBar: AppBar(
        title: Text(isOwn ? 'Мои услуги' : 'Услуги клиента'),
        actions: [
          if (canManage)
            IconButton(
              icon: const Icon(Icons.tune),
              tooltip: 'Каталог услуг',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ServicesDashboardScreen(),
                  ),
                );
              },
            ),
        ],
      ),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              heroTag: 'sale-service-fab',
              onPressed: _openSale,
              icon: const Icon(Icons.add_shopping_cart),
              label: const Text('Оформить услугу'),
              shape: const StadiumBorder(),
            )
          : null,
      body: purchasesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.redAccent,
                ),
                const SizedBox(height: 16),
                Text(
                  'Не удалось загрузить услуги: $error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _reload,
                  child: const Text('Повторить'),
                ),
              ],
            ),
          ),
        ),
        data: (purchases) => _buildDashboard(purchases),
      ),
    );
  }

  Widget _buildDashboard(List<ServicePurchase> purchases) {
    final archived = purchases
        .where((purchase) => purchase.archivedAt != null)
        .toList();
    final active = purchases
        .where((purchase) => purchase.archivedAt == null)
        .toList();
    final source = _onlyArchived ? archived : active;

    return Column(
      children: [
        _StatsCard(
          purchases: purchases,
          active: active,
          archived: archived,
          onlyArchived: _onlyArchived,
          onShowActive: () => setState(() => _onlyArchived = false),
          onShowArchived: () => setState(() => _onlyArchived = true),
        ),
        _FiltersCard(
          searchController: _searchController,
          selectedCategory: _selectedCategory,
          onlyArchived: _onlyArchived,
          onCategoryChanged: (value) =>
              setState(() => _selectedCategory = value),
          onArchivedChanged: (value) =>
              setState(() => _onlyArchived = value),
        ),
        Expanded(
          child: _buildList(_applyFilters(source), canManage: _isStaff()),
        ),
      ],
    );
  }

  Widget _buildList(
    List<ServicePurchase> items, {
    required bool canManage,
  }) {
    if (items.isEmpty) {
      return _EmptyList(
        category: _selectedCategory,
        archived: _onlyArchived,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        _reload();
        await ref.read(clientServicesProvider(widget.clientId).future);
      },
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 88),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final purchase = items[index];
          return _PurchaseRow(
            purchase: purchase,
            canManage: canManage,
            onTap: () => _openDetail(purchase),
            onEdit: canManage ? () => _openEdit(purchase) : null,
            onPay: canManage &&
                    purchase.archivedAt == null &&
                    purchase.paymentStatus == ServicePaymentStatus.debt
                ? () => _openPayment(purchase)
                : null,
            onArchive: canManage &&
                    purchase.archivedAt == null &&
                    purchase.status >= ServicePurchaseStatus.exhausted
                ? () => _archive(purchase)
                : null,
            onUnarchive: canManage && purchase.archivedAt != null
                ? () => _unarchive(purchase)
                : null,
          );
        },
      ),
    );
  }

  List<ServicePurchase> _applyFilters(List<ServicePurchase> items) {
    final query = _searchController.text.trim().toLowerCase();
    return items.where((purchase) {
      final matchesCategory = _selectedCategory == null ||
          classifyPurchase(purchase) == _selectedCategory;
      final matchesSearch =
          query.isEmpty || purchase.serviceName.toLowerCase().contains(query);
      return matchesCategory && matchesSearch;
    }).toList();
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({
    required this.purchases,
    required this.active,
    required this.archived,
    required this.onlyArchived,
    required this.onShowActive,
    required this.onShowArchived,
  });

  final List<ServicePurchase> purchases;
  final List<ServicePurchase> active;
  final List<ServicePurchase> archived;
  final bool onlyArchived;
  final VoidCallback onShowActive;
  final VoidCallback onShowArchived;

  @override
  Widget build(BuildContext context) {
    final current = active
        .where(
          (purchase) =>
              purchase.status == ServicePurchaseStatus.active ||
              purchase.status == ServicePurchaseStatus.frozen,
        )
        .toList();
    final hasUnlimited = current.any(
      (purchase) =>
          purchase.usageLimitMode == ServiceUsageLimitMode.unlimited,
    );
    final remaining = current.fold<int>(
      0,
      (sum, purchase) => sum + (purchase.remainingUses ?? 0),
    );

    return Card(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.spaceAround,
          children: [
            _StatTile(
              title: 'Всего',
              value: '${purchases.length}',
              color: Theme.of(context).colorScheme.primary,
              isActive: !onlyArchived,
              onTap: onShowActive,
            ),
            _StatTile(
              title: 'Активных',
              value: '${current.length}',
              color: Colors.green,
              isActive: !onlyArchived,
              onTap: onShowActive,
            ),
            _StatTile(
              title: 'Осталось занятий',
              value: hasUnlimited ? '∞' : '$remaining',
              color: Colors.blue,
              isActive: false,
              onTap: () {},
            ),
            _StatTile(
              title: 'В архиве',
              value: '${archived.length}',
              color: Colors.brown,
              isActive: onlyArchived,
              onTap: onShowArchived,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.title,
    required this.value,
    required this.color,
    required this.isActive,
    required this.onTap,
  });

  final String title;
  final String value;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? colorScheme.primary.withAlpha((255 * 0.1).round())
              : null,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? colorScheme.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(title, style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _FiltersCard extends StatelessWidget {
  const _FiltersCard({
    required this.searchController,
    required this.selectedCategory,
    required this.onlyArchived,
    required this.onCategoryChanged,
    required this.onArchivedChanged,
  });

  final TextEditingController searchController;
  final ServiceCategory? selectedCategory;
  final bool onlyArchived;
  final ValueChanged<ServiceCategory?> onCategoryChanged;
  final ValueChanged<bool> onArchivedChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            TextField(
              controller: searchController,
              decoration: InputDecoration(
                isDense: true,
                labelText: 'Поиск по названию',
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
                suffixIcon: searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: searchController.clear,
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<ServiceCategory?>(
                    key: ValueKey(selectedCategory),
                    initialValue: selectedCategory,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Раздел услуг',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem<ServiceCategory?>(
                        value: null,
                        child: Text('Все'),
                      ),
                      ...ServiceCategory.values.map(
                        (category) => DropdownMenuItem<ServiceCategory?>(
                          value: category,
                          child: Text(
                            category.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: onCategoryChanged,
                  ),
                ),
                const SizedBox(width: 12),
                const Text('Архив'),
                Switch(
                  value: onlyArchived,
                  onChanged: onArchivedChanged,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PurchaseRow extends StatelessWidget {
  const _PurchaseRow({
    required this.purchase,
    required this.canManage,
    required this.onTap,
    required this.onEdit,
    required this.onPay,
    required this.onArchive,
    required this.onUnarchive,
  });

  final ServicePurchase purchase;
  final bool canManage;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onPay;
  final VoidCallback? onArchive;
  final VoidCallback? onUnarchive;

  @override
  Widget build(BuildContext context) {
    final category = classifyPurchase(purchase);
    final archived = purchase.archivedAt != null;
    final canArchive = purchase.status >= ServicePurchaseStatus.exhausted;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              color: archived
                  ? Theme.of(context).colorScheme.surfaceContainerHighest
                  : null,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: serviceCategoryColor(category),
          child: Icon(
            serviceTypeIcon(purchase.serviceTypeCode, category),
            color: Colors.white,
            size: 20,
          ),
        ),
        title: Text(
          purchase.serviceName,
          style: Theme.of(context).textTheme.titleMedium,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    purchase.serviceTypeTitle ?? '',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (archived) ...[
                  const Chip(
                    label: Text(
                      'Архив',
                      style: TextStyle(fontSize: 11, color: Colors.white),
                    ),
                    backgroundColor: Colors.brown,
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 4),
                ],
                Chip(
                  label: Text(
                    purchaseStatusLabel(purchase.status),
                    style: const TextStyle(fontSize: 11, color: Colors.white),
                  ),
                  backgroundColor: purchaseStatusColor(purchase.status),
                  visualDensity: VisualDensity.compact,
                ),
                if (purchase.paymentStatus == ServicePaymentStatus.debt) ...[
                  const SizedBox(width: 4),
                  const Chip(
                    label: Text(
                      'Долг',
                      style: TextStyle(fontSize: 11, color: Colors.white),
                    ),
                    backgroundColor: Colors.redAccent,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _InfoChip(
                  icon: Icons.confirmation_number_outlined,
                  label: purchaseRemainingLabel(purchase),
                ),
                if (purchase.actualExpiryDate != null)
                  _InfoChip(
                    icon: Icons.event_outlined,
                    label:
                        'до ${formatPurchaseDate(purchase.actualExpiryDate!)}',
                  ),
              ],
            ),
          ],
        ),
        trailing: !canManage
            ? null
            : PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'pay':
                      onPay?.call();
                      break;
                    case 'edit':
                      onEdit?.call();
                      break;
                    case 'archive':
                      onArchive?.call();
                      break;
                    case 'unarchive':
                      onUnarchive?.call();
                      break;
                  }
                },
                itemBuilder: (context) => <PopupMenuEntry<String>>[
                  if (!archived) ...[
                    if (onPay != null)
                      const PopupMenuItem<String>(
                        value: 'pay',
                        child: Text('Фиксация оплаты'),
                      ),
                    const PopupMenuItem<String>(
                      value: 'edit',
                      child: Text('Изменить'),
                    ),
                    if (canArchive)
                      const PopupMenuItem<String>(
                        value: 'archive',
                        child: Text('Архивировать'),
                      )
                    else
                      const PopupMenuItem<String>(
                        value: 'archive',
                        enabled: false,
                        child: Text('Архивировать (только завершённые)'),
                      ),
                  ] else
                    const PopupMenuItem<String>(
                      value: 'unarchive',
                      child: Text('Деархивировать'),
                    ),
                ],
              ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: Colors.blueGrey),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _PurchaseArchiveDialog extends StatefulWidget {
  const _PurchaseArchiveDialog({required this.purchase});

  final ServicePurchase purchase;

  @override
  State<_PurchaseArchiveDialog> createState() => _PurchaseArchiveDialogState();
}

class _PurchaseArchiveDialogState extends State<_PurchaseArchiveDialog> {
  final TextEditingController _reasonController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submit() {
    final reason = _reasonController.text.trim();
    if (reason.length < 5) {
      setState(() => _error = 'Причина — не менее 5 символов');
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Архивировать «${widget.purchase.serviceName}»'),
      content: TextField(
        controller: _reasonController,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Причина архивации',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Архивировать'),
        ),
      ],
    );
  }
}

class _EmptyList extends StatelessWidget {
  const _EmptyList({required this.category, required this.archived});

  final ServiceCategory? category;
  final bool archived;

  @override
  Widget build(BuildContext context) {
    final category = this.category;
    final message = category == null
        ? (archived ? 'В архиве услуг нет' : 'Услуг нет')
        : (archived
            ? 'В архиве по разделу «${category.label}» услуг нет'
            : 'В разделе «${category.label}» услуг нет');

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              category == null
                  ? Icons.card_membership_outlined
                  : _categoryIcon(category),
              size: 56,
              color: Colors.grey,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _categoryIcon(ServiceCategory category) {
  switch (category) {
    case ServiceCategory.training:
      return Icons.fitness_center;
    case ServiceCategory.medical:
      return Icons.medical_services_outlined;
    case ServiceCategory.cosmetology:
      return Icons.spa_outlined;
    case ServiceCategory.other:
      return Icons.miscellaneous_services_outlined;
  }
}
