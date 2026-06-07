import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import '../../../../core/utils/snackbar_utils.dart';
import '../../../../core/utils/file_helper.dart' as file_helper;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/chat_message_entity.dart';
import 'full_screen_attachment_viewer.dart';
import '../../../../core/utils/attachment_cache_manager.dart';
import 'package:open_file_plus/open_file_plus.dart';

class ChatBubbleWidget extends StatelessWidget {
  final ChatMessageEntity message;
  final String currentUserId;
  final bool showTimestamp;
  final String? senderName; // name of the other person (for reply header)
  final VoidCallback? onReply;
  final VoidCallback? onEdit;

  const ChatBubbleWidget({
    super.key,
    required this.message,
    required this.currentUserId,
    this.showTimestamp = false,
    this.senderName,
    this.onReply,
    this.onEdit,
  });

  bool get _isMe => message.senderId == currentUserId;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () => _showActionMenu(context),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          mainAxisAlignment:
              _isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(child: _buildBubbleColumn(context)),
            if (_isMe) const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildBubbleColumn(BuildContext context) {
    return Column(
      crossAxisAlignment:
          _isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        _buildBubble(context),
        if (showTimestamp) _buildTimestampRow(),
      ],
    );
  }

  Widget _buildBubble(BuildContext context) {
    final bubbleRadius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(_isMe ? 18 : 4),
      bottomRight: Radius.circular(_isMe ? 4 : 18),
    );

    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.72,
      ),
      decoration: BoxDecoration(
        color: _isMe ? AppColors.primary : AppColors.surface,
        borderRadius: bubbleRadius,
        boxShadow: !_isMe
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Reply preview
          if (message.hasReply) _buildReplyPreview(),
          // Attachment
          if (message.hasAttachment) ...[
            _buildAttachment(context),
            AttachmentActionsWidget(
              message: message,
              isMe: _isMe,
            ),
          ],
          // Message text
          if (message.message.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(
                14,
                message.hasReply || message.hasAttachment ? 6 : 10,
                14,
                message.isEdited ? 4 : 10,
              ),
              child: Text(
                message.message,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: _isMe ? AppColors.textLight : AppColors.textPrimary,
                  height: 1.4,
                ),
              ),
            ),
          // Edited label
          if (message.isEdited)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Text(
                'diedit',
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 10,
                  color: _isMe
                      ? AppColors.textLight.withValues(alpha: 0.95)
                      : AppColors.textSecondaryDark,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReplyPreview() {
    final isMyReply = message.replyToSenderId == currentUserId;
    return Container(
      margin: const EdgeInsets.fromLTRB(6, 6, 6, 0),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: _isMe
            ? Colors.white.withValues(alpha: 0.18)
            : AppColors.background,
        borderRadius: BorderRadius.circular(10),
        border: Border(
          left: BorderSide(
            color: _isMe ? AppColors.primaryLight : AppColors.primary,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isMyReply ? 'Anda' : (senderName ?? 'Mitra'),
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.bold,
              color: AppColors.textLight,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            message.replyToMessage ?? '',
            style: AppTextStyles.bodySmall.copyWith(
              color: _isMe
                  ? AppColors.textLight.withValues(alpha: 0.75)
                  : AppColors.textSecondaryDark,
              fontSize: 12,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildAttachment(BuildContext context) {
    final type = message.attachmentType ?? '';
    if (type == 'image') {
      final url = message.attachmentUrl;
      final isValidNetwork = url != null && (url.startsWith('http://') || url.startsWith('https://'));
      return GestureDetector(
        onTap: () {
          if (url != null && isValidNetwork) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => FullScreenAttachmentViewer(
                  url: url,
                  title: message.attachmentName ?? 'Gambar',
                  type: 'image',
                ),
              ),
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(4.0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 180,
              width: double.infinity,
              color: AppColors.surfaceCream,
              child: isValidNetwork
                  ? CachedImageWidget(
                      url: url,
                      fit: BoxFit.cover,
                      placeholderBuilder: (ctx) => _attachmentPlaceholder(),
                    )
                  : _attachmentPlaceholder(),
            ),
          ),
        ),
      );
    }
    // Document / generic file
    final isVideo = type == 'video';
    final attachmentWidget = Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _isMe
            ? Colors.white.withValues(alpha: 0.15)
            : AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isVideo
                ? Icons.videocam_rounded
                : Icons.insert_drive_file_rounded,
            color: _isMe ? AppColors.textLight : AppColors.primary,
            size: 22,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              message.attachmentName ?? 'Lampiran',
              style: AppTextStyles.bodySmall.copyWith(
                color: _isMe ? AppColors.textLight : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );

    if (isVideo) {
      return GestureDetector(
        onTap: () {
          final url = message.attachmentUrl;
          if (url != null) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => FullScreenAttachmentViewer(
                  url: url,
                  title: message.attachmentName ?? 'Video',
                  type: 'video',
                ),
              ),
            );
          }
        },
        child: attachmentWidget,
      );
    }

    return attachmentWidget;
  }

  Widget _attachmentPlaceholder() {
    return Center(
      child: Icon(Icons.image_rounded, color: AppColors.primaryGrey, size: 48),
    );
  }

  Widget _buildTimestampRow() {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _formatTime(message.createdAt),
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 11,
              color: AppColors.textSecondaryDark,
            ),
          ),
          if (_isMe && message.isRead) ...[
            const SizedBox(width: 4),
            Text(
              '· Terlihat',
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 11,
                color: AppColors.textSecondaryDark,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showActionMenu(BuildContext context) {
    HapticFeedback.mediumImpact();
    final RenderBox renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        _isMe ? offset.dx : offset.dx + size.width,
        offset.dy,
        _isMe ? offset.dx + size.width : offset.dx,
        offset.dy + size.height,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      color: AppColors.surface,
      elevation: 8,
      items: [
        _buildMenuItem(
          value: 'reply',
          icon: Icons.reply_rounded,
          label: 'Balas',
          color: AppColors.textPrimary,
        ),
        _buildMenuItem(
          value: 'copy',
          icon: Icons.copy_rounded,
          label: 'Salin',
          color: AppColors.textPrimary,
        ),
        if (_isMe && message.canEdit)
          _buildMenuItem(
            value: 'edit',
            icon: Icons.edit_rounded,
            label: 'Edit',
            color: AppColors.primary,
          ),
      ],
    ).then((value) {
      if (value == null) return;
      switch (value) {
        case 'reply':
          onReply?.call();
          break;
        case 'copy':
          Clipboard.setData(ClipboardData(text: message.message));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Pesan disalin'),
              behavior: SnackBarBehavior.floating,
              backgroundColor: AppColors.textPrimary,
              duration: const Duration(seconds: 2),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
          );
          break;
        case 'edit':
          onEdit?.call();
          break;
      }
    });
  }

  PopupMenuItem<String> _buildMenuItem({
    required String value,
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return PopupMenuItem<String>(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Text(label,
              style: AppTextStyles.bodyMedium.copyWith(color: color)),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mnt lalu';
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

class AttachmentActionsWidget extends StatefulWidget {
  final ChatMessageEntity message;
  final bool isMe;

  const AttachmentActionsWidget({
    super.key,
    required this.message,
    required this.isMe,
  });

  @override
  State<AttachmentActionsWidget> createState() => _AttachmentActionsWidgetState();
}

class _AttachmentActionsWidgetState extends State<AttachmentActionsWidget> {
  bool _isViewing = false;
  bool _isSaving = false;

  void _showError(String message) {
    SnackbarUtils.showError(message);
  }

  String? _getStoragePath(String url) {
    final keyword = 'storage_public/';
    final index = url.indexOf(keyword);
    if (index != -1) {
      return url.substring(index + keyword.length);
    }
    return null;
  }

  Future<Uint8List> _downloadBytes(String url) async {
    final type = widget.message.attachmentType ?? 'file';
    final cached = await AttachmentCacheManager.getCachedFile(url, type);
    if (cached != null) {
      return await cached.readAsBytes();
    }

    Uint8List bytes;
    final path = _getStoragePath(url);
    if (path != null) {
      try {
        final fetched = await Supabase.instance.client.storage
            .from('storage_public')
            .download(path);
        bytes = fetched;
      } catch (_) {
        final response = await http.get(Uri.parse(url));
        if (response.statusCode != 200) {
          throw Exception('Gagal mengunduh data berkas');
        }
        bytes = response.bodyBytes;
      }
    } else {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Gagal mengunduh data berkas');
      }
      bytes = response.bodyBytes;
    }

    // Save to cache asynchronously in background
    AttachmentCacheManager.saveToCache(url, type, bytes).catchError((e) {
      debugPrint('Background caching failed: $e');
      return File('');
    });

    return bytes;
  }

  void _showTextPreviewDialog(String filename, String text) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        title: Row(
          children: [
            const Icon(Icons.description_outlined, color: AppColors.primary, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                filename,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        content: Container(
          width: double.maxFinite,
          constraints: const BoxConstraints(maxHeight: 400),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.surfaceCream, width: 1),
          ),
          child: SingleChildScrollView(
            child: Text(
              text,
              style: AppTextStyles.bodyMedium.copyWith(
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Tutup',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showWebPdfPreviewDialog(String filename, String viewId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        title: Row(
          children: [
            const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                filename,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.8,
          height: MediaQuery.of(context).size.height * 0.7,
          child: HtmlElementView(viewType: viewId),
        ),
      ),
    );
  }

  void _showNativePdfPreviewDialog(String filename, String signedUrl) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        title: Row(
          children: [
            const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                filename,
                style: AppTextStyles.bodyLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: AppColors.textSecondary),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceCream,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.picture_as_pdf_rounded,
                size: 48,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Pratinjau Dokumen PDF Terbuka',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Silakan ketuk tombol di bawah untuk membaca dokumen ini menggunakan penampil in-app perangkat Anda.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondaryDark,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Batal',
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondaryDark,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () async {
              Navigator.of(context).pop();
              try {
                final uri = Uri.parse(signedUrl);
                await launchUrl(
                  uri,
                  mode: LaunchMode.inAppBrowserView,
                );
              } catch (e) {
                debugPrint('Gagal membuka penampil in-app: $e');
                _showError('Gagal membuka penampil in-app');
              }
            },
            child: Text(
              'Buka Dokumen',
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handlePreview() async {
    if (_isViewing || _isSaving) return;

    final url = widget.message.attachmentUrl;
    final name = widget.message.attachmentName ?? 'File';

    if (url == null || url.isEmpty) {
      _showError('Tautan berkas tidak valid.');
      return;
    }

    setState(() {
      _isViewing = true;
    });

    try {
      final type = widget.message.attachmentType ?? 'file';

      if (!kIsWeb) {
        // Try opening with open_file_plus directly from cache if it exists
        final cachedFile = await AttachmentCacheManager.getCachedFile(url, type);
        if (cachedFile != null) {
          final result = await OpenFile.open(cachedFile.path);
          if (result.type == ResultType.done) {
            return;
          }
        }
      }

      final bytes = await _downloadBytes(url);

      final lowercaseName = name.toLowerCase();
      final isImage = lowercaseName.endsWith('.jpg') ||
                      lowercaseName.endsWith('.jpeg') ||
                      lowercaseName.endsWith('.png') ||
                      lowercaseName.endsWith('.webp') ||
                      lowercaseName.endsWith('.gif') ||
                      lowercaseName.endsWith('.heic') ||
                      lowercaseName.endsWith('.heif');
      final isVideo = lowercaseName.endsWith('.mp4') ||
                      lowercaseName.endsWith('.mov') ||
                      lowercaseName.endsWith('.avi') ||
                      lowercaseName.endsWith('.mkv') ||
                      lowercaseName.endsWith('.3gp') ||
                      lowercaseName.endsWith('.webm');
      final isPdf = lowercaseName.endsWith('.pdf');
      final isTxt = lowercaseName.endsWith('.txt');

      if (!mounted) return;

      if (isImage) {
        if (kIsWeb) {
          final blobUrl = await file_helper.createBlobUrlWeb(bytes);
          if (!mounted) return;
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FullScreenAttachmentViewer(
                url: blobUrl,
                title: name,
                type: 'image',
              ),
            ),
          );
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FullScreenAttachmentViewer(
                url: url,
                title: name,
                type: 'image',
                bytes: bytes,
              ),
            ),
          );
        }
        return;
      }

      if (isVideo) {
        String playUrl = url;
        if (!kIsWeb) {
          final cachedFile = await AttachmentCacheManager.getCachedFile(url, type);
          if (cachedFile != null) {
            playUrl = cachedFile.path;
          }
        }
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FullScreenAttachmentViewer(
              url: playUrl,
              title: name,
              type: 'video',
            ),
          ),
        );
        return;
      }

      if (isTxt) {
        final text = utf8.decode(bytes, allowMalformed: true);
        _showTextPreviewDialog(name, text);
        return;
      }

      if (isPdf) {
        if (kIsWeb) {
          final viewId = 'pdf_preview_${DateTime.now().millisecondsSinceEpoch}';
          await file_helper.previewBlobWeb(bytes, name, viewId);
          if (!mounted) return;
          _showWebPdfPreviewDialog(name, viewId);
        } else {
          String viewUrl = url;
          final path = _getStoragePath(url);
          if (path != null) {
            try {
              final signedResponse = await Supabase.instance.client.storage
                  .from('storage_public')
                  .createSignedUrl(path, 60);
              viewUrl = signedResponse;
            } catch (_) {}
          }
          if (!mounted) return;
          _showNativePdfPreviewDialog(name, viewUrl);
        }
        return;
      }

      if (!kIsWeb) {
        final cachedFile = await AttachmentCacheManager.getCachedFile(url, type);
        if (cachedFile != null) {
          final result = await OpenFile.open(cachedFile.path);
          if (result.type == ResultType.done) {
            return;
          }
        }
      }

      _showError('Format file ini tidak mendukung pratinjau langsung. Silakan unduh file untuk melihat isinya.');
    } catch (e) {
      debugPrint('Gagal memuat pratinjau file: $e');
      _showError('Gagal memuat pratinjau file');
    } finally {
      if (mounted) {
        setState(() {
          _isViewing = false;
        });
      }
    }
  }

  Future<void> _handleDownload() async {
    if (_isViewing || _isSaving) return;

    final url = widget.message.attachmentUrl;
    final name = widget.message.attachmentName ?? 'File';

    if (url == null || url.isEmpty) {
      _showError('Tautan berkas tidak valid.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final bytes = await _downloadBytes(url);
      
      final uri = Uri.parse(url);
      final filename = uri.pathSegments.isNotEmpty ? uri.pathSegments.last : name;

      final savedPath = await file_helper.downloadBlob(bytes, filename);
      
      if (kIsWeb) {
        SnackbarUtils.showSuccess('File berhasil diunduh ke folder Downloads.');
      } else {
        SnackbarUtils.showSuccess('File berhasil disimpan!');
      }
    } catch (e) {
      debugPrint('Gagal mengunduh file: $e');
      _showError('Gagal mengunduh file');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color buttonColor = widget.isMe 
        ? Colors.white.withValues(alpha: 0.15) 
        : AppColors.background;
    final Color textColor = widget.isMe ? AppColors.textLight : AppColors.textPrimary;
    final Color iconColor = widget.isMe ? AppColors.textLight : AppColors.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isViewing || _isSaving ? null : _handlePreview,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  decoration: BoxDecoration(
                    color: buttonColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _isViewing
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: iconColor,
                              ),
                            )
                          : Icon(
                              Icons.visibility_outlined,
                              size: 16,
                              color: iconColor,
                            ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Lihat',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: _isViewing || _isSaving ? null : _handleDownload,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
                  decoration: BoxDecoration(
                    color: buttonColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _isSaving
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                color: iconColor,
                              ),
                            )
                          : Icon(
                              Icons.download_rounded,
                              size: 16,
                              color: iconColor,
                            ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Simpan',
                          style: AppTextStyles.labelSmall.copyWith(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class CachedImageWidget extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget Function(BuildContext) placeholderBuilder;

  const CachedImageWidget({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    required this.placeholderBuilder,
  });

  @override
  State<CachedImageWidget> createState() => _CachedImageWidgetState();
}

class _CachedImageWidgetState extends State<CachedImageWidget> {
  File? _cachedFile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(CachedImageWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    // 1. Try synchronous check first to prevent flashing of loading indicator
    final syncPath = AttachmentCacheManager.getCachedFilePathSync(widget.url, 'image');
    if (syncPath != null) {
      final syncFile = File(syncPath);
      if (syncFile.existsSync()) {
        if (mounted) {
          setState(() {
            _cachedFile = syncFile;
            _isLoading = false;
          });
        }
        return;
      }
    }

    // 2. Try async check
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    final file = await AttachmentCacheManager.getCachedFile(widget.url, 'image');
    if (file != null) {
      if (mounted) {
        setState(() {
          _cachedFile = file;
          _isLoading = false;
        });
      }
      return;
    }

    // 3. Cache miss: download and cache
    try {
      final downloadedFile = await AttachmentCacheManager.downloadAndCache(widget.url, 'image');
      if (mounted) {
        setState(() {
          _cachedFile = downloadedFile;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to download image for cache: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_cachedFile != null) {
      return Image.file(
        _cachedFile!,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        errorBuilder: (_, __, ___) => widget.placeholderBuilder(context),
      );
    }

    if (_isLoading) {
      return widget.placeholderBuilder(context);
    }

    return Image.network(
      widget.url,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      errorBuilder: (_, __, ___) => widget.placeholderBuilder(context),
    );
  }
}
