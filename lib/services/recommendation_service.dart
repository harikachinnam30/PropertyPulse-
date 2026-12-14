import 'dart:math' as math;

import '../models/property_model.dart';

class PropertyRecommendation {
  final Property property;
  final double score;
  final List<String> reasons;

  const PropertyRecommendation({
    required this.property,
    required this.score,
    required this.reasons,
  });

  int get matchPercentage => (score * 100).round();
}

class RecommendationService {
  static String _normalize(String value) {
    return value.trim().toLowerCase();
  }

  static double _numericSimilarity(double a, double b) {
    if (!a.isFinite || !b.isFinite || a <= 0 || b <= 0) {
      return 0;
    }

    return math.min(a, b) / math.max(a, b);
  }

  static double _amenitySimilarity(List<String> first, List<String> second) {
    final a = first.map(_normalize).toSet();
    final b = second.map(_normalize).toSet();

    final union = a.union(b);

    if (union.isEmpty) return 0;

    return a.intersection(b).length / union.length;
  }

  static PropertyRecommendation calculate(
    Property reference,
    Property candidate,
  ) {
    final reasons = <String>[];

    final locationScore =
        reference.city.trim().isNotEmpty &&
            _normalize(reference.city) == _normalize(candidate.city)
        ? 1.0
        : 0.0;

    final typeScore = _normalize(reference.type) == _normalize(candidate.type)
        ? 1.0
        : 0.0;

    final priceScore = _numericSimilarity(reference.price, candidate.price);

    final areaScore = _numericSimilarity(reference.area, candidate.area);

    final bedroomScore =
        1.0 / (1 + (reference.bedrooms - candidate.bedrooms).abs());

    final amenityScore = _amenitySimilarity(
      reference.amenities,
      candidate.amenities,
    );

    final score =
        (locationScore * 0.25) +
        (priceScore * 0.25) +
        (typeScore * 0.15) +
        (areaScore * 0.15) +
        (bedroomScore * 0.10) +
        (amenityScore * 0.10);

    if (locationScore == 1) {
      reasons.add('Same city');
    }

    if (typeScore == 1) {
      reasons.add('Same property type');
    }

    if (priceScore >= 0.80) {
      reasons.add('Similar price range');
    }

    if (areaScore >= 0.80) {
      reasons.add('Similar property size');
    }

    if (bedroomScore == 1) {
      reasons.add('Same number of bedrooms');
    }

    if (amenityScore >= 0.50) {
      reasons.add('Similar amenities');
    }

    if (reasons.isEmpty) {
      reasons.add('Partial feature similarity');
    }

    return PropertyRecommendation(
      property: candidate,
      score: score.clamp(0.0, 1.0).toDouble(),
      reasons: reasons,
    );
  }

  static List<PropertyRecommendation> recommend({
    required Property reference,
    required List<Property> candidates,
    int limit = 5,
  }) {
    if (limit <= 0) return [];

    final recommendations = candidates
        .where(
          (property) =>
              property.id != reference.id &&
              property.status == 'published' &&
              property.price.isFinite &&
              property.price > 0 &&
              property.area.isFinite &&
              property.area > 0,
        )
        .map((property) => calculate(reference, property))
        .where((result) => result.score >= 0.35)
        .toList();

    recommendations.sort((a, b) {
      final comparison = b.score.compareTo(a.score);

      if (comparison != 0) return comparison;

      return a.property.id.compareTo(b.property.id);
    });

    return recommendations.take(limit).toList();
  }

  // Simple price-based baseline for evaluation.
  static List<Property> baseline({
    required Property reference,
    required List<Property> candidates,
    int limit = 5,
  }) {
    if (limit <= 0) return [];

    final results = candidates
        .where(
          (property) =>
              property.id != reference.id &&
              property.status == 'published' &&
              property.price.isFinite &&
              property.price > 0 &&
              property.area.isFinite &&
              property.area > 0,
        )
        .toList();

    results.sort((a, b) {
      final comparison = (a.price - reference.price).abs().compareTo(
        (b.price - reference.price).abs(),
      );

      if (comparison != 0) return comparison;

      return a.id.compareTo(b.id);
    });

    return results.take(limit).toList();
  }
}
