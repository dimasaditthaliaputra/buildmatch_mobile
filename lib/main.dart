import 'package:flutter/material.dart';
import 'services/supabase_service.dart';
// import 'services/push_notification_service.dart';
import 'config/injection_container.dart' as di;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'app.dart';
import 'core/utils/attachment_cache_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id', null);

  await dotenv.load(fileName: ".env");

  await Hive.initFlutter();
  await Hive.openBox('chat_rooms');
  await Hive.openBox('chat_messages');

  await SupabaseService.initialize();

  // await PushNotificationService.initialize();

  await di.init();
  await AttachmentCacheManager.init();

  runApp(const App());
}