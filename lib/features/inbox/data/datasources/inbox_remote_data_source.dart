import 'dart:io';
import 'package:buildmatch_mobile/core/utils/file_utils.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/error/exceptions.dart';
import '../models/consultation_room_model.dart';
import '../models/chat_message_model.dart';

abstract class InboxRemoteDataSource {
  Future<List<ConsultationRoomModel>> getConsultationRooms(String currentUserId);

  Future<List<ChatMessageModel>> getPagedChatMessages(
    String roomId, {
    required int limit,
    DateTime? beforeCursor,
  });

  Future<ChatMessageModel> sendMessage({
    required String roomId,
    required String senderId,
    required String message,
    String? replyToId,
    String? replyToMessage,
    String? replyToSenderId,
    String? attachmentUrl,
    String? attachmentType,
    String? attachmentName,
  });
  Future<ChatMessageModel> editMessage({
    required String roomId,
    required String messageId,
    required String newMessage,
  });
  Future<void> markMessagesAsRead(String roomId, String currentUserId);
  Stream<List<ChatMessageModel>> streamChatMessages(String roomId);
  Future<ConsultationRoomModel> getOrCreateRoom({
    required String clientId,
    required String professionalId,
    required String projectId,
  });
}

class InboxRemoteDataSourceImpl implements InboxRemoteDataSource {
  final SupabaseClient client;

  InboxRemoteDataSourceImpl({SupabaseClient? client})
      : client = client ?? Supabase.instance.client;

  Future<int> _getUserRoleId(String userId) async {
    try {
      final user = await client
          .from('users')
          .select('role_id')
          .eq('id', userId)
          .single();
      return user['role_id'] as int;
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<ConsultationRoomModel>> getConsultationRooms(String currentUserId) async {
    try {
      final roleId = await _getUserRoleId(currentUserId);
      final isClient = roleId == 2;
      final comparisonColumn = isClient ? 'client_id' : 'professional_id';

      final response = await client
          .from('consultation_rooms')
          .select('''
            *,
            project:projects(title),
            client:users!client_id(full_name, avatar_url),
            professional:users!professional_id(full_name, avatar_url),
            chat_messages:chat_messages(message, created_at, sender_id, is_read, metadata)
          ''')
          .eq(comparisonColumn, currentUserId)
          .order('updated_at', ascending: false);

      return (response as List).map((json) {
        final otherUser = isClient ? json['professional'] : json['client'];
        
        final messagesList = json['chat_messages'] as List? ?? [];
        String? lastMessage;
        DateTime? lastMessageTime;
        int unreadCount = 0;

        if (messagesList.isNotEmpty) {
          final sorted = List.from(messagesList);
          sorted.sort((a, b) {
            final aTimeStr = a['created_at'] as String?;
            final bTimeStr = b['created_at'] as String?;
            if (aTimeStr == null) return -1;
            if (bTimeStr == null) return 1;
            try {
              final aTime = DateTime.parse(aTimeStr);
              final bTime = DateTime.parse(bTimeStr);
              return aTime.compareTo(bTime);
            } catch (_) {
              return aTimeStr.compareTo(bTimeStr);
            }
          });
          final lastMsg = sorted.last;
          
          final msgText = lastMsg['message'] as String?;
          final metadata = lastMsg['metadata'] as Map<String, dynamic>?;
          final attachmentUrl = metadata?['attachment_url'] as String?;
          final attachmentType = metadata?['attachment_type'] as String?;

          if (msgText != null && msgText.trim().isNotEmpty) {
            lastMessage = msgText;
          } else if (attachmentUrl != null && attachmentUrl.isNotEmpty) {
            if (attachmentType == 'image') {
              lastMessage = '📷 Foto';
            } else {
              lastMessage = '📁 Dokumen';
            }
          } else {
            lastMessage = msgText;
          }

          if (lastMsg['created_at'] != null) {
            lastMessageTime = DateTime.parse(lastMsg['created_at'] as String);
          }
          unreadCount = messagesList.where((msg) {
            final senderId = msg['sender_id'] as String?;
            final isRead = msg['is_read'] as bool? ?? false;
            return senderId != currentUserId && !isRead;
          }).length;
        }
        
        return ConsultationRoomModel.fromJson({
          ...json,
          'project_title': json['project']?['title'],
          'other_user_name': otherUser?['full_name'],
          'other_user_avatar_url': otherUser?['avatar_url'],
          'last_message': lastMessage,
          'last_message_time': lastMessageTime?.toIso8601String(),
          'unread_count': unreadCount,
        });
      }).toList();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<List<ChatMessageModel>> getPagedChatMessages(
    String roomId, {
    required int limit,
    DateTime? beforeCursor,
  }) async {
    try {
      // Build filter chain before applying order+limit
      final baseQuery = client
          .from('chat_messages')
          .select()
          .eq('room_id', roomId);

      final filteredQuery = beforeCursor != null
          ? baseQuery.lt('created_at', beforeCursor.toUtc().toIso8601String())
          : baseQuery;

      final response = await filteredQuery
          .order('created_at', ascending: false)
          .limit(limit);

      final messages = (response as List)
          .map((json) => ChatMessageModel.fromJson(json))
          .toList();
      // reverse so they are ascending (oldest first)
      return messages.reversed.toList();
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Stream<List<ChatMessageModel>> streamChatMessages(String roomId) {
    return client
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: true)
        .map((list) => list.map((json) => ChatMessageModel.fromJson(json)).toList());
  }

  Future<String> _uploadAttachment(String localPath) async {
    final file = File(localPath);
    if (!await file.exists()) {
      return localPath;
    }

    final fileName = generateFormattedFileName(localPath);
    final storagePath = 'chat/$fileName';

    await client.storage.from('storage_public').upload(
      storagePath,
      file,
      fileOptions: const FileOptions(cacheControl: '3600', upsert: false),
    );

    return client.storage.from('storage_public').getPublicUrl(storagePath);
  }

  @override
  Future<ChatMessageModel> sendMessage({
    required String roomId,
    required String senderId,
    required String message,
    String? replyToId,
    String? replyToMessage,
    String? replyToSenderId,
    String? attachmentUrl,
    String? attachmentType,
    String? attachmentName,
  }) async {
    try {
      String? finalAttachmentUrl = attachmentUrl;
      if (attachmentUrl != null && attachmentUrl.isNotEmpty && !attachmentUrl.startsWith('http')) {
        finalAttachmentUrl = await _uploadAttachment(attachmentUrl);
      }

      final response = await client.from('chat_messages').insert({
        'room_id': roomId,
        'sender_id': senderId,
        'message': message,
        'is_read': false,
        'metadata': {
          'reply_to_id': replyToId,
          'reply_to_message': replyToMessage,
          'reply_to_sender_id': replyToSenderId,
          'attachment_url': finalAttachmentUrl,
          'attachment_type': attachmentType,
          'attachment_name': attachmentName,
        }
      }).select().single();
      
      // Update room's updated_at to bring it to top
      await client.from('consultation_rooms').update({
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', roomId);
      
      return ChatMessageModel.fromJson(response);
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<ChatMessageModel> editMessage({
    required String roomId,
    required String messageId,
    required String newMessage,
  }) async {
    try {
      final oldResponse = await client.from('chat_messages').select().eq('id', messageId).single();
      final oldMeta = oldResponse['metadata'] as Map<String, dynamic>? ?? {};
      
      final response = await client.from('chat_messages').update({
        'message': newMessage,
        'metadata': {
          ...oldMeta,
          'is_edited': true,
          'edited_at': DateTime.now().toUtc().toIso8601String(),
        }
      }).eq('id', messageId).select().single();
      
      return ChatMessageModel.fromJson(response);
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<void> markMessagesAsRead(String roomId, String currentUserId) async {
    try {
      await client
          .from('chat_messages')
          .update({'is_read': true})
          .eq('room_id', roomId)
          .neq('sender_id', currentUserId);
    } catch (e) {
      throw ServerException(e.toString());
    }
  }

  @override
  Future<ConsultationRoomModel> getOrCreateRoom({
    required String clientId,
    required String professionalId,
    required String projectId,
  }) async {
    try {
      // Periksa apakah room sudah ada
      final existing = await client
          .from('consultation_rooms')
          .select('''
            *,
            project:projects(title),
            client:users!client_id(full_name, avatar_url),
            professional:users!professional_id(full_name, avatar_url),
            chat_messages:chat_messages(message, created_at, sender_id, is_read)
          ''')
          .eq('client_id', clientId)
          .eq('professional_id', professionalId)
          .eq('project_id', projectId)
          .maybeSingle();

      if (existing != null) {
        // Return existing room
        final currentUser = client.auth.currentUser;
        final currentUserId = currentUser?.id ?? '';
        final roleId = await _getUserRoleId(currentUserId);
        final isClient = roleId == 2;
        final otherUser = isClient ? existing['professional'] : existing['client'];

        final messagesList = existing['chat_messages'] as List? ?? [];
        String? lastMessage;
        DateTime? lastMessageTime;
        int unreadCount = 0;

        if (messagesList.isNotEmpty) {
          final sorted = List.from(messagesList);
          sorted.sort((a, b) {
            final aTimeStr = a['created_at'] as String?;
            final bTimeStr = b['created_at'] as String?;
            if (aTimeStr == null || bTimeStr == null) return 0;
            return aTimeStr.compareTo(bTimeStr);
          });
          final lastMsg = sorted.last;
          lastMessage = lastMsg['message'] as String?;
          if (lastMsg['created_at'] != null) {
            lastMessageTime = DateTime.parse(lastMsg['created_at'] as String);
          }
          unreadCount = messagesList.where((msg) {
            final senderId = msg['sender_id'] as String?;
            final isRead = msg['is_read'] as bool? ?? false;
            return senderId != currentUserId && !isRead;
          }).length;
        }

        return ConsultationRoomModel.fromJson({
          ...existing,
          'project_title': existing['project']?['title'],
          'other_user_name': otherUser?['full_name'],
          'other_user_avatar_url': otherUser?['avatar_url'],
          'last_message': lastMessage,
          'last_message_time': lastMessageTime?.toIso8601String(),
          'unread_count': unreadCount,
        });
      }

      // Buat room baru
      final newRoom = await client.from('consultation_rooms').insert({
        'client_id': clientId,
        'professional_id': professionalId,
        'project_id': projectId,
        'status': 'active',
      }).select('''
        *,
        project:projects(title),
        client:users!client_id(full_name, avatar_url),
        professional:users!professional_id(full_name, avatar_url)
      ''').single();

      final currentUser = client.auth.currentUser;
      final currentUserId = currentUser?.id ?? '';
      final roleId = await _getUserRoleId(currentUserId);
      final isClient = roleId == 2;
      final otherUser = isClient ? newRoom['professional'] : newRoom['client'];

      return ConsultationRoomModel.fromJson({
        ...newRoom,
        'project_title': newRoom['project']?['title'],
        'other_user_name': otherUser?['full_name'],
        'other_user_avatar_url': otherUser?['avatar_url'],
      });
    } catch (e) {
      throw ServerException(e.toString());
    }
  }
}
