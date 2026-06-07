import 'package:hive_flutter/hive_flutter.dart';
import '../models/consultation_room_model.dart';
import '../models/chat_message_model.dart';

const int kPageSize = 20;

abstract class InboxLocalDataSource {
  // --- Rooms ---
  Future<List<ConsultationRoomModel>> getConsultationRooms(String currentUserId);
  Future<void> saveConsultationRooms(String currentUserId, List<ConsultationRoomModel> rooms);

  // --- Messages (paged) ---
  /// Loads latest [limit] messages before [beforeCursor]. If null → most recent.
  Future<List<ChatMessageModel>> getPagedMessages(
    String roomId, {
    required int limit,
    DateTime? beforeCursor,
  });

  /// Upsert (insert or replace) a list of messages.
  Future<void> upsertMessages(String roomId, List<ChatMessageModel> messages);

  /// Upsert a single message (used after send / edit / realtime event).
  Future<void> upsertSingleMessage(String roomId, ChatMessageModel message);
}

class InboxLocalDataSourceImpl implements InboxLocalDataSource {
  static const _roomKey = 'rooms';
  final Box _roomBox = Hive.box('chat_rooms');
  final Box _messageBox = Hive.box('chat_messages');

  // ── Helpers ───────────────────────────────────────────────

  List<ChatMessageModel> _readAll(String roomId) {
    final data = _messageBox.get(roomId);
    if (data == null) return [];
    return (data as List)
        .map((e) => ChatMessageModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> _writeAll(String roomId, List<ChatMessageModel> messages) async {
    // Deduplicate by id, sort ascending by createdAt
    final map = <String, ChatMessageModel>{};
    for (final m in messages) {
      map[m.id] = m;
    }
    final sorted = map.values.toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    await _messageBox.put(roomId, sorted.map((e) => e.toJson()).toList());
  }

  // ── Rooms ─────────────────────────────────────────────────

  @override
  Future<List<ConsultationRoomModel>> getConsultationRooms(String currentUserId) async {
    final data = _roomBox.get('${_roomKey}_$currentUserId');
    if (data == null) return [];
    return (data as List)
        .map((e) => ConsultationRoomModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> saveConsultationRooms(
      String currentUserId, List<ConsultationRoomModel> rooms) async {
    await _roomBox.put('${_roomKey}_$currentUserId', rooms.map((e) => e.toJson()).toList());
  }

  // ── Messages ──────────────────────────────────────────────

  @override
  Future<List<ChatMessageModel>> getPagedMessages(
    String roomId, {
    required int limit,
    DateTime? beforeCursor,
  }) async {
    final all = _readAll(roomId); // sorted ascending
    List<ChatMessageModel> filtered;
    if (beforeCursor == null) {
      filtered = all;
    } else {
      filtered = all.where((m) => m.createdAt.isBefore(beforeCursor)).toList();
    }
    // Return last [limit] items (most recent in the filtered window)
    final startIdx = filtered.length > limit ? filtered.length - limit : 0;
    return filtered.sublist(startIdx);
  }

  @override
  Future<void> upsertMessages(String roomId, List<ChatMessageModel> messages) async {
    final existing = _readAll(roomId);
    await _writeAll(roomId, [...existing, ...messages]);
  }

  @override
  Future<void> upsertSingleMessage(String roomId, ChatMessageModel message) async {
    final existing = _readAll(roomId);
    await _writeAll(roomId, [...existing, message]);
  }
}
