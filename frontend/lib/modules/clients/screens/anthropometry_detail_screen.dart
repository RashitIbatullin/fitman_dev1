import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../utils/center_time.dart';

class AnthropometryDetailScreen extends ConsumerWidget {
  final AnthropometryMeasurement measurement;

  const AnthropometryDetailScreen({super.key, required this.measurement});

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    return Scaffold(
      appBar: AppBar(
        title: Text(
            'Замер от ${DateFormat.yMMMd('ru').format(measurement.dateTime.toCenter())}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildDetailRow('Дата замера:',
                DateFormat.yMMMd('ru').add_jm().format(measurement.dateTime.toCenter())),
            _buildDetailRow('Вес:',
                '${measurement.weight.toStringAsFixed(1)} кг'),
            _buildDetailRow('Обхват плеч:',
                '${measurement.shouldersCirc.toString()} см'),
            _buildDetailRow('Обхват груди:',
                '${measurement.breastCirc.toString()} см'),
            _buildDetailRow('Обхват талии:',
                '${measurement.waistCirc.toString()} см'),
            _buildDetailRow('Обхват бедер:',
                '${measurement.hipsCirc.toString()} см'),
            if (measurement.fatPercentage != null)
              _buildDetailRow('Процент жира:',
                  '${measurement.fatPercentage!.toStringAsFixed(1)} %'),
            if (measurement.muscleMass != null)
              _buildDetailRow('Мышечная масса:',
                  '${measurement.muscleMass!.toStringAsFixed(1)} кг'),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16, color: Colors.grey)),
          Text(value,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
