import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

class RemoteConfigService {
  static final FirebaseRemoteConfig _config =
      FirebaseRemoteConfig.instance;

  static Future<void> initialize() async {
    await _config.setDefaults({
      'enable_ai_valuation': true,
      'enable_recommendations': true,
      'maximum_comparison_properties': 3,
      'announcement': 'Welcome to PropertyPulse!',
    });

    await _config.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 1),
      ),
    );

    try {
      await _config.fetchAndActivate();
    } catch (e) {
      debugPrint('Remote Config using defaults: $e');
    }
  }

  static bool get valuationEnabled =>
      _config.getBool('enable_ai_valuation');

  static bool get recommendationsEnabled =>
      _config.getBool('enable_recommendations');

  static int get comparisonLimit =>
      _config
          .getInt('maximum_comparison_properties')
          .clamp(2, 3)
          .toInt();

  static String get announcement =>
      _config.getString('announcement');
}