import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class PushNotificationService {
  PushNotificationService._();

  static Future<void> initialize() async {
    final appId = dotenv.env['ONESIGNAL_APP_ID'];
    if (appId == null || appId.isEmpty) {
      print('Warning: ONESIGNAL_APP_ID is not configured in .env. Push notifications will not work.');
      return;
    }

    OneSignal.initialize(appId);

    OneSignal.Notifications.requestPermission(true);

    OneSignal.Notifications.addClickListener((event) {
      final data = event.notification.additionalData;
      print('Notification tapped: $data');
    });

    OneSignal.Notifications.addForegroundWillDisplayListener((event) {
      event.preventDefault();
      event.notification.display();
    });
  }

  static Future<void> setUserId(String userId) async {
    await OneSignal.login(userId);
  }

  static Future<void> removeUserId() async {
    await OneSignal.logout();
  }
}
