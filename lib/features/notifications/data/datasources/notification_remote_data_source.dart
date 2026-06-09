import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/notification_model.dart';

abstract class NotificationRemoteDataSource {
  /// Fetch sekali (non-realtime) untuk initial load
  Future<List<NotificationModel>> getNotifications();

  /// Stream realtime — emit setiap ada INSERT/UPDATE di tabel notifications
  Stream<List<NotificationModel>> streamNotifications();

  /// Tandai satu notifikasi sebagai sudah dibaca
  Future<void> markAsRead(String notificationId);

  /// Tandai semua notifikasi user sebagai sudah dibaca
  Future<void> markAllAsRead();

  /// Hitung jumlah notifikasi belum dibaca (non-chat)
  Future<int> getUnreadCount();

  /// Hitung jumlah pesan chat belum dibaca
  Future<int> getUnreadChatCount();
}

class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  final SupabaseClient _client = Supabase.instance.client;

  String get _currentUserId => _client.auth.currentUser?.id ?? '';

  @override
  Future<List<NotificationModel>> getNotifications() async {
    if (_currentUserId.isEmpty) return [];
    
    final response = await _client
        .from('notifications')
        .select()
        .eq('user_id', _currentUserId)
        .neq('category', 'chat')       // chat ditampilkan di Inbox
        .order('created_at', ascending: false)
        .limit(50);

    return (response as List)
        .map((json) => NotificationModel.fromJson(json))
        .toList();
  }

  @override
  Stream<List<NotificationModel>> streamNotifications() {
    if (_currentUserId.isEmpty) return const Stream.empty();

    return _client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', _currentUserId)
        .order('created_at', ascending: false)
        .map((data) => data
            .where((json) => json['category'] != 'chat')
            .map((json) => NotificationModel.fromJson(json))
            .toList());
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    if (_currentUserId.isEmpty) return;

    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notificationId)
        .eq('user_id', _currentUserId);
  }

  @override
  Future<void> markAllAsRead() async {
    if (_currentUserId.isEmpty) return;

    await _client
        .from('notifications')
        .update({'is_read': true})
        .eq('user_id', _currentUserId)
        .eq('is_read', false);
  }

  @override
  Future<int> getUnreadCount() async {
    if (_currentUserId.isEmpty) return 0;

    final response = await _client
        .from('notifications')
        .select('id')
        .eq('user_id', _currentUserId)
        .eq('is_read', false)
        .neq('category', 'chat');
    return (response as List).length;
  }

  @override
  Future<int> getUnreadChatCount() async {
    if (_currentUserId.isEmpty) return 0;

    // Ambil semua room milik user
    final rooms = await _client
        .from('consultation_rooms')
        .select('id')
        .or('client_id.eq.$_currentUserId,professional_id.eq.$_currentUserId');

    if (rooms.isEmpty) return 0;

    final roomIds = (rooms as List).map((r) => r['id'] as String).toList();

    // Hitung pesan belum dibaca di semua room user, kecuali pesan dari diri sendiri
    final messages = await _client
        .from('chat_messages')
        .select('id')
        .inFilter('room_id', roomIds)
        .neq('sender_id', _currentUserId)
        .eq('is_read', false);

    return (messages as List).length;
  }
}
