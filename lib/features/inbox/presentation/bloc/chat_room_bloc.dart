import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/utils/media_compression_helper.dart';
import '../../../../core/utils/file_utils.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../domain/usecases/get_chat_messages_usecase.dart';
import '../../domain/usecases/send_message_usecase.dart';
import '../../domain/usecases/edit_message_usecase.dart';
import '../../domain/usecases/mark_messages_as_read_usecase.dart';
import 'chat_room_event.dart';
import 'chat_room_state.dart';

const int _kPageSize = 20;
const Duration _kReconnectDelay = Duration(seconds: 5);

class ChatRoomBloc extends Bloc<ChatRoomEvent, ChatRoomState> {
  final GetChatMessagesUseCase getChatMessagesUseCase;
  final StreamChatMessagesUseCase streamChatMessagesUseCase;
  final SendMessageUseCase sendMessageUseCase;
  final EditMessageUseCase editMessageUseCase;
  final MarkMessagesAsReadUseCase markMessagesAsReadUseCase;

  StreamSubscription<List<ChatMessageEntity>>? _realtimeSubscription;
  Timer? _reconnectTimer;
  String? _currentRoomId;

  ChatRoomBloc({
    required this.getChatMessagesUseCase,
    required this.streamChatMessagesUseCase,
    required this.sendMessageUseCase,
    required this.editMessageUseCase,
    required this.markMessagesAsReadUseCase,
  }) : super(ChatRoomInitial()) {
    on<LoadChatMessagesEvent>(_onLoad);
    on<LoadMoreMessagesEvent>(_onLoadMore);
    on<UpdateChatMessagesEvent>(_onUpdate);
    on<RealtimeStatusChangedEvent>(_onRealtimeStatus);
    on<SendChatMessageEvent>(_onSend);
    on<EditChatMessageEvent>(_onEdit);
    on<SetReplyMessageEvent>(_onSetReply);
    on<ClearReplyMessageEvent>(_onClearReply);
    on<SetEditingMessageEvent>(_onSetEditing);
    on<ClearEditingMessageEvent>(_onClearEditing);
    on<UpdateUploadProgressEvent>((event, emit) {
      final current = state;
      if (current is ChatRoomLoaded) {
        emit(current.copyWith(
          uploadProgress: 'Mengupload... ${event.progress}%',
        ));
      }
    });
  }

  @override
  Future<void> close() async {
    _reconnectTimer?.cancel();
    await _realtimeSubscription?.cancel();
    return super.close();
  }

  // ── Load initial page (Offline-First) ────────────────────

  Future<void> _onLoad(
      LoadChatMessagesEvent event, Emitter<ChatRoomState> emit) async {
    _currentRoomId = event.roomId;

    // 1. Show loading only if no data at all
    if (state is ChatRoomInitial) emit(ChatRoomLoading());

    try {
      // 2. Load first page (returns local instantly, then fetches remote if empty)
      final initialMessages = await getChatMessagesUseCase(
        event.roomId,
        limit: _kPageSize,
      );

      // Determine if there might be more pages
      final hasMore = initialMessages.length >= _kPageSize;

      emit(ChatRoomLoaded(
        initialMessages,
        hasMore: hasMore,
        isRealtimeConnected: false,
      ));

      // 3. Mark as read (fire-and-forget)
      markMessagesAsReadUseCase(event.roomId, event.currentUserId).catchError((_) {});

      // 4. Connect realtime
      _connectRealtime(event.roomId, emit);
    } catch (e, stack) {
      debugPrint('Error loading chat room messages: $e\n$stack');
      emit(ChatRoomError("Gagal memuat pesan. Silahkan coba lagi"));
    }
  }

  // ── Lazy loading (Load older pages) ──────────────────────

  Future<void> _onLoadMore(
      LoadMoreMessagesEvent event, Emitter<ChatRoomState> emit) async {
    final current = state;
    if (current is! ChatRoomLoaded) return;
    if (current.isLoadingMore || !current.hasMore) return;

    emit(current.copyWith(isLoadingMore: true));

    try {
      final oldest = current.messages.isNotEmpty ? current.messages.first.createdAt : null;
      final older = await getChatMessagesUseCase(
        _currentRoomId!,
        limit: _kPageSize,
        beforeCursor: oldest,
      );

      final merged = _mergeMessages([...older, ...current.messages]);
      final hasMore = older.length >= _kPageSize;

      emit(current.copyWith(
        messages: merged,
        isLoadingMore: false,
        hasMore: hasMore,
      ));
    } catch (_) {
      emit(current.copyWith(isLoadingMore: false));
    }
  }

  // ── Realtime stream handler ───────────────────────────────

  void _connectRealtime(String roomId, Emitter<ChatRoomState> emit) {
    _realtimeSubscription?.cancel();
    _reconnectTimer?.cancel();

    _realtimeSubscription = streamChatMessagesUseCase(roomId).listen(
      (remoteMessages) {
        if (!isClosed) {
          add(RealtimeStatusChangedEvent(true));
          add(UpdateChatMessagesEvent(remoteMessages));
        }
      },
      onError: (_) {
        if (!isClosed) {
          add(RealtimeStatusChangedEvent(false));
          // Schedule reconnect
          _reconnectTimer = Timer(_kReconnectDelay, () {
            if (!isClosed) _connectRealtime(roomId, emit);
          });
        }
      },
    );
  }

  // ── Realtime update (smart merge — only update changed messages) ──

  void _onUpdate(UpdateChatMessagesEvent event, Emitter<ChatRoomState> emit) {
    final current = state;
    if (current is! ChatRoomLoaded) return;

    // Filter to only include read-status changes and new messages
    // to avoid full-list rebuild from is_read updates
    final currentMap = {for (final m in current.messages) m.id: m};
    bool changed = false;

    for (final incoming in event.messages) {
      final existing = currentMap[incoming.id];
      if (existing == null) {
        // New message
        currentMap[incoming.id] = incoming;
        changed = true;
      } else if (existing != incoming) {
        // Structural comparison to check if only isRead changed (or nothing meaningful)
        final contentMatches = existing.id == incoming.id &&
            existing.roomId == incoming.roomId &&
            existing.senderId == incoming.senderId &&
            existing.message == incoming.message &&
            existing.replyToId == incoming.replyToId &&
            existing.replyToMessage == incoming.replyToMessage &&
            existing.replyToSenderId == incoming.replyToSenderId &&
            existing.isEdited == incoming.isEdited &&
            existing.editedAt == incoming.editedAt &&
            existing.attachmentUrl == incoming.attachmentUrl &&
            existing.attachmentType == incoming.attachmentType &&
            existing.attachmentName == incoming.attachmentName;

        if (!contentMatches) {
          // Meaningful change (e.g. text edit)
          currentMap[incoming.id] = incoming;
          changed = true;
        } else if (!existing.isRead && incoming.isRead) {
          // Read receipt update (silent)
          currentMap[incoming.id] = incoming;
        }
      }
    }

    if (changed) {
      final merged = _mergeMessages(currentMap.values.toList());
      emit(current.copyWith(messages: merged));
    }
  }

  void _onRealtimeStatus(
      RealtimeStatusChangedEvent event, Emitter<ChatRoomState> emit) {
    final current = state;
    if (current is ChatRoomLoaded && current.isRealtimeConnected != event.isConnected) {
      emit(current.copyWith(isRealtimeConnected: event.isConnected));
    }
  }

  // ── Send ──────────────────────────────────────────────────

  Future<void> _onSend(
      SendChatMessageEvent event, Emitter<ChatRoomState> emit) async {
    final current = state;
    if (current is! ChatRoomLoaded) return;

    if (current.isSending) return;

    emit(current.copyWith(isSending: true, clearReply: false, uploadProgress: ''));

    String? finalAttachmentUrl = event.attachmentUrl;
    File? tempCompressedFile;

    try {
      final url = event.attachmentUrl;
      final type = event.attachmentType;

      if (url != null && url.isNotEmpty && !url.startsWith('http') && !kIsWeb) {
        final localFile = File(url);
        if (await localFile.exists()) {
          File fileToUpload = localFile;

          if (type == 'image') {
            emit(current.copyWith(
              isSending: true,
              uploadProgress: 'Mengoptimalkan gambar...',
            ));
            tempCompressedFile = await MediaCompressionHelper.compressImage(url);
            fileToUpload = tempCompressedFile;
          } else if (type == 'video') {
            emit(current.copyWith(
              isSending: true,
              uploadProgress: 'Mengoptimalkan video...',
            ));
            tempCompressedFile = await MediaCompressionHelper.compressVideo(url);
            fileToUpload = tempCompressedFile;
          }

          final bucketFileName = generateFormattedFileName(fileToUpload.path);
          final storagePath = 'chat/$bucketFileName';

          if (!isClosed) {
            emit((state as ChatRoomLoaded).copyWith(
              isSending: true,
              uploadProgress: 'Mengupload... 0%',
            ));
          }

          final finalUploadedUrl = await MediaCompressionHelper.uploadWithProgress(
            bucket: 'storage_public',
            path: storagePath,
            file: fileToUpload,
            onProgress: (percent) {
              if (!isClosed) {
                add(UpdateUploadProgressEvent(percent.toInt()));
              }
            },
          );

          finalAttachmentUrl = finalUploadedUrl;
        }
      }

      final newMsg = await sendMessageUseCase(
        roomId: event.roomId,
        senderId: event.senderId,
        message: event.message,
        replyToId: event.replyTo?.id,
        replyToMessage: event.replyTo?.message,
        replyToSenderId: event.replyTo?.senderId,
        attachmentUrl: finalAttachmentUrl,
        attachmentType: event.attachmentType,
        attachmentName: event.attachmentName,
      );

      final latestState = state;
      if (latestState is ChatRoomLoaded) {
        final merged = _mergeMessages([...latestState.messages, newMsg]);
        emit(latestState.copyWith(
          messages: merged,
          isSending: false,
          clearReply: true,
          clearEditing: true,
          clearProgress: true,
        ));
      }
    } catch (e) {
      debugPrint('Error sending message/media: $e');
      final latestState = state;
      if (latestState is ChatRoomLoaded) {
        emit(latestState.copyWith(isSending: false, clearProgress: true));
      }
      SnackbarUtils.showError('Gagal mengirim pesan');
    } finally {
      if (tempCompressedFile != null && tempCompressedFile.path != event.attachmentUrl) {
        try {
          await tempCompressedFile.delete();
        } catch (_) {}
      }
      if (event.attachmentType == 'video') {
        await MediaCompressionHelper.cleanVideoCache();
      }
    }
  }

  // ── Edit ──────────────────────────────────────────────────

  Future<void> _onEdit(
      EditChatMessageEvent event, Emitter<ChatRoomState> emit) async {
    final current = state;
    if (current is! ChatRoomLoaded) return;

    emit(current.copyWith(isSending: true));

    try {
      final edited = await editMessageUseCase(
        roomId: event.roomId,
        messageId: event.messageId,
        newMessage: event.newMessage,
      );

      final latestState = state;
      if (latestState is ChatRoomLoaded) {
        final updated = latestState.messages
            .map((m) => m.id == edited.id ? edited : m)
            .toList();
        emit(latestState.copyWith(
            messages: updated, isSending: false, clearEditing: true));
      }
    } catch (_) {
      final latestState = state;
      if (latestState is ChatRoomLoaded) {
        emit(latestState.copyWith(isSending: false));
      }
      SnackbarUtils.showError('Terjadi kesalahan');
    }
  }

  // ── UI State Mutations ────────────────────────────────────

  void _onSetReply(SetReplyMessageEvent event, Emitter<ChatRoomState> emit) {
    final s = state;
    if (s is ChatRoomLoaded) emit(s.copyWith(replyingTo: event.message, clearEditing: true));
  }

  void _onClearReply(ClearReplyMessageEvent event, Emitter<ChatRoomState> emit) {
    final s = state;
    if (s is ChatRoomLoaded) emit(s.copyWith(clearReply: true));
  }

  void _onSetEditing(SetEditingMessageEvent event, Emitter<ChatRoomState> emit) {
    final s = state;
    if (s is ChatRoomLoaded) emit(s.copyWith(editingMessage: event.message, clearReply: true));
  }

  void _onClearEditing(ClearEditingMessageEvent event, Emitter<ChatRoomState> emit) {
    final s = state;
    if (s is ChatRoomLoaded) emit(s.copyWith(clearEditing: true));
  }

  // ── Helpers ───────────────────────────────────────────────

  /// Deduplicates by id and sorts ascending by createdAt.
  List<ChatMessageEntity> _mergeMessages(List<ChatMessageEntity> messages) {
    final map = <String, ChatMessageEntity>{};
    for (final m in messages) {
      map[m.id] = m;
    }
    return map.values.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }
}
