import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import 'firebase_options.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/auth_gate.dart';

import 'services/analytics_service.dart';
import 'services/remote_config_service.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final isAndroid =
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android;

  final supportsCrashlytics =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  if (supportsCrashlytics) {
    try {
      await FirebaseCrashlytics.instance
          .setCrashlyticsCollectionEnabled(true);

      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;

      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(
          error,
          stack,
          fatal: true,
        );
        return true;
      };
    } catch (e) {
      debugPrint('Crashlytics initialization failed: $e');
    }
  }

  try {
    await RemoteConfigService.initialize();
  } catch (e) {
    debugPrint('Remote Config initialization failed: $e');
  }

  runApp(const PropertyPulseApp());

  if (isAndroid) {
    unawaited(
      NotificationService.initialize().catchError(
        (Object error) {
          debugPrint('FCM initialization failed: $error');
        },
      ),
    );
  }
}

class PropertyPulseApp extends StatelessWidget {
  const PropertyPulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    final supportsAnalytics =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;

    return MaterialApp(
      title: 'PropertyPulse',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      navigatorObservers: [
        if (supportsAnalytics)
          AnalyticsService.observer,
      ],
      home: const AuthGate(),
    );
  }
}