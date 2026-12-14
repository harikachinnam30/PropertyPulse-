import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/property_model.dart';

class ComparisonScreen extends StatelessWidget {
  final List<Property> properties;

  const ComparisonScreen({super.key, required this.properties});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(symbol: '\$', decimalDigits: 0);

    DataRow row(String label, String Function(Property) value) {
      return DataRow(
        cells: [
          DataCell(
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          ...properties.map(
            (p) => DataCell(SizedBox(width: 125, child: Text(value(p)))),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Compare properties')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Make an informed decision',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Text('Compare property features side by side.'),
          const SizedBox(height: 20),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              dataRowMinHeight: 60,
              dataRowMaxHeight: 110,
              columns: [
                const DataColumn(label: Text('Feature')),
                ...properties.map(
                  (p) => DataColumn(
                    label: SizedBox(
                      width: 125,
                      child: Text(
                        p.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ],
              rows: [
                row('Price', (p) => currency.format(p.price)),
                row('City', (p) => p.city),
                row('Type', (p) => p.type),
                row('Bedrooms', (p) => '${p.bedrooms}'),
                row('Bathrooms', (p) => '${p.bathrooms}'),
                row('Area', (p) => '${p.area} sq ft'),
                row(
                  'Price / sq ft',
                  (p) => p.area > 0
                      ? currency.format(p.price / p.area)
                      : 'Unavailable',
                ),
                row(
                  'Amenities',
                  (p) => p.amenities.isEmpty
                      ? 'Not specified'
                      : p.amenities.join(', '),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
