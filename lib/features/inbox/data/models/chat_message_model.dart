import '../../domain/entities/chat_message_entity.dart';

class ChatMessageModel extends ChatMessageEntity {
  const ChatMessageModel({
    required super.id,
    required super.roomId,
    required super.senderId,
    required super.message,
    super.metadata,
    required super.isRead,
    required super.createdAt,
    required super.updatedAt,
    super.replyToId,
    super.replyToMessage,
    super.replyToSenderId,
    super.isEdited,
    super.editedAt,
    super.attachmentUrl,
    super.attachmentType,
    super.attachmentName,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    final rawMetadata = json['metadata'];
    final Map<String, dynamic> metadataMap = rawMetadata is Map
        ? Map<String, dynamic>.from(rawMetadata)
        : {};
    return ChatMessageModel(
      id: json['id'] ?? '',
      roomId: json['room_id'] ?? '',
      senderId: json['sender_id'] ?? '',
      message: json['message'] ?? '',
      metadata: metadataMap,
      isRead: json['is_read'] ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),

      // Membaca dari kolom JSONB 'metadata'
      replyToId: metadataMap['reply_to_id'],
      replyToMessage: metadataMap['reply_to_message'],
      replyToSenderId: metadataMap['reply_to_sender_id'],
      isEdited: metadataMap['is_edited'] ?? false,
      editedAt: metadataMap['edited_at'] != null
          ? DateTime.parse(metadataMap['edited_at'])
          : null,
      attachmentUrl: metadataMap['attachment_url'],
      attachmentType: metadataMap['attachment_type'],
      attachmentName: metadataMap['attachment_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'room_id': roomId,
      'sender_id': senderId,
      'message': message,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      // Mengemas kolom-kolom tambahan ke dalam JSONB metadata
      'metadata': {
        'reply_to_id': replyToId,
        'reply_to_message': replyToMessage,
        'reply_to_sender_id': replyToSenderId,
        'is_edited': isEdited,
        'edited_at': editedAt?.toIso8601String(),
        'attachment_url': attachmentUrl,
        'attachment_type': attachmentType,
        'attachment_name': attachmentName,
      },
    };
  }

  factory ChatMessageModel.fromEntity(ChatMessageEntity entity) {
    return ChatMessageModel(
      id: entity.id,
      roomId: entity.roomId,
      senderId: entity.senderId,
      message: entity.message,
      metadata: entity.metadata,
      isRead: entity.isRead,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
      replyToId: entity.replyToId,
      replyToMessage: entity.replyToMessage,
      replyToSenderId: entity.replyToSenderId,
      isEdited: entity.isEdited,
      editedAt: entity.editedAt,
      attachmentUrl: entity.attachmentUrl,
      attachmentType: entity.attachmentType,
      attachmentName: entity.attachmentName,
    );
  }
}
