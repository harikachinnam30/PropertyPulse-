import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

class ValuationResult {
  final double estimatedPrice;
  final double lowerBound;
  final double upperBound;
  final double testMAE;
  final double coverage;
  final String modelName;

  const ValuationResult({
    required this.estimatedPrice,
    required this.lowerBound,
    required this.upperBound,
    required this.testMAE,
    required this.coverage,
    required this.modelName,
  });
}

class ValuationService {
  static Map<String, dynamic>? _model;

  Future<Map<String, dynamic>> _loadModel() async {
    if (_model != null) return _model!;

    final content = await rootBundle.loadString(
      'assets/models/valuation_model.json',
    );

    _model = jsonDecode(content) as Map<String, dynamic>;

    return _model!;
  }

  Future<ValuationResult> predict({
    required String city,
    required double area,
    required int bedrooms,
    required int bathrooms,
    required bool historicalDemo,
  }) async {
    if (!historicalDemo) {
      throw StateError(
        'Current market valuation is unavailable. '
        'This model supports historical research only.',
      );
    }

    final normalizedCity = city.trim().toLowerCase();

    if (normalizedCity != 'ames' &&
        normalizedCity != 'ames, iowa' &&
        normalizedCity != 'ames, ia') {
      throw StateError(
        'Unsupported location. The model was trained '
        'only on Ames, Iowa housing sales.',
      );
    }

    final model = await _loadModel();

    final inputs = <double>[area, bedrooms.toDouble(), bathrooms.toDouble()];

    final features = List<String>.from(model['features']);

    final bounds = model['feature_bounds'] as Map<String, dynamic>;

    for (int i = 0; i < inputs.length; i++) {
      final value = inputs[i];

      final range = bounds[features[i]] as Map<String, dynamic>;

      final minimum = (range['min'] as num).toDouble();

      final maximum = (range['max'] as num).toDouble();

      if (!value.isFinite || value < minimum || value > maximum) {
        throw StateError(
          '${features[i]} is outside the '
          'supported training range.',
        );
      }
    }

    double prediction = 0;

    final modelName = model['model_name'] as String;

    if (modelName == 'Linear Regression') {
      final coefficients = model['coefficients'] as List;

      prediction = (model['intercept'] as num).toDouble();

      for (int i = 0; i < inputs.length; i++) {
        prediction += (coefficients[i] as num).toDouble() * inputs[i];
      }
    } else if (modelName == 'Random Forest') {
      final trees = model['trees'] as List;

      if (trees.isEmpty) {
        throw StateError('Model contains no trees.');
      }

      double total = 0;

      for (final rawTree in trees) {
        final tree = rawTree as Map<String, dynamic>;

        total += _predictTree(tree, inputs);
      }

      prediction = total / trees.length;
    } else {
      throw StateError('Unsupported model format.');
    }

    if (!prediction.isFinite || prediction <= 0) {
      throw StateError('The model could not produce a valid estimate.');
    }

    final radius = (model['interval_radius'] as num).toDouble();

    return ValuationResult(
      estimatedPrice: prediction,
      lowerBound: math.max(0.0, prediction - radius),
      upperBound: prediction + radius,
      testMAE: (model['test_mae'] as num).toDouble(),
      coverage: (model['observed_test_coverage'] as num).toDouble(),
      modelName: modelName,
    );
  }

  double _predictTree(Map<String, dynamic> tree, List<double> inputs) {
    final left = tree['children_left'] as List;
    final right = tree['children_right'] as List;
    final features = tree['feature'] as List;
    final thresholds = tree['threshold'] as List;
    final values = tree['value'] as List;

    int node = 0;

    for (int step = 0; step < values.length; step++) {
      final leftNode = (left[node] as num).toInt();
      final rightNode = (right[node] as num).toInt();

      if (leftNode == -1 && rightNode == -1) {
        return (values[node] as num).toDouble();
      }

      final feature = (features[node] as num).toInt();

      final threshold = (thresholds[node] as num).toDouble();

      node = inputs[feature] <= threshold ? leftNode : rightNode;
    }

    throw StateError('Invalid decision tree.');
  }
}
