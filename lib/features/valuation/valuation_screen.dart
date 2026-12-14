import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/property_model.dart';
import '../../services/valuation_service.dart';
import '../../core/theme/app_theme.dart';

class ValuationScreen extends StatefulWidget {
  final Property property;

  const ValuationScreen({super.key, required this.property});

  @override
  State<ValuationScreen> createState() => _ValuationScreenState();
}

class _ValuationScreenState extends State<ValuationScreen> {
  final _service = ValuationService();

  final _currency = NumberFormat.currency(symbol: '\$', decimalDigits: 0);

  ValuationResult? _result;

  bool _loading = false;
  String? _error;

  Future<void> _predict({required bool sample}) async {
    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });

    try {
      final result = await _service.predict(
        city: sample ? 'Ames' : widget.property.city,
        area: sample ? 1800 : widget.property.area,
        bedrooms: sample ? 3 : widget.property.bedrooms,
        bathrooms: sample ? 2 : widget.property.bathrooms,
        historicalDemo: true,
      );

      if (!mounted) return;

      setState(() {
        _result = result;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString().replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final property = widget.property;

    return Scaffold(
      appBar: AppBar(title: const Text('AI Property Valuation')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.auto_awesome, color: Colors.white, size: 42),
                SizedBox(height: 16),
                Text(
                  'Intelligent Valuation',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Historical housing price estimation '
                  'using machine learning.',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    property.title,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('Location: ${property.city}'),
                  Text(
                    'Asking price: '
                    '${_currency.format(property.price)}',
                  ),
                  Text('Area: ${property.area} sq ft'),
                  Text('Bedrooms: ${property.bedrooms}'),
                  Text('Bathrooms: ${property.bathrooms}'),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'Research demonstration only. '
              'The model uses Ames, Iowa sales from '
              '2006–2010. It cannot estimate current '
              'market values or determine whether '
              'a current listing is overpriced.',
            ),
          ),

          const SizedBox(height: 20),

          FilledButton.icon(
            onPressed: _loading ? null : () => _predict(sample: false),
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('Evaluate historical scenario'),
          ),

          const SizedBox(height: 10),

          OutlinedButton.icon(
            onPressed: _loading ? null : () => _predict(sample: true),
            icon: const Icon(Icons.science_outlined),
            label: const Text('Try Ames sample property'),
          ),

          const SizedBox(height: 12),

          const Text(
            'Sample: Ames, Iowa — 1,800 sq ft '
            'above-ground living area, 3 above-ground '
            'bedrooms and 2 full bathrooms.',
          ),

          const SizedBox(height: 20),

          if (_loading) const Center(child: CircularProgressIndicator()),

          if (_error != null)
            Card(
              color: Colors.orange.shade50,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline),
                    const SizedBox(height: 8),
                    const Text(
                      'Valuation unavailable',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(_error!),
                  ],
                ),
              ),
            ),

          if (_result != null) _resultCard(_result!),

          const SizedBox(height: 20),

          const Text(
            'Model information',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.psychology),
                    title: Text('Random Forest'),
                    subtitle: Text('Selected using validation MAE'),
                  ),
                  ListTile(
                    leading: Icon(Icons.storage),
                    title: Text('1,460 historical sales'),
                    subtitle: Text('Ames Housing dataset'),
                  ),
                  ListTile(
                    leading: Icon(Icons.timeline),
                    title: Text('Chronological evaluation'),
                    subtitle: Text(
                      'Train: 2006–2008 | '
                      'Validation: 2009 | Test: 2010',
                    ),
                  ),
                  ListTile(
                    leading: Icon(Icons.security),
                    title: Text('Local inference'),
                    subtitle: Text('No external prediction API'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultCard(ValuationResult result) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Historical model estimate',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            Text(
              _currency.format(result.estimatedPrice),
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),

            const Text('Historical dollars, not current value'),

            const Divider(height: 32),

            const Text(
              'Estimated prediction interval',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Text(
              '${_currency.format(result.lowerBound)}'
              ' – '
              '${_currency.format(result.upperBound)}',
              style: const TextStyle(fontSize: 20),
            ),

            const SizedBox(height: 16),

            Text(
              'Held-out test MAE: '
              '${_currency.format(result.testMAE)}',
            ),

            const SizedBox(height: 8),

            Text(
              'Observed test coverage: '
              '${result.coverage.toStringAsFixed(2)}%',
            ),

            const SizedBox(height: 8),

            LinearProgressIndicator(
              value: result.coverage / 100,
              color: AppTheme.primary,
              backgroundColor: Colors.green.shade50,
            ),

            const SizedBox(height: 12),

            const Text(
              'Coverage describes historical test '
              'performance. It is not a guarantee '
              'for an individual property.',
            ),
          ],
        ),
      ),
    );
  }
}
