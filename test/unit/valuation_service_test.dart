import 'package:flutter_test/flutter_test.dart';
import 'package:property_pulse/services/valuation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ML Property Valuation Tests', () {
    test('Valid Ames property produces a positive estimate', () async {
      final result = await ValuationService().predict(
        city: 'Ames',
        area: 1800,
        bedrooms: 3,
        bathrooms: 2,
        historicalDemo: true,
      );

      expect(result.estimatedPrice, greaterThan(0));
      expect(result.estimatedPrice.isFinite, isTrue);
    });

    test('Prediction interval contains estimated price', () async {
      final result = await ValuationService().predict(
        city: 'Ames',
        area: 1800,
        bedrooms: 3,
        bathrooms: 2,
        historicalDemo: true,
      );

      expect(result.lowerBound, lessThanOrEqualTo(result.estimatedPrice));

      expect(result.upperBound, greaterThanOrEqualTo(result.estimatedPrice));
    });

    test('Lower prediction bound is non-negative', () async {
      final result = await ValuationService().predict(
        city: 'Ames',
        area: 1800,
        bedrooms: 3,
        bathrooms: 2,
        historicalDemo: true,
      );

      expect(result.lowerBound, greaterThanOrEqualTo(0));
    });

    test('Unsupported city is rejected', () async {
      await expectLater(
        ValuationService().predict(
          city: 'Miami',
          area: 1800,
          bedrooms: 3,
          bathrooms: 2,
          historicalDemo: true,
        ),
        throwsA(anything),
      );
    });

    test('Negative property area is rejected', () async {
      await expectLater(
        ValuationService().predict(
          city: 'Ames',
          area: -100,
          bedrooms: 3,
          bathrooms: 2,
          historicalDemo: true,
        ),
        throwsA(anything),
      );
    });

    test('Extreme property area is rejected', () async {
      await expectLater(
        ValuationService().predict(
          city: 'Ames',
          area: 1000000,
          bedrooms: 3,
          bathrooms: 2,
          historicalDemo: true,
        ),
        throwsA(anything),
      );
    });

    test('Negative bedroom count is rejected', () async {
      await expectLater(
        ValuationService().predict(
          city: 'Ames',
          area: 1800,
          bedrooms: -1,
          bathrooms: 2,
          historicalDemo: true,
        ),
        throwsA(anything),
      );
    });

    test('Non-finite area is rejected', () async {
      await expectLater(
        ValuationService().predict(
          city: 'Ames',
          area: double.nan,
          bedrooms: 3,
          bathrooms: 2,
          historicalDemo: true,
        ),
        throwsA(anything),
      );
    });

    test('Current market valuation is rejected', () async {
      await expectLater(
        ValuationService().predict(
          city: 'Ames',
          area: 1800,
          bedrooms: 3,
          bathrooms: 2,
          historicalDemo: false,
        ),
        throwsA(anything),
      );
    });

    test('Repeated predictions are deterministic', () async {
      final first = await ValuationService().predict(
        city: 'Ames',
        area: 1800,
        bedrooms: 3,
        bathrooms: 2,
        historicalDemo: true,
      );

      final second = await ValuationService().predict(
        city: 'Ames',
        area: 1800,
        bedrooms: 3,
        bathrooms: 2,
        historicalDemo: true,
      );

      expect(first.estimatedPrice, second.estimatedPrice);
    });
  });
}
