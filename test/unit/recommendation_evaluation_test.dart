import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:property_pulse/models/property_model.dart';
import 'package:property_pulse/services/recommendation_service.dart';

Property makeProperty(
  String id, {
  String city = 'Miami',
  String type = 'House',
  double price = 500000,
  double area = 2000,
  int bedrooms = 3,
  List<String> amenities = const ['Parking', 'Pool'],
}) {
  return Property(
    id: id,
    sellerId: 'test-seller',
    title: id,
    description: 'Evaluation property',
    city: city,
    address: 'Test address',
    type: type,
    price: price,
    area: area,
    bedrooms: bedrooms,
    bathrooms: 2,
    amenities: amenities,
    imageUrls: const [],
    status: 'published',
  );
}

double precisionAtK(List<String> ranked, Set<String> relevant, int k) {
  return ranked.take(k).where(relevant.contains).length / k;
}

double ndcgAtK(List<String> ranked, Set<String> relevant, int k) {
  double dcg = 0;
  double ideal = 0;

  for (int i = 0; i < math.min(k, ranked.length); i++) {
    if (relevant.contains(ranked[i])) {
      dcg += 1 / (math.log(i + 2) / math.log(2));
    }
  }

  for (int i = 0; i < math.min(k, relevant.length); i++) {
    ideal += 1 / (math.log(i + 2) / math.log(2));
  }

  return ideal == 0 ? 0 : dcg / ideal;
}

void main() {
  test('Compare recommendation ranking with price baseline', () {
    final reference = makeProperty('reference');

    final candidates = [
      makeProperty('similar-1', price: 520000, area: 2100),
      makeProperty('similar-2', price: 480000, area: 1950),
      makeProperty('similar-3', price: 550000, area: 2200),
      makeProperty(
        'different-1',
        city: 'Atlanta',
        type: 'Apartment',
        price: 500000,
        area: 900,
        bedrooms: 1,
        amenities: const [],
      ),
      makeProperty(
        'different-2',
        city: 'Chicago',
        type: 'Condo',
        price: 501000,
        area: 1000,
        bedrooms: 1,
        amenities: const [],
      ),
      makeProperty(
        'different-3',
        city: 'Dallas',
        type: 'Apartment',
        price: 499000,
        area: 800,
        bedrooms: 1,
        amenities: const [],
      ),
    ];

    // Manually assigned relevance labels for this synthetic scenario.
    final relevant = {'similar-1', 'similar-2', 'similar-3'};

    final recommendations = RecommendationService.recommend(
      reference: reference,
      candidates: candidates,
      limit: 3,
    );

    final aiRanking = recommendations.map((item) => item.property.id).toList();

    // Baseline: rank by absolute price difference.
    final baseline = [...candidates];

    baseline.sort((a, b) {
      final first = (a.price - reference.price).abs();
      final second = (b.price - reference.price).abs();

      final comparison = first.compareTo(second);

      return comparison == 0 ? a.id.compareTo(b.id) : comparison;
    });

    final baselineRanking = baseline.take(3).map((item) => item.id).toList();

    final aiPrecision = precisionAtK(aiRanking, relevant, 3);

    final baselinePrecision = precisionAtK(baselineRanking, relevant, 3);

    final aiNdcg = ndcgAtK(aiRanking, relevant, 3);

    final baselineNdcg = ndcgAtK(baselineRanking, relevant, 3);

    // ignore: avoid_print
    print('''
========================================
PROPERTY PULSE RECOMMENDATION EVALUATION
========================================

Dataset: Synthetic evaluation scenario
Candidates: ${candidates.length}
Relevant properties: ${relevant.length}
Ranking cutoff: 3

AI ranking: $aiRanking
Baseline ranking: $baselineRanking

AI Precision@3: ${aiPrecision.toStringAsFixed(4)}
Baseline Precision@3: ${baselinePrecision.toStringAsFixed(4)}

AI NDCG@3: ${aiNdcg.toStringAsFixed(4)}
Baseline NDCG@3: ${baselineNdcg.toStringAsFixed(4)}

Precision improvement:
${((aiPrecision - baselinePrecision) * 100).toStringAsFixed(2)}
percentage points

========================================
''');

    expect(aiRanking.length, 3);
    expect(aiPrecision, inInclusiveRange(0.0, 1.0));
    expect(aiNdcg, inInclusiveRange(0.0, 1.0));
    expect(aiPrecision, greaterThan(baselinePrecision));
    expect(aiNdcg, greaterThan(baselineNdcg));
  });
}
