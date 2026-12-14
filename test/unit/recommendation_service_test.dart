import 'package:flutter_test/flutter_test.dart';
import 'package:property_pulse/models/property_model.dart';
import 'package:property_pulse/services/recommendation_service.dart';

Property makeProperty({
  required String id,
  String city = 'Miami',
  String type = 'House',
  double price = 500000,
  double area = 2000,
  int bedrooms = 3,
  int bathrooms = 2,
  String status = 'published',
  List<String> amenities = const ['Parking', 'Pool'],
}) {
  return Property(
    id: id,
    sellerId: 'test-seller',
    title: 'Test property $id',
    description: 'Property for automated testing',
    city: city,
    address: 'Test address',
    type: type,
    price: price,
    area: area,
    bedrooms: bedrooms,
    bathrooms: bathrooms,
    amenities: amenities,
    imageUrls: const [],
    status: status,
  );
}

void main() {
  final reference = makeProperty(id: 'reference');

  group('Property recommendation tests', () {
    test('Identical property receives maximum score', () {
      final candidate = makeProperty(id: 'similar');

      final result = RecommendationService.calculate(reference, candidate);

      expect(result.score, closeTo(1.0, 0.0001));
    });

    test('Similar property ranks above unrelated property', () {
      final similar = makeProperty(id: 'similar', price: 510000, area: 2050);

      final unrelated = makeProperty(
        id: 'unrelated',
        city: 'Atlanta',
        type: 'Apartment',
        price: 100000,
        area: 500,
        bedrooms: 1,
        amenities: const [],
      );

      final first = RecommendationService.calculate(reference, similar);

      final second = RecommendationService.calculate(reference, unrelated);

      expect(first.score, greaterThan(second.score));
    });

    test('Reference property is excluded', () {
      final results = RecommendationService.recommend(
        reference: reference,
        candidates: [
          reference,
          makeProperty(id: 'candidate'),
        ],
      );

      expect(results.any((r) => r.property.id == reference.id), isFalse);
    });

    test('Archived and draft properties are excluded', () {
      final results = RecommendationService.recommend(
        reference: reference,
        candidates: [
          makeProperty(id: 'draft', status: 'draft'),
          makeProperty(id: 'archived', status: 'archived'),
          makeProperty(id: 'published'),
        ],
      );

      expect(results.length, 1);
      expect(results.first.property.id, 'published');
    });

    test('Invalid prices and areas are excluded', () {
      final results = RecommendationService.recommend(
        reference: reference,
        candidates: [
          makeProperty(id: 'zero-price', price: 0),
          makeProperty(id: 'negative-price', price: -100),
          makeProperty(id: 'zero-area', area: 0),
          makeProperty(id: 'valid'),
        ],
      );

      expect(results.length, 1);
      expect(results.first.property.id, 'valid');
    });

    test('Empty candidate list returns empty results', () {
      final results = RecommendationService.recommend(
        reference: reference,
        candidates: [],
      );

      expect(results, isEmpty);
    });

    test('Recommendation limit is respected', () {
      final candidates = List.generate(
        10,
        (i) => makeProperty(id: 'property-$i'),
      );

      final results = RecommendationService.recommend(
        reference: reference,
        candidates: candidates,
        limit: 3,
      );

      expect(results.length, 3);
    });

    test('Missing amenities do not produce invalid scores', () {
      final candidate = makeProperty(
        id: 'missing-amenities',
        amenities: const [],
      );

      final result = RecommendationService.calculate(reference, candidate);

      expect(result.score.isFinite, isTrue);
      expect(result.score, inInclusiveRange(0.0, 1.0));
    });

    test('Recommendations are sorted by descending score', () {
      final candidates = [
        makeProperty(id: 'a', price: 900000),
        makeProperty(id: 'b', price: 500000),
        makeProperty(id: 'c', price: 600000),
      ];

      final results = RecommendationService.recommend(
        reference: reference,
        candidates: candidates,
      );

      for (int i = 0; i < results.length - 1; i++) {
        expect(results[i].score, greaterThanOrEqualTo(results[i + 1].score));
      }
    });

    test('Recommendation provides understandable reasons', () {
      final result = RecommendationService.calculate(
        reference,
        makeProperty(id: 'explainable'),
      );

      expect(result.reasons, isNotEmpty);
    });
  });
}
