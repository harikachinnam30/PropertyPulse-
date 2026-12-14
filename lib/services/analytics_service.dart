import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  static final FirebaseAnalytics _analytics =
      FirebaseAnalytics.instance;

  static FirebaseAnalyticsObserver get observer =>
      FirebaseAnalyticsObserver(analytics: _analytics);

  static Future<void> login(String method) async {
    await _analytics.logLogin(loginMethod: method);
  }

  static Future<void> propertyViewed(String propertyId) async {
    await _analytics.logEvent(
      name: 'property_viewed',
      parameters: {
        'property_id': propertyId,
      },
    );
  }

  static Future<void> propertyPublished() async {
    await _analytics.logEvent(
      name: 'property_published',
    );
  }

  static Future<void> favoriteAdded() async {
    await _analytics.logEvent(
      name: 'favorite_added',
    );
  }

  static Future<void> bookingCompleted() async {
    await _analytics.logEvent(
      name: 'booking_completed',
    );
  }

  static Future<void> valuationRequested() async {
    await _analytics.logEvent(
      name: 'valuation_requested',
    );
  }

  static Future<void> searchPerformed() async {
    await _analytics.logEvent(
      name: 'property_search',
    );
  }
}