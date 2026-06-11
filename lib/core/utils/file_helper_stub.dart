import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

Future<String> downloadBlob(Uint8List bytes, String filename) async {
  String? savedPath;

  // 1. Try using FilePicker.saveFile first to let user select destination folder
  try {
    final resultPath = await FilePicker.saveFile(
      dialogTitle: 'Simpan file ke...',
      fileName: filename,
      bytes: bytes,
    );

    if (resultPath != null) {
      final file = File(resultPath);
      await file.writeAsBytes(bytes);
      savedPath = file.path;
      return savedPath;
    } else {
      // User cancelled
      return '';
    }
  } catch (e) {
    debugPrint('FilePicker save failed: $e');
  }

  // 2. On Android, try writing to the public Download directory
  if (Platform.isAndroid) {
    try {
      final dir = Directory('/storage/emulated/0/Download');
      if (await dir.exists()) {
        final file = File('${dir.path}/$filename');
        await file.writeAsBytes(bytes);
        savedPath = file.path;
      }
    } catch (_) {}
  }

  // 3. Try standard downloads directory (Desktop/etc.)
  if (savedPath == null) {
    try {
      final dir = await getDownloadsDirectory();
      if (dir != null) {
        final file = File('${dir.path}/$filename');
        await file.writeAsBytes(bytes);
        savedPath = file.path;
      }
    } catch (_) {}
  }

  // 4. Fallback to App Documents Directory (iOS/Android fallback)
  if (savedPath == null) {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$filename');
      await file.writeAsBytes(bytes);
      savedPath = file.path;
    } catch (_) {}
  }

  if (savedPath == null) {
    throw Exception('Gagal menyimpan file di perangkat.');
  }

  return savedPath;
}

Future<String> createBlobUrlWeb(Uint8List bytes) async {
  // Stub for native platform
  return '';
}

Future<void> previewBlobWeb(Uint8List bytes, String filename, String viewId) async {
  // Stub for native platform - no-op
}
