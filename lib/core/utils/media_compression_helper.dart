import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint, kIsWeb;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:video_compress/video_compress.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/supabase_constants.dart';

class MultipartRequestWithProgress extends http.MultipartRequest {
  final void Function(int bytesTransferred, int totalBytes) onProgress;

  MultipartRequestWithProgress(
    super.method,
    super.url, {
    required this.onProgress,
  });

  @override
  http.ByteStream finalize() {
    final byteStream = super.finalize();
    final total = contentLength;
    int bytesTransferred = 0;

    final transformer = StreamTransformer<List<int>, List<int>>.fromHandlers(
      handleData: (data, sink) {
        bytesTransferred += data.length;
        onProgress(bytesTransferred, total);
        sink.add(data);
      },
    );

    return http.ByteStream(byteStream.transform(transformer));
  }
}

class MediaCompressionHelper {
  /// Compresses image file at [imagePath] with quality 75 and keepExif true
  static Future<File> compressImage(String imagePath) async {
    if (kIsWeb) return File(imagePath);

    final originalFile = File(imagePath);
    if (!await originalFile.exists()) {
      return originalFile;
    }

    final originalSize = await originalFile.length();

    try {
      final tempDir = await getTemporaryDirectory();
      final targetPath = p.join(
        tempDir.path,
        'compressed_img_${DateTime.now().millisecondsSinceEpoch}_${p.basename(imagePath)}',
      );

      final XFile? compressedXFile = await FlutterImageCompress.compressAndGetFile(
        imagePath,
        targetPath,
        quality: 75,
        keepExif: true,
      );

      if (compressedXFile == null) {
        throw Exception('Compression returned null');
      }

      final compressedFile = File(compressedXFile.path);
      final compressedSize = await compressedFile.length();
      final ratio = '${((originalSize - compressedSize) / originalSize * 100).toStringAsFixed(1)}%';

      debugPrint('Original Size: $originalSize');
      debugPrint('Compressed Size: $compressedSize');
      debugPrint('Compression Ratio: $ratio');

      return compressedFile;
    } catch (e) {
      debugPrint('Image compression failed: $e. Falling back to original file.');
      return originalFile;
    }
  }

  /// Compresses video file at [videoPath] with MediumQuality
  static Future<File> compressVideo(String videoPath) async {
    if (kIsWeb) return File(videoPath);

    final originalFile = File(videoPath);
    if (!await originalFile.exists()) {
      return originalFile;
    }

    final originalSize = await originalFile.length();

    try {
      final MediaInfo? mediaInfo = await VideoCompress.compressVideo(
        videoPath,
        quality: VideoQuality.MediumQuality,
        deleteOrigin: false,
      );

      if (mediaInfo == null || mediaInfo.file == null) {
        throw Exception('Video compression returned null');
      }

      final compressedFile = mediaInfo.file!;
      final compressedSize = await compressedFile.length();
      final ratio = '${((originalSize - compressedSize) / originalSize * 100).toStringAsFixed(1)}%';

      debugPrint('Original Size: $originalSize');
      debugPrint('Compressed Size: $compressedSize');
      debugPrint('Compression Ratio: $ratio');

      return compressedFile;
    } catch (e) {
      debugPrint('Video compression failed: $e. Falling back to original file.');
      return originalFile;
    }
  }

  /// Clean up video compression cache/temp files
  static Future<void> cleanVideoCache() async {
    try {
      await VideoCompress.deleteAllCache();
    } catch (e) {
      debugPrint('Failed to clean video cache: $e');
    }
  }

  /// Uploads a file with progress tracking
  static Future<String> uploadWithProgress({
    required String bucket,
    required String path,
    required File file,
    required void Function(double percent) onProgress,
  }) async {
    final supabase = Supabase.instance.client;
    final supabaseUrl = SupabaseConstants.url;
    final supabaseKey = SupabaseConstants.anonKey;
    final userToken = supabase.auth.currentSession?.accessToken ?? supabaseKey;

    final requestUrl = '$supabaseUrl/storage/v1/object/$bucket/$path';
    final uri = Uri.parse(requestUrl);

    final request = MultipartRequestWithProgress(
      'POST',
      uri,
      onProgress: (transferred, total) {
        if (total > 0) {
          final percent = (transferred / total) * 100;
          onProgress(percent);
        }
      },
    );

    request.headers['Authorization'] = 'Bearer $userToken';
    request.headers['apikey'] = supabaseKey;
    request.headers['x-upsert'] = 'false';

    final multipartFile = await http.MultipartFile.fromPath('file', file.path);
    request.files.add(multipartFile);

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      try {
        final errorData = jsonDecode(response.body);
        if (errorData['error'] == 'Duplicate' || response.statusCode == 409) {
          return supabase.storage.from(bucket).getPublicUrl(path);
        }
      } catch (_) {}
      throw Exception('Upload gagal: ${response.reasonPhrase} - ${response.body}');
    }

    return supabase.storage.from(bucket).getPublicUrl(path);
  }
}
