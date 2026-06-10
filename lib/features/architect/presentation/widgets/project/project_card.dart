import 'package:flutter/material.dart';
import 'package:buildmatch_mobile/core/theme/app_colors.dart';
import 'package:buildmatch_mobile/core/theme/app_text_styles.dart';

class AppCardInfo {
  final String label;
  final String value;

  const AppCardInfo({
    required this.label,
    required this.value,
  });
}

class ProjectCard extends StatelessWidget {
  final String thumbnailUrl; // 🔄 Diubah dari imageUrl agar sesuai konsep thumbnail list
  final List<AppCardInfo> infoItems;
  final Widget child;
  final VoidCallback? onTap;

  const ProjectCard({
    super.key,
    required this.thumbnailUrl, // 🔄 Diubah dari imageUrl
    required this.infoItems,
    required this.child,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── THUMBNAIL ──────────────────────────────────────────────
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
              child: _buildThumbnail(),
            ),

            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── SLOT UNTUK CONTENT (category, location, title) ──
                  child,

                  // ── INFO BOX (Rentang Harga, Luas Bangunan) ─────────
                  Row(
                    children: infoItems
                        .map(
                          (info) => Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: info == infoItems.last ? 0 : 12,
                              ),
                              child: _InfoBox(
                                title: info.label,
                                value: info.value,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),

                  const SizedBox(height: 16),

                  // ── BUTTON ──────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: onTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Lihat Detail',
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    // Jika thumbnailUrl kosong atau adalah asset path → pakai asset
    if (thumbnailUrl.isEmpty || thumbnailUrl.startsWith('assets/')) {
      return Image.asset(
        thumbnailUrl.isNotEmpty
            ? thumbnailUrl
            : 'assets/images/desain_request.jpg',
        height: 180,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          debugPrint('❌ GAGAL MEMUAT ASSET LOKAL: $thumbnailUrl | Error: $error');
          return _placeholderImage();
        },
      );
    }

    // Jika thumbnailUrl adalah URL network → pakai Image.network dengan fallback + log error
    return Image.network(
      thumbnailUrl,
      height: 180,
      width: double.infinity,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return _loadingPlaceholder();
      },
      errorBuilder: (context, error, stackTrace) {
        // 👇 LOGGING DIAGNOSTIK UNTUK MELACAK MASALAH SUPABASE / UI-AVATARS
        debugPrint('==================================================');
        debugPrint('❌ KARTU GAGAL MEMUAT GAMBAR INTERNET!');
        debugPrint('🔗 URL TARGET: $thumbnailUrl');
        debugPrint('💡 ALASAN ERROR: $error');
        debugPrint('==================================================');
        
        return _placeholderImage(); // Menampilkan ikon kamera coret silang daripada layar merah
      },
    );
  }

  Widget _loadingPlaceholder() {
    return Container(
      height: 180,
      width: double.infinity,
      color: const Color(0xFFFFF1E8),
      child: const Center(
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _placeholderImage() {
    return Container(
      height: 180,
      width: double.infinity,
      color: const Color(0xFFFFF1E8),
      child: const Center(
        child: Icon(
          Icons.image_not_supported_outlined,
          size: 48,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String title;
  final String value;

  const _InfoBox({
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF6F0),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}