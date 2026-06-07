import 'dart:math';

/// Generates a standardized, safe file name for all Supabase Storage uploads.
/// Format: build_match_<attachment_type>_<ddmmyyyy>_<random_string>.<extension>
String generateFormattedFileName(String localPath) {
  // 1. Extract file name and extension
  final cleanPath = localPath.split(RegExp(r'[/\\]')).last;
  final lastDotIdx = cleanPath.lastIndexOf('.');
  final extension = lastDotIdx != -1 
      ? cleanPath.substring(lastDotIdx + 1).toLowerCase() 
      : '';

  // 2. Determine attachment type
  final isImage = ['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'heif'].contains(extension);
  final type = isImage ? 'image' : 'file';

  // 3. Get current date in DDMMYYYY format
  final now = DateTime.now();
  final day = now.day.toString().padLeft(2, '0');
  final month = now.month.toString().padLeft(2, '0');
  final year = now.year.toString();
  final ddmmyyyy = '$day$month$year';

  // 4. Generate a 6-character random alphanumeric string
  final random = Random();
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  final randomString = List.generate(6, (index) => chars[random.nextInt(chars.length)]).join();

  // 5. Combine to form the clean output name
  final baseName = 'build_match_${type}_${ddmmyyyy}_$randomString';
  
  if (extension.isNotEmpty) {
    return '$baseName.$extension';
  }
  return baseName;
}
