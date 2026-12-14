import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    'Background notification received: ${message.messageId}',
  );
}

class NotificationService {
  static final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  static final ValueNotifier<String?> announcement =
      ValueNotifier<String?>(null);

  static Future<void> initialize() async {
    FirebaseMessaging.onBackgroundMessage(
      firebaseMessagingBackgroundHandler,
    );

    FirebaseMessaging.onMessage.listen((message) {
      announcement.value =
          message.notification?.title ??
          'PropertyPulse notification';
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      announcement.value =
          message.notification?.title ??
          'PropertyPulse notification';
    });

    final initialMessage =
        await _messaging.getInitialMessage();

    if (initialMessage != null) {
      announcement.value =
          initialMessage.notification?.title ??
          'PropertyPulse notification';
    }

    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    if (settings.authorizationStatus ==
            AuthorizationStatus.authorized ||
        settings.authorizationStatus ==
            AuthorizationStatus.provisional) {
      await _messaging.subscribeToTopic(
        'property_announcements',
      );

      debugPrint('FCM subscription successful');
    }
  }

  static Future<void> unsubscribe() async {
    await _messaging.unsubscribeFromTopic(
      'property_announcements',
    );
  }
}