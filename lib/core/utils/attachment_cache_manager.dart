import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:http/http.dart' as http;

class AttachmentCacheManager {
  static const String _appCacheFolder = 'app_cache';
  static const int _maxCacheSizeBytes = 1024 * 1024 * 1024; // 1 GB
  static const int _maxCacheAgeDays = 30;

  static String? _cacheDirPath;

  AttachmentCacheManager._();

  /// Pre-initializes the cache path on startup
  static Future<void> init() async {
    if (kIsWeb) return;
    try {
      await _getCacheDirPath();
    } catch (_) {}
  }

  /// Returns the subdirectory path based on attachment type
  static String _getSubfolder(String attachmentType) {
    switch (attachmentType.toLowerCase()) {
      case 'image':
        return 'images';
      case 'video':
        return 'videos';
      default:
        return 'files';
    }
  }

  /// Resolves application cache directory and stores its path
  static Future<String> _getCacheDirPath() async {
    if (_cacheDirPath != null) return _cacheDirPath!;
    final dir = await getApplicationCacheDirectory();
    _cacheDirPath = dir.path;
    return _cacheDirPath!;
  }

  /// Calculates md5 of URL and returns cached file path
  static Future<String> _getCacheFilePath(String url, String attachmentType) async {
    final cacheDirPath = await _getCacheDirPath();
    final bytes = utf8.encode(url);
    final md5Hash = md5.convert(bytes).toString();

    // Try to extract original extension
    String ext = '';
    try {
      final uri = Uri.parse(url);
      final cleanPath = uri.path;
      final dotIndex = cleanPath.lastIndexOf('.');
      if (dotIndex != -1) {
        ext = cleanPath.substring(dotIndex).toLowerCase();
        // Strip query parameters or trailing slashes if any
        final questionMarkIndex = ext.indexOf('?');
        if (questionMarkIndex != -1) {
          ext = ext.substring(0, questionMarkIndex);
        }
      }
    } catch (_) {}

    // Fallback extensions based on attachment type if none found
    if (ext.isEmpty) {
      if (attachmentType == 'image') {
        ext = '.jpg';
      } else if (attachmentType == 'video') {
        ext = '.mp4';
      } else {
        ext = '.bin';
      }
    }

    final folder = _getSubfolder(attachmentType);
    final targetDir = Directory(p.join(cacheDirPath, _appCacheFolder, folder));
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    return p.join(targetDir.path, '$md5Hash$ext');
  }

  /// Synchronous cached file path lookup (if cache directory path is already resolved)
  static String? getCachedFilePathSync(String url, String attachmentType) {
    if (kIsWeb || _cacheDirPath == null) return null;

    final bytes = utf8.encode(url);
    final md5Hash = md5.convert(bytes).toString();

    String ext = '';
    try {
      final uri = Uri.parse(url);
      final cleanPath = uri.path;
      final dotIndex = cleanPath.lastIndexOf('.');
      if (dotIndex != -1) {
        ext = cleanPath.substring(dotIndex).toLowerCase();
        final questionMarkIndex = ext.indexOf('?');
        if (questionMarkIndex != -1) {
          ext = ext.substring(0, questionMarkIndex);
        }
      }
    } catch (_) {}

    if (ext.isEmpty) {
      if (attachmentType == 'image') {
        ext = '.jpg';
      } else if (attachmentType == 'video') {
        ext = '.mp4';
      } else {
        ext = '.bin';
      }
    }

    final folder = _getSubfolder(attachmentType);
    return p.join(_cacheDirPath!, _appCacheFolder, folder, '$md5Hash$ext');
  }

  /// Tries to retrieve a file from the local cache.
  /// If found, updates the last modified timestamp and returns it.
  static Future<File?> getCachedFile(String url, String attachmentType) async {
    if (kIsWeb) return null; // Cache bypassed on web platforms

    try {
      final path = await _getCacheFilePath(url, attachmentType);
      final file = File(path);
      final md5Hash = p.basenameWithoutExtension(path);

      if (await file.exists()) {
        debugPrint('[CACHE HIT] $md5Hash');
        // Update last modified date for LRU eviction policy
        try {
          await file.setLastModified(DateTime.now());
        } catch (_) {}
        return file;
      }

      debugPrint('[CACHE MISS] $md5Hash');
      return null;
    } catch (e) {
      debugPrint('Error getting cached file: $e');
      return null;
    }
  }

  /// Downloads file from Supabase Storage or HTTP and saves it to cache.
  static Future<File> downloadAndCache(String url, String attachmentType) async {
    final path = await _getCacheFilePath(url, attachmentType);
    final file = File(path);
    final md5Hash = p.basenameWithoutExtension(path);

    // Double check existence to avoid duplicate download
    if (await file.exists()) {
      debugPrint('[CACHE HIT] (inside downloadAndCache) $md5Hash');
      return file;
    }

    debugPrint('Downloading for caching: $url');
    List<int> bytes;

    // Resolve storage path if it is a Supabase public/signed url
    final keyword = 'storage_public/';
    final storageIndex = url.indexOf(keyword);
    if (storageIndex != -1) {
      final storagePath = url.substring(storageIndex + keyword.length);
      try {
        final decodedPath = Uri.decodeComponent(storagePath);
        final fetchedBytes = await Supabase.instance.client.storage
            .from('storage_public')
            .download(decodedPath);
        bytes = fetchedBytes;
      } catch (e) {
        debugPrint('Supabase storage download failed, falling back to HTTP: $e');
        final response = await http.get(Uri.parse(url));
        if (response.statusCode != 200) {
          throw Exception('Gagal mendownload media: ${response.reasonPhrase}');
        }
        bytes = response.bodyBytes;
      }
    } else {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode != 200) {
        throw Exception('Gagal mendownload media: ${response.reasonPhrase}');
      }
      bytes = response.bodyBytes;
    }

    await file.writeAsBytes(bytes, flush: true);
    debugPrint('[CACHE SAVED] $md5Hash');

    // Run eviction in background
    _evictCacheIfNeeded().catchError((e) {
      debugPrint('Cache eviction error: $e');
    });

    return file;
  }

  /// Manually saves bytes to cache
  static Future<File> saveToCache(String url, String attachmentType, List<int> bytes) async {
    final path = await _getCacheFilePath(url, attachmentType);
    final file = File(path);
    final md5Hash = p.basenameWithoutExtension(path);

    await file.writeAsBytes(bytes, flush: true);
    debugPrint('[CACHE SAVED] $md5Hash');

    // Run eviction in background
    _evictCacheIfNeeded().catchError((e) {
      debugPrint('Cache eviction error: $e');
    });

    return file;
  }

  /// Deletes cache files older than 30 days and enforces max cache size of 1GB.
  static Future<void> _evictCacheIfNeeded() async {
    if (kIsWeb) return;

    try {
      final cacheDirPath = await _getCacheDirPath();
      final rootCacheDir = Directory(p.join(cacheDirPath, _appCacheFolder));
      if (!await rootCacheDir.exists()) return;

      final now = DateTime.now();
      final List<File> allFiles = [];
      int totalSizeBytes = 0;

      // 1. Traverse and clear expired files (> 30 days)
      await for (final entity in rootCacheDir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          final lastModified = await entity.lastModified();
          final ageDays = now.difference(lastModified).inDays;

          if (ageDays > _maxCacheAgeDays) {
            final md5Hash = p.basenameWithoutExtension(entity.path);
            await entity.delete();
            debugPrint('[CACHE DELETED] (Expired > 30d) $md5Hash');
          } else {
            allFiles.add(entity);
            totalSizeBytes += await entity.length();
          }
        }
      }

      // 2. Enforce 1GB maximum cache size (LRU eviction)
      if (totalSizeBytes > _maxCacheSizeBytes) {
        // Sort files by last modified date (oldest first)
        allFiles.sort((a, b) {
          final timeA = a.lastModifiedSync();
          final timeB = b.lastModifiedSync();
          return timeA.compareTo(timeB);
        });

        for (final file in allFiles) {
          if (totalSizeBytes <= _maxCacheSizeBytes) break;

          final fileSize = await file.length();
          final md5Hash = p.basenameWithoutExtension(file.path);
          await file.delete();
          totalSizeBytes -= fileSize;
          debugPrint('[CACHE DELETED] (LRU Evicted) $md5Hash');
        }
      }
    } catch (e) {
      debugPrint('Failed to run cache eviction: $e');
    }
  }

  /// Manually clears all cached media.
  static Future<void> clearAllCache() async {
    if (kIsWeb) return;

    try {
      final cacheDirPath = await _getCacheDirPath();
      final rootCacheDir = Directory(p.join(cacheDirPath, _appCacheFolder));
      if (await rootCacheDir.exists()) {
        await rootCacheDir.delete(recursive: true);
        debugPrint('Attachment cache directory cleared completely.');
      }
    } catch (e) {
      debugPrint('Failed to clear all cache: $e');
    }
  }
}
