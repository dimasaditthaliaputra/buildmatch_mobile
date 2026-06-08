import 'dart:io';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/attachment_cache_manager.dart';

class CachedAvatar extends StatefulWidget {
  final String? imageUrl;
  final double size;
  final double borderWidth;
  final Color? borderColor;
  final Color? backgroundColor;
  final Color? iconColor;

  const CachedAvatar({
    super.key,
    this.imageUrl,
    this.size = 44,
    this.borderWidth = 2,
    this.borderColor,
    this.backgroundColor,
    this.iconColor,
  });

  @override
  State<CachedAvatar> createState() => _CachedAvatarState();
}

class _CachedAvatarState extends State<CachedAvatar> {
  File? _cachedFile;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(CachedAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _loadImage();
    }
  }

  Future<void> _loadImage() async {
    final url = widget.imageUrl;
    if (url == null || url.isEmpty) {
      if (mounted) {
        setState(() {
          _cachedFile = null;
          _isLoading = false;
        });
      }
      return;
    }

    // 1. Try synchronous check first to prevent flashing of loading indicator
    final syncPath = AttachmentCacheManager.getCachedFilePathSync(url, 'image');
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

    final file = await AttachmentCacheManager.getCachedFile(url, 'image');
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
      final downloadedFile = await AttachmentCacheManager.downloadAndCache(url, 'image');
      if (mounted) {
        setState(() {
          _cachedFile = downloadedFile;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Failed to download avatar image for cache: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildPlaceholder(BuildContext context) {
    return Container(
      width: widget.size,
      height: widget.size,
      color: widget.backgroundColor ?? AppColors.surfaceCream,
      child: Center(
        child: Icon(
          LucideIcons.userRound,
          size: widget.size * 0.5,
          color: widget.iconColor ?? AppColors.primaryLight,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.imageUrl;
    final isUrlEmpty = url == null || url.isEmpty;

    Widget imageWidget;
    if (isUrlEmpty) {
      imageWidget = _buildPlaceholder(context);
    } else if (_cachedFile != null) {
      imageWidget = Image.file(
        _cachedFile!,
        fit: BoxFit.cover,
        width: widget.size,
        height: widget.size,
        errorBuilder: (_, __, ___) => _buildPlaceholder(context),
      );
    } else if (_isLoading) {
      imageWidget = _buildPlaceholder(context);
    } else {
      imageWidget = Image.network(
        url,
        fit: BoxFit.cover,
        width: widget.size,
        height: widget.size,
        errorBuilder: (_, __, ___) => _buildPlaceholder(context),
      );
    }

    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: widget.borderWidth > 0
            ? Border.all(
                color: widget.borderColor ?? AppColors.textLight.withOpacity(0.5),
                width: widget.borderWidth,
              )
            : null,
      ),
      child: ClipOval(
        child: imageWidget,
      ),
    );
  }
}
