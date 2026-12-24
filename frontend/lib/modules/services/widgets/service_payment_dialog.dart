import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

import '../../../services/api/services_api.dart';
import '../utils/payment_source_options.dart';
import '../utils/purchase_ui.dart';

/// Регистрация оплаты покупки: способ выбирается в момент оплаты.
class ServicePaymentDialog extends StatefulWidget {
  const ServicePaymentDialog({super.key, required this.purchase});

  final ServicePurchase purchase;

  @override
  State<ServicePaymentDialog> createState() => _ServicePaymentDialogState();
}

class _ServicePaymentDialogState extends State<ServicePaymentDialog> {
  int _paymentSource = ServicePaymentSource.cash;
  final TextEditingController _documentController = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _documentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ServicesApiService().registerPayment(
        widget.purchase.id,
        paymentSource: _paymentSource,
        documentNumber: _documentController.text.trim().isEmpty
            ? null
            : _documentController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Не удалось зарегистрировать оплату: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final purchase = widget.purchase;
    return AlertDialog(
      title: const Text('Фиксация оплаты'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                purchase.serviceName,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'К оплате: ${formatPurchaseMoney(purchase.finalPrice ?? 0)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                isExpanded: true,
                initialValue: _paymentSource,
                decoration: const InputDecoration(
                  labelText: 'Способ оплаты',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final option in manualPaymentSourceOptions)
                    DropdownMenuItem<int>(
                      value: option.value,
                      child: Text(option.label),
                    ),
                ],
                onChanged: _saving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _paymentSource = value);
                        }
                      },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _documentController,
                decoration: const InputDecoration(
                  labelText: 'Документ',
                  hintText: 'Номер чека, ПКО или ссылка на платёж',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'ФитСинтез не принимает деньги: фиксируется только факт оплаты '
                'и способ.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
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
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Зафиксировать'),
        ),
      ],
    );
  }
}
