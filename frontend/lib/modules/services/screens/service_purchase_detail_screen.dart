import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/payment_source_options.dart' as payment_sources;
import '../utils/purchase_ui.dart';
import '../utils/service_category.dart';
import '../utils/service_type_visuals.dart';
import '../widgets/service_payment_dialog.dart';

/// Карточка просмотра оформленной услуги клиента.
class ServicePurchaseDetailScreen extends ConsumerStatefulWidget {
  const ServicePurchaseDetailScreen({super.key, required this.purchase});

  final ServicePurchase purchase;

  @override
  ConsumerState<ServicePurchaseDetailScreen> createState() =>
      _ServicePurchaseDetailScreenState();
}

class _ServicePurchaseDetailScreenState
    extends ConsumerState<ServicePurchaseDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final purchase = widget.purchase;
    final category = classifyPurchase(purchase);

    return Scaffold(
      appBar: AppBar(
        title: Text(purchase.serviceName),
        actions: [
          if (purchase.paymentStatus == ServicePaymentStatus.debt)
            TextButton(
              onPressed: () async {
                final paid = await showDialog<bool>(
                  context: context,
                  builder: (context) =>
                      ServicePaymentDialog(purchase: purchase),
                );
                if (paid == true && context.mounted) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Фиксация оплаты'),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: serviceCategoryColor(category),
                        child: Icon(
                          serviceTypeIcon(
                            purchase.serviceTypeCode,
                            category,
                          ),
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          purchase.serviceName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      Chip(
                        label: Text(purchaseStatusLabel(purchase.status)),
                        backgroundColor:
                            purchaseStatusColor(purchase.status),
                        labelStyle:
                            const TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    purchase.serviceTypeTitle ?? '',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (purchase.archivedAt != null)
            Card(
              color: Colors.brown.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'В архиве',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Причина: ${purchase.archivedReason ?? 'не указана'}',
                    ),
                    Text(
                      'Дата: ${formatPurchaseDate(purchase.archivedAt!)}',
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          _InfoCard(
            title: 'Остаток и срок',
            children: [
              _DetailRow(
                label: 'Остаток',
                value: purchaseRemainingLabel(purchase),
              ),
              if (purchase.totalUses != null)
                _DetailRow(
                  label: 'Всего использований',
                  value: '${purchase.totalUses}',
                ),
              if (purchase.usageLimitMode == ServiceUsageLimitMode.quota)
                _DetailRow(
                  label: 'Квота периода',
                  value:
                      '${purchase.quotaUsed ?? 0} из ${purchase.quotaLimit ?? 0}',
                ),
              _DetailRow(
                label: 'Срок действия',
                value: purchase.actualExpiryDate == null
                    ? 'Не ограничен'
                    : formatPurchaseDate(purchase.actualExpiryDate!),
              ),
              _DetailRow(
                label: 'Оформлена',
                value: formatPurchaseDate(purchase.purchaseDate),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _InfoCard(
            title: 'Оплата',
            children: [
              _DetailRow(
                label: 'Стоимость',
                value: purchase.finalPrice == null
                    ? 'Без стоимости'
                    : '${formatPurchaseMoney(purchase.finalPrice!)} ₽',
              ),
              _DetailRow(
                label: 'Статус оплаты',
                value: _paymentStatusLabel(purchase.paymentStatus),
              ),
              _DetailRow(
                label: 'Источник оплаты',
                value: _paymentSourceLabel(purchase.paymentSource),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _paymentStatusLabel(int status) {
    switch (status) {
      case ServicePaymentStatus.paid:
        return 'Оплачено';
      case ServicePaymentStatus.debt:
        return 'Долг';
      default:
        return 'Не требуется';
    }
  }

  String _paymentSourceLabel(int? source) =>
      payment_sources.paymentSourceLabel(source);
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
