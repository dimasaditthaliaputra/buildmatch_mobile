import 'package:permission_handler/permission_handler.dart';

class PermissionUtils {
  /// Meminta perizinan penting di awal aplikasi secara berurutan:
  /// 1. Kamera (Camera)
  /// 2. Lokasi (Location)
  /// 3. Foto/Galeri (Photos/Storage)
  static Future<void> requestInitialPermissions() async {
    // Meminta izin Kamera, Lokasi, dan Foto secara bersamaan/berurutan
    await [
      Permission.camera,
      Permission.locationWhenInUse,
      Permission.photos,
      Permission.storage, // Untuk mendukung Android versi lama (< 13)
    ].request();
  }
}
