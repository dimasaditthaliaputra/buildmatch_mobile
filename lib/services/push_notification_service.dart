import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../core/utils/snackbar_utils.dart';

class PushNotificationService {
  PushNotificationService._();

  static bool _isInitialized = false;

  static bool get isInitialized => _isInitialized;

  static Future<void> initialize() async {
    final appId = dotenv.env['ONESIGNAL_APP_ID'];
    if (appId == null || appId.isEmpty) {
      print('Warning: ONESIGNAL_APP_ID is not configured in .env. Push notifications will not work.');
      return;
    }

    try {
      OneSignal.initialize(appId);

      OneSignal.Notifications.requestPermission(true);

      OneSignal.Notifications.addClickListener((event) {
        final data = event.notification.additionalData;
        print('Notification tapped: $data');
      });

      OneSignal.Notifications.addForegroundWillDisplayListener((event) {
        event.preventDefault();
        event.notification.display();

        final title = event.notification.title ?? 'Notifikasi Baru';
        final body = event.notification.body ?? '';
        SnackbarUtils.showNotification(title: title, message: body);
      });

      _isInitialized = true;
    } catch (e) {
      print('Error initializing OneSignal: $e');
    }
  }

  static Future<void> setUserId(String userId) async {
    if (!_isInitialized) {
      print('OneSignal not initialized. Skipping setUserId.');
      return;
    }
    try {
      await OneSignal.login(userId);
    } catch (e) {
      print('Error setting OneSignal userId: $e');
    }
  }

  static Future<void> removeUserId() async {
    if (!_isInitialized) {
      print('OneSignal not initialized. Skipping removeUserId.');
      return;
    }
    try {
      await OneSignal.logout();
    } catch (e) {
      print('Error removing OneSignal userId: $e');
    }
  }
}
