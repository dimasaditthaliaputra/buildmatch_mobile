import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import '../../../../config/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../domain/entities/consultation_room_entity.dart';
import '../bloc/chat_room_bloc.dart';
import '../bloc/chat_room_event.dart';
import '../bloc/chat_room_state.dart';
import '../widgets/chat_bubble_widget.dart';
import '../widgets/chat_date_divider_widget.dart';
import '../widgets/chat_input_bar_widget.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/utils/navigation_helper.dart';

class RoomChatPage extends StatelessWidget {
  final String roomId;
  final ConsultationRoomEntity? room;

  const RoomChatPage({super.key, required this.roomId, this.room});

  @override
  Widget build(BuildContext context) {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id ?? '';
    return BlocProvider(
      create: (_) => sl<ChatRoomBloc>()
        ..add(LoadChatMessagesEvent(
            roomId: roomId, currentUserId: currentUserId)),
      child: _RoomChatBody(room: room, roomId: roomId),
    );
  }
}

class _RoomChatBody extends StatefulWidget {
  final ConsultationRoomEntity? room;
  final String roomId;
  const _RoomChatBody({this.room, required this.roomId});

  @override
  State<_RoomChatBody> createState() => _RoomChatBodyState();
}

class _RoomChatBodyState extends State<_RoomChatBody> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // Track whether we were at bottom before a new message arrived
  bool _isAtBottom = true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    // In reverse ListView, position 0.0 = bottom.
    _isAtBottom = _scrollController.position.pixels <=
        _scrollController.position.minScrollExtent + 80;

    // Trigger load-more when user reaches the top (= maxScrollExtent in reverse list)
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final bloc = context.read<ChatRoomBloc>();
      final state = bloc.state;
      if (state is ChatRoomLoaded && !state.isLoadingMore && state.hasMore) {
        bloc.add(LoadMoreMessagesEvent());
      }
    }
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        if (animated) {
          _scrollController.animateTo(
            0.0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        } else {
          _scrollController.jumpTo(0.0);
        }
      }
    });
  }

  void _onSend(BuildContext context) {
    final text = _messageController.text.trim();
    final blocState = context.read<ChatRoomBloc>().state;
    if (blocState is! ChatRoomLoaded) return;
    if (text.isEmpty) return;

    if (blocState.editingMessage != null) {
      context.read<ChatRoomBloc>().add(EditChatMessageEvent(
            roomId: widget.room?.id ?? widget.roomId,
            messageId: blocState.editingMessage!.id,
            newMessage: text,
          ));
    } else {
      final currentUserId = Supabase.instance.client.auth.currentUser?.id ?? '';
      context.read<ChatRoomBloc>().add(SendChatMessageEvent(
            roomId: widget.room?.id ?? widget.roomId,
            senderId: currentUserId,
            message: text,
            replyTo: blocState.replyingTo,
          ));
    }
    _messageController.clear();
    _scrollToBottom();
  }

  void _onReply(ChatRoomLoaded state, chatMsg) {
    context.read<ChatRoomBloc>().add(SetReplyMessageEvent(chatMsg));
  }

  void _onEdit(ChatRoomLoaded state, chatMsg) {
    _messageController.text = chatMsg.message;
    _messageController.selection = TextSelection.fromPosition(
        TextPosition(offset: _messageController.text.length));
    context.read<ChatRoomBloc>().add(SetEditingMessageEvent(chatMsg));
  }

  final ImagePicker _imagePicker = ImagePicker();

  Future<void> _pickFromCamera(BuildContext context) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (image != null) {
        if (!context.mounted) return;
        final currentUserId = Supabase.instance.client.auth.currentUser?.id ?? '';
        context.read<ChatRoomBloc>().add(SendChatMessageEvent(
              roomId: widget.room?.id ?? widget.roomId,
              senderId: currentUserId,
              message: '',
              attachmentType: 'image',
              attachmentName: image.name,
              attachmentUrl: image.path,
            ));
        _scrollToBottom();
      }
    } catch (_) {
      SnackbarUtils.showError('Terjadi kesalahan');
    }
  }

  Future<void> _pickMediaFromStorage(BuildContext context) async {
    try {
      final FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.media,
        allowMultiple: true,
      );
      if (result != null && result.files.isNotEmpty) {
        if (!context.mounted) return;
        final currentUserId = Supabase.instance.client.auth.currentUser?.id ?? '';
        for (final file in result.files) {
          final ext = file.extension?.toLowerCase() ?? '';
          final isImage =
              ['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic'].contains(ext);
          context.read<ChatRoomBloc>().add(SendChatMessageEvent(
                roomId: widget.room?.id ?? widget.roomId,
                senderId: currentUserId,
                message: '',
                attachmentType: isImage ? 'image' : 'video',
                attachmentName: file.name,
                attachmentUrl: file.path,
              ));
        }
        _scrollToBottom();
      }
    } catch (_) {
      SnackbarUtils.showError('Terjadi kesalahan');
    }
  }

  Future<void> _pickDocumentFromStorage(BuildContext context) async {
    try {
      final FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.any,
        allowMultiple: true,
      );
      if (result != null && result.files.isNotEmpty) {
        if (!context.mounted) return;
        final currentUserId = Supabase.instance.client.auth.currentUser?.id ?? '';
        for (final file in result.files) {
          context.read<ChatRoomBloc>().add(SendChatMessageEvent(
                roomId: widget.room?.id ?? widget.roomId,
                senderId: currentUserId,
                message: '',
                attachmentType: 'document',
                attachmentName: file.name,
                attachmentUrl: file.path,
              ));
        }
        _scrollToBottom();
      }
    } catch (_) {
      SnackbarUtils.showError('Terjadi kesalahan');
    }
  }

  void _showAttachmentSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lampirkan File',
                style: AppTextStyles.heading3
                    .copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _attachmentOption(
                    Icons.camera_alt_rounded, 'Kamera', AppColors.primary, () {
                  context.pop();
                  _pickFromCamera(context);
                }),
                _attachmentOption(
                    Icons.image_rounded, 'Galeri Media', AppColors.primaryBlue,
                    () {
                  context.pop();
                  _pickMediaFromStorage(context);
                }),
                _attachmentOption(Icons.insert_drive_file_rounded, 'Dokumen',
                    AppColors.primaryGreen, () {
                  context.pop();
                  _pickDocumentFromStorage(context);
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _attachmentOption(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label,
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
      body: SafeArea(
        top: false,
        child: BlocConsumer<ChatRoomBloc, ChatRoomState>(
        listenWhen: (prev, curr) {
          // Only scroll when a new message is added and we were at bottom
          if (prev is ChatRoomLoaded && curr is ChatRoomLoaded) {
            return curr.messages.length > prev.messages.length && _isAtBottom;
          }
          return false;
        },
        listener: (context, state) {
          if (state is ChatRoomLoaded) _scrollToBottom();
        },
        buildWhen: (prev, curr) {
          // Skip rebuild for read-only state changes (isRealtimeConnected flip)
          if (prev is ChatRoomLoaded && curr is ChatRoomLoaded) {
            // Allow rebuild for isLoadingMore, new messages, isSending, etc.
            if (prev.messages.length != curr.messages.length) return true;
            if (prev.isSending != curr.isSending) return true;
            if (prev.uploadProgress != curr.uploadProgress) return true;
            if (prev.isLoadingMore != curr.isLoadingMore) return true;
            if (prev.replyingTo != curr.replyingTo) return true;
            if (prev.editingMessage != curr.editingMessage) return true;
            if (prev.hasMore != curr.hasMore) return true;
            // Skip if only isRealtimeConnected changed
            return false;
          }
          return true;
        },
        builder: (context, state) {
          if (state is ChatRoomLoading) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.primary));
          }
          if (state is ChatRoomError) {
            return Center(
                child: Text('Gagal memuat pesan',
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppColors.textSecondaryDark)));
          }
          if (state is ChatRoomLoaded) {
            final currentUserId =
                Supabase.instance.client.auth.currentUser?.id ?? '';
            return Column(
              children: [
                Expanded(
                  child: _buildMessageList(
                    state,
                    currentUserId: currentUserId,
                  ),
                ),
                if (state.uploadProgress != null &&
                    state.uploadProgress!.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 16),
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.2)),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Text(
                            state.uploadProgress!,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ChatInputBarWidget(
                  controller: _messageController,
                  currentUserId: currentUserId,
                  onSend: () => _onSend(context),
                  onAttachmentTap: () => _showAttachmentSheet(context),
                  isSending: state.isSending,
                  replyingTo: state.replyingTo,
                  editingMessage: state.editingMessage,
                  onCancelReply: () =>
                      context.read<ChatRoomBloc>().add(ClearReplyMessageEvent()),
                  onCancelEdit: () {
                    _messageController.clear();
                    context
                        .read<ChatRoomBloc>()
                        .add(ClearEditingMessageEvent());
                  },
                ),
              ],
            );
          }
          return const SizedBox();
        },
      ),
    ),);
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surface,
      elevation: 0,
      leadingWidth: 40,
      leading: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              size: 20, color: AppColors.textPrimary),
          onPressed: () => NavigationHelper.openInboxTab(context),
        ),
      ),
      title: Column(
        children: [
          Text(
            widget.room?.otherUserName ?? 'Konsultasi',
            style: AppTextStyles.bodyLarge.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          if (widget.room?.projectTitle != null)
            Text(
              widget.room!.projectTitle!,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              image: widget.room?.otherUserAvatarUrl != null
                  ? DecorationImage(
                      image: NetworkImage(widget.room!.otherUserAvatarUrl!),
                      fit: BoxFit.cover)
                  : null,
            ),
            child: widget.room?.otherUserAvatarUrl == null
                ? const Icon(Icons.person, color: Colors.white, size: 20)
                : null,
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(color: AppColors.border, height: 1),
      ),
    );
  }

  Widget _buildMessageList(
    ChatRoomLoaded state, {
    required String currentUserId,
  }) {
    final messages = state.messages;
    if (messages.isEmpty && !state.isLoadingMore) {
      return _buildEmptyChatState();
    }

    // Reversed list: index 0 = newest, index last = oldest
    final reversedMessages = messages.reversed.toList();

    return ListView.builder(
      reverse: true,
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      itemCount: reversedMessages.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        // Loading indicator at the very top (end of reversed list)
        if (index == reversedMessages.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppColors.primary),
              ),
            ),
          );
        }

        final message = reversedMessages[index];
        final isNewest = index == 0;

        // Date divider logic (in reversed list, older messages come after)
        bool showDivider = false;
        String dividerLabel = '';
        if (index == reversedMessages.length - 1) {
          showDivider = true;
          dividerLabel = _buildDateLabel(message.createdAt);
        } else {
          final olderMsg = reversedMessages[index + 1];
          if (!_isSameDay(olderMsg.createdAt, message.createdAt)) {
            showDivider = true;
            dividerLabel = _buildDateLabel(message.createdAt);
          }
        }

        return Column(
          children: [
            if (showDivider) ChatDateDividerWidget(label: dividerLabel),
            ChatBubbleWidget(
              key: ValueKey(message.id),
              message: message,
              currentUserId: currentUserId,
              showTimestamp:
                  isNewest || _isLastInSequence(reversedMessages, index),
              senderName: widget.room?.otherUserName,
              onReply: () => _onReply(state, message),
              onEdit: () => _onEdit(state, message),
            ),
          ],
        );
      },
    );
  }

  bool _isLastInSequence(List messages, int index) {
    if (index == 0) return true;
    return messages[index].senderId != messages[index - 1].senderId;
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _buildDateLabel(DateTime date) {
    final now = DateTime.now();
    if (_isSameDay(date, now)) return 'Hari ini · ${DateFormatter.formatDate(date)}';
    final yesterday = now.subtract(const Duration(days: 1));
    if (_isSameDay(date, yesterday)) {
      return 'Kemarin · ${DateFormatter.formatDate(date)}';
    }
    return DateFormatter.formatDate(date);
  }

  Widget _buildEmptyChatState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.waving_hand_rounded,
                size: 56, color: AppColors.primary),
            const SizedBox(height: 16),
            Text('Mulailah percakapan!',
                style: AppTextStyles.heading3.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            Text('Kirim pesan pertama Anda untuk memulai konsultasi',
                style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondaryDark, height: 1.4),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
