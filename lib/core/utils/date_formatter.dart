import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();
  static String formatDate(DateTime date) {
    return DateFormat('d MMMM yyyy', 'id').format(date);
  }

  static String formatDateTime(DateTime date) {
    return DateFormat('d MMMM yyyy, HH:mm', 'id').format(date);
  }
  
  static String timeAgo(DateTime date) {
    final now = DateTime.now().toUtc();
    final dateUtc = date.toUtc();
    final diff = now.difference(dateUtc);

    if (diff.inSeconds < 60) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit yang lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam yang lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari yang lalu';
    return formatDate(date.toLocal());
  }

  static String formatString(String? dateStr) {
    if (dateStr == null || dateStr.trim().isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('d MMMM yyyy', 'id').format(date);
    } catch (_) {
      return dateStr;
    }
  }
}
