import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../domain/usecases/get_chat_messages_usecase.dart';
import '../../domain/usecases/send_message_usecase.dart';
import '../../domain/usecases/edit_message_usecase.dart';
import '../../domain/usecases/mark_messages_as_read_usecase.dart';
import 'chat_room_event.dart';
import 'chat_room_state.dart';

class ChatRoomBloc extends Bloc<ChatRoomEvent, ChatRoomState> {
  final GetChatMessagesUseCase getChatMessagesUseCase;
  final SendMessageUseCase sendMessageUseCase;
  final EditMessageUseCase editMessageUseCase;
  final MarkMessagesAsReadUseCase markMessagesAsReadUseCase;
  
  StreamSubscription<List<ChatMessageEntity>>? _messagesSubscription;

  ChatRoomBloc({
    required this.getChatMessagesUseCase,
    required this.sendMessageUseCase,
    required this.editMessageUseCase,
    required this.markMessagesAsReadUseCase,
  }) : super(ChatRoomInitial()) {
    on<LoadChatMessagesEvent>(_onLoadMessages);
    on<SendChatMessageEvent>(_onSendMessage);
    on<EditChatMessageEvent>(_onEditMessage);
    on<SetReplyMessageEvent>(_onSetReply);
    on<ClearReplyMessageEvent>(_onClearReply);
    on<UpdateChatMessagesEvent>(_onUpdateMessages);
    on<SetEditingMessageEvent>(_onSetEditing);
    on<ClearEditingMessageEvent>(_onClearEditing);
  }

  @override
  Future<void> close() {
    _messagesSubscription?.cancel();
    return super.close();
  }

  Future<void> _onLoadMessages(
      LoadChatMessagesEvent event, Emitter<ChatRoomState> emit) async {
    emit(ChatRoomLoading());
    await emit.forEach<List<ChatMessageEntity>>(
      getChatMessagesUseCase(event.roomId),
      onData: (messages) {
        markMessagesAsReadUseCase(event.roomId, event.currentUserId).catchError((_) {});
        return ChatRoomLoaded(messages);
      },
      onError: (_, __) => const ChatRoomError('Terjadi kesalahan'),
    );
  }

  void _onUpdateMessages(
      UpdateChatMessagesEvent event, Emitter<ChatRoomState> emit) {
    emit(ChatRoomLoaded(event.messages));
  }

  Future<void> _onSendMessage(
      SendChatMessageEvent event, Emitter<ChatRoomState> emit) async {
    final currentState = state;
    if (currentState is! ChatRoomLoaded) return;
    emit(currentState.copyWith(isSending: true, clearReply: false));
    try {
      final newMessage = await sendMessageUseCase(
        roomId: event.roomId,
        senderId: event.senderId,
        message: event.message,
        replyToId: event.replyTo?.id,
        replyToMessage: event.replyTo?.message,
        replyToSenderId: event.replyTo?.senderId,
        attachmentUrl: event.attachmentUrl,
        attachmentType: event.attachmentType,
        attachmentName: event.attachmentName,
      );
      final updated = List.of(currentState.messages)..add(newMessage);
      emit(currentState.copyWith(messages: updated, isSending: false, clearReply: true, clearEditing: true));
    } catch (e) {
      emit(currentState.copyWith(isSending: false));
      SnackbarUtils.showError('Terjadi kesalahan');
    }
  }

  Future<void> _onEditMessage(
      EditChatMessageEvent event, Emitter<ChatRoomState> emit) async {
    final currentState = state;
    if (currentState is! ChatRoomLoaded) return;
    emit(currentState.copyWith(isSending: true));
    try {
      final edited = await editMessageUseCase(
        roomId: event.roomId,
        messageId: event.messageId,
        newMessage: event.newMessage,
      );
      final updated = currentState.messages.map((m) {
        return m.id == edited.id ? edited : m;
      }).toList();
      emit(currentState.copyWith(messages: updated, isSending: false, clearEditing: true));
    } catch (e) {
      emit(currentState.copyWith(isSending: false));
    }
  }

  void _onSetReply(SetReplyMessageEvent event, Emitter<ChatRoomState> emit) {
    final currentState = state;
    if (currentState is! ChatRoomLoaded) return;
    emit(currentState.copyWith(replyingTo: event.message, clearEditing: true));
  }

  void _onClearReply(ClearReplyMessageEvent event, Emitter<ChatRoomState> emit) {
    final currentState = state;
    if (currentState is! ChatRoomLoaded) return;
    emit(currentState.copyWith(clearReply: true));
  }

  void _onSetEditing(SetEditingMessageEvent event, Emitter<ChatRoomState> emit) {
    final currentState = state;
    if (currentState is! ChatRoomLoaded) return;
    emit(currentState.copyWith(editingMessage: event.message, clearReply: true));
  }

  void _onClearEditing(ClearEditingMessageEvent event, Emitter<ChatRoomState> emit) {
    final currentState = state;
    if (currentState is! ChatRoomLoaded) return;
    emit(currentState.copyWith(clearEditing: true));
  }
}
