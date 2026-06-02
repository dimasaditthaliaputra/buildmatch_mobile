import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/screen_size.dart';
import '../../../../core/widgets/global_app_bar.dart';
import '../../../../core/widgets/search_bar_widget.dart';

class TermsConditionsPage extends StatefulWidget {
  const TermsConditionsPage({super.key});

  @override
  State<TermsConditionsPage> createState() => _TermsConditionsPageState();
}

class _TermsConditionsPageState extends State<TermsConditionsPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  final List<Map<String, String>> _pasalList = _getPasalData();
  List<Map<String, String>> _filteredPasals = [];
  
  // Track expanded state for each Pasal by title
  final Set<String> _expandedPasals = {};

  @override
  void initState() {
    super.initState();
    _filteredPasals = List.from(_pasalList);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredPasals = List.from(_pasalList);
      } else {
        final lowercaseQuery = query.toLowerCase();
        _filteredPasals = _pasalList.where((pasal) {
          final titleMatch = pasal['title']!.toLowerCase().contains(lowercaseQuery);
          final contentMatch = pasal['content']!.toLowerCase().contains(lowercaseQuery);
          return titleMatch || contentMatch;
        }).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final double paddingHorizontal = context.widthPct(0.05).clamp(16.0, 24.0);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const GlobalAppBar(
        title: 'Syarat & Ketentuan',
      ),
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // Header Info & Perhatian Card
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(paddingHorizontal, 16, paddingHorizontal, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDocHeader(),
                    const SizedBox(height: 16),
                    _buildWarningCard(),
                    const SizedBox(height: 20),
                    // Search Bar
                    SearchBarWidget(
                      controller: _searchCtrl,
                      hintText: 'Cari pasal atau kata kunci...',
                      onChanged: _onSearchChanged,
                      borderRadius: 12,
                      containerColor: AppColors.surface,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Daftar Pasal',
                          style: AppTextStyles.bodyLarge.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${_filteredPasals.length} Pasal',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondaryDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),

            // Pasals List
            if (_filteredPasals.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          LucideIcons.fileSearch,
                          size: 48,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Tidak ada pasal yang cocok',
                          style: AppTextStyles.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondaryDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Coba cari dengan kata kunci lain.',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: paddingHorizontal),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final pasal = _filteredPasals[index];
                      final title = pasal['title']!;
                      final content = pasal['content']!;
                      final isExpanded = _expandedPasals.contains(title);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isExpanded ? AppColors.primaryLight.withOpacity(0.5) : AppColors.border,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.02),
                                blurRadius: 8,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Theme(
                            data: Theme.of(context).copyWith(
                              dividerColor: Colors.transparent,
                            ),
                            child: ExpansionTile(
                              key: PageStorageKey<String>(title),
                              initiallyExpanded: isExpanded,
                              onExpansionChanged: (expanded) {
                                setState(() {
                                  if (expanded) {
                                    _expandedPasals.add(title);
                                  } else {
                                    _expandedPasals.remove(title);
                                  }
                                });
                              },
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: isExpanded
                                      ? AppColors.primaryOrange.withOpacity(0.1)
                                      : AppColors.background,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  LucideIcons.scroll,
                                  color: isExpanded ? AppColors.primaryOrange : AppColors.textSecondaryDark,
                                  size: 18,
                                ),
                              ),
                              title: Text(
                                title,
                                style: AppTextStyles.bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isExpanded ? AppColors.primaryOrange : AppColors.textPrimary,
                                ),
                              ),
                              trailing: Icon(
                                isExpanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                                color: isExpanded ? AppColors.primaryOrange : AppColors.textSecondaryDark,
                                size: 18,
                              ),
                              children: [
                                const Divider(
                                  color: AppColors.border,
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      content,
                                      style: AppTextStyles.bodyMedium.copyWith(
                                        color: AppColors.textSecondaryDark,
                                        height: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: _filteredPasals.length,
                  ),
                ),
              ),

            // Footer
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(paddingHorizontal, 24, paddingHorizontal, 32),
                child: Column(
                  children: [
                    const Divider(color: AppColors.border),
                    const SizedBox(height: 16),
                    Text(
                      'BuildMatch — Platform Digital Jasa Konstruksi Terintegrasi',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondaryDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Dikembangkan oleh Kelompok 2, Jurusan Teknologi Informasi, Politeknik Negeri Malang.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Syarat & Ketentuan ini berlaku sejak 1 Februari 2025.',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w500,
                        color: AppColors.primaryOrange,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDocHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.01),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primaryOrange.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.fileText,
                  color: AppColors.primaryOrange,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SYARAT DAN KETENTUAN PENGGUNAAN',
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Aplikasi BuildMatch',
                      style: AppTextStyles.heading3.copyWith(
                        color: AppColors.primaryOrange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _buildMetaChip(LucideIcons.calendar, 'Berlaku: 1 Feb 2025'),
              _buildMetaChip(LucideIcons.globe, 'Wilayah: Indonesia'),
              _buildMetaChip(LucideIcons.users, 'Klien, Arsitek, Kontraktor'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetaChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondaryDark),
          const SizedBox(width: 6),
          Text(
            text,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondaryDark,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWarningCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withOpacity(0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            LucideIcons.alertTriangle,
            color: AppColors.warning,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'PERHATIAN: Dengan mendaftar atau menggunakan aplikasi BuildMatch, Anda dinyatakan telah membaca, memahami, dan menyetujui seluruh Syarat dan Ketentuan ini. Jika Anda tidak menyetujui, harap hentikan penggunaan aplikasi.',
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondaryDark,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static List<Map<String, String>> _getPasalData() {
    return [
      {
        'title': 'PASAL 1 — PENERIMAAN SYARAT DAN KETENTUAN',
        'content': 'Syarat dan Ketentuan ini ("S&K") merupakan perjanjian yang mengikat secara hukum antara Anda sebagai pengguna dengan BuildMatch, platform digital yang dioperasikan oleh Tim BuildMatch, Jurusan Teknologi Informasi, Politeknik Negeri Malang ("Perusahaan", "Kami", atau "Platform").\n\nS&K ini berlaku untuk seluruh pengguna Platform, mencakup Klien, Arsitek, Kontraktor, dan Admin, tanpa terkecuali. Penggunaan Platform secara terus-menerus setelah pembaruan S&K diterbitkan merupakan persetujuan Anda terhadap perubahan yang berlaku.\n\nPengguna di bawah umur 17 tahun wajib mendapatkan izin dari orang tua atau wali yang sah sebelum menggunakan layanan BuildMatch. Dengan mendaftar, Anda menyatakan bahwa Anda berusia 17 tahun ke atas atau telah mendapatkan izin yang diperlukan.\n\nLayanan BuildMatch berlaku secara eksklusif untuk wilayah hukum Republik Indonesia dan tunduk pada peraturan perundang-undangan yang berlaku di Indonesia.'
      },
      {
        'title': 'PASAL 2 — DEFINISI DAN PERAN PENGGUNA',
        'content': 'Platform BuildMatch beroperasi dengan empat jenis aktor yang memiliki peran, hak akses, dan tanggung jawab berbeda:\n\na. Klien\n   Pihak yang membutuhkan jasa desain dan/atau pembangunan proyek.\n\nb. Arsitek\n   Penyedia jasa desain bangunan yang bekerja secara mandiri atau dalam tim kontraktor.\n\nc. Kontraktor\n   Perusahaan atau penyedia jasa yang bertanggung jawab atas pelaksanaan konstruksi fisik.\n\nd. Admin\n   Pengelola sistem yang mengawasi, memverifikasi, dan menjamin integritas seluruh operasional platform.\n\nIstilah Penting:\n\n- Proyek       : Permintaan layanan desain dan/atau pembangunan yang dipublikasikan oleh Klien di Platform.\n- Penawaran    : Proposal yang diajukan Arsitek atau Kontraktor kepada Klien, mencakup estimasi biaya dan durasi.\n- Milestone    : Tahapan pekerjaan yang disepakati dalam suatu proyek, disertai nilai termin dan tanggal jatuh tempo.\n- Escrow       : Sistem penitipan dana kepada Admin selaku pihak netral sebelum diteruskan kepada penyedia jasa.\n- Dispute      : Perselisihan antara Klien dan penyedia jasa yang membutuhkan intervensi Admin.\n- DP           : Down Payment, uang muka yang wajib dibayar Klien sebelum pekerjaan dimulai.\n- Suspend      : Penangguhan akun pengguna oleh Admin sebagai sanksi atas pelanggaran ketentuan Platform.'
      },
      {
        'title': 'PASAL 3 — PENDAFTARAN DAN MANAJEMEN AKUN',
        'content': '3.1 Proses Pendaftaran\n\nSetiap pengguna yang ingin mengakses fitur transaksional BuildMatch wajib membuat akun melalui salah satu metode:\n- Registrasi menggunakan email yang valid dan kata sandi, disertai verifikasi OTP (One-Time Password).\n- Registrasi melalui Single Sign-On (SSO) Google.\n\nPada saat pendaftaran, Anda wajib memilih peran (role) yang sesuai: Klien, Arsitek, atau Kontraktor. Peran bersifat tetap (fixed role) dan tidak dapat diubah setelah pendaftaran selesai tanpa prosedur khusus yang disetujui Admin.\n\n3.2 Verifikasi Khusus Kontraktor\n\nPengguna yang mendaftar sebagai Kontraktor wajib melewati tahap verifikasi tambahan sebelum akun dapat diaktifkan:\n- Mengunggah dokumen NPWP (Nomor Pokok Wajib Pajak) perusahaan.\n- Mengunggah dokumen NIB (Nomor Induk Berusaha) yang berlaku.\n- Menunggu proses peninjauan dan persetujuan dari Admin.\n\nSelama verifikasi, akun Kontraktor berstatus "Menunggu Persetujuan" dan tidak dapat mengajukan penawaran proyek.\n\n3.3 Arsitek dalam Tim Kontraktor\n\nArsitek dapat mendaftar secara individu atau bergabung dengan perusahaan Kontraktor yang telah terverifikasi. Arsitek yang bergabung ke perusahaan Kontraktor tunduk pada kebijakan internal perusahaan tersebut, di samping tetap terikat pada S&K ini.\n\n3.4 Tanggung Jawab Keamanan Akun\n\nPengguna bertanggung jawab penuh atas:\n- Kerahasiaan kata sandi dan informasi masuk (login) akun.\n- Seluruh aktivitas yang dilakukan melalui akun Anda.\n- Pelaporan segera kepada Admin apabila terdapat indikasi akses tidak sah ke akun Anda.\n\nAnda dilarang meminjamkan, menjual, memindahtangankan, atau mengizinkan pihak lain menggunakan akun Anda. Pelanggaran ini dapat mengakibatkan suspensi akun permanen.'
      },
      {
        'title': 'PASAL 4 — KEWAJIBAN PENGGUNA BERDASARKAN PERAN',
        'content': '4.1 Kewajiban Klien\n\n- Menyediakan informasi proyek yang akurat dan tidak menyesatkan: lokasi, luas tanah/bangunan, jenis proyek, deskripsi kebutuhan, dan anggaran.\n- Mengunggah desain yang valid dan memiliki hak penggunaan yang sah apabila sudah memiliki rancangan sebelumnya.\n- Membayar DP sebelum pekerjaan dimulai dan membayar termin sesuai jadwal milestone yang disepakati.\n- Memberikan respons dan konfirmasi atas desain maupun laporan progres dalam batas waktu yang wajar.\n- Memberikan rating dan ulasan yang jujur dan objektif setelah proyek dinyatakan selesai.\n\n4.2 Kewajiban Arsitek\n\n- Menampilkan portofolio yang autentik dan merupakan karya nyata yang pernah dikerjakan.\n- Mengajukan penawaran desain yang realistis, mencakup estimasi biaya dan durasi pengerjaan yang akurat.\n- Mengerjakan desain sesuai kesepakatan awal dan kebutuhan Klien yang telah dikomunikasikan.\n- Merespons permintaan revisi dari Klien secara profesional dan dalam batas waktu yang disepakati.\n- Mengirimkan hasil desain melalui Platform secara eksklusif selama masa berlaku proyek.\n\n4.3 Kewajiban Kontraktor\n\n- Menampilkan profil perusahaan dan portofolio proyek yang akurat dan dapat diverifikasi.\n- Mengajukan penawaran yang transparan: rincian biaya, estimasi waktu, dan lingkup pekerjaan.\n- Berhak menerima atau menolak permintaan Klien sesuai kapabilitas perusahaan.\n- Mengunggah laporan progres secara berkala pada setiap milestone, disertai foto yang menyertakan metadata GPS sebagai validasi kehadiran di lapangan.\n- Melaksanakan proyek sesuai spesifikasi dan standar kualitas yang telah disepakati bersama Klien.\n\n4.4 Kewajiban Umum Semua Pengguna\n\n- Menyediakan data diri dan informasi yang benar, terkini, dan lengkap pada saat pendaftaran maupun pembaruan profil.\n- Menggunakan Platform semata-mata untuk tujuan yang sah.\n- Memastikan perangkat yang digunakan memiliki koneksi internet yang stabil.\n- Menjaga etika komunikasi yang profesional dan saling menghormati dalam seluruh interaksi di Platform.'
      },
      {
        'title': 'PASAL 5 — MEKANISME PROYEK DAN ALUR KERJA',
        'content': '5.1 Dua Jalur Utama Proyek\n\nJalur A — Belum Memiliki Desain:\nKlien membuat permintaan desain → Arsitek mengajukan penawaran → Klien memilih Arsitek → Proses desain → Persetujuan desain → (opsional) Lanjut ke tahap pembangunan.\n\nJalur B — Sudah Memiliki Desain:\nKlien mengunggah desain dan membuat permintaan pembangunan → Kontraktor mengajukan penawaran → Klien memilih Kontraktor → Proses konstruksi dimulai.\n\n5.2 Mekanisme Two-Way Matching\n\nBuildMatch menerapkan mekanisme two-way matching yang adil: Klien memilih penyedia jasa berdasarkan penawaran yang masuk, dan penyedia jasa juga berhak menerima atau menolak permintaan Klien. Tidak ada pihak yang dapat dipaksa menjalin kerja sama tanpa persetujuan bersama.\n\n5.3 Informasi Proyek\n\nKlien wajib mengisi informasi proyek secara lengkap:\n- Lokasi proyek, luas tanah dan bangunan, jenis proyek.\n- Deskripsi kebutuhan, anggaran, dan referensi visual.\n- Desain bangunan (apabila sudah tersedia).\n\nSetelah dipublikasikan, proyek berstatus terbuka dan dapat dilihat oleh seluruh penyedia jasa yang relevan di Platform.\n\n5.4 Konsultasi Teknis\n\nFitur konsultasi melalui in-app chat hanya tersedia setelah terjadi kesepakatan antara Klien dan penyedia jasa. Konsultasi bersifat opsional sebagai fasilitas tambahan komunikasi teknis.\n\n5.5 Milestone dan Tahapan Proyek\n\nSetelah kesepakatan dicapai, penyedia jasa wajib menyusun rencana milestone yang mencakup:\n- Deskripsi pekerjaan pada setiap tahap.\n- Nilai termin pembayaran per milestone.\n- Tanggal jatuh tempo (due date) setiap tahap.\n\nMilestone yang telah disepakati bersifat mengikat dan hanya dapat diubah dengan persetujuan bersama melalui mekanisme yang disediakan Platform.'
      },
      {
        'title': 'PASAL 6 — SISTEM PEMBAYARAN DAN ESCROW',
        'content': '6.1 Alur Pembayaran Escrow\n\nKlien bayar DP → Dana masuk Escrow (Admin) → Progres diverifikasi → Admin release dana → Penyedia jasa menerima pembayaran\n\nSeluruh pembayaran dalam Platform wajib dilakukan melalui sistem escrow yang dikelola oleh Admin. Dana Klien tidak diteruskan langsung kepada penyedia jasa, melainkan ditahan hingga progres pekerjaan diverifikasi dan dikonfirmasi Klien.\n\n6.2 Komponen Pembayaran\n\n- Down Payment (DP): Pembayaran awal yang wajib diselesaikan Klien sebelum pekerjaan dimulai. Besaran DP disepakati dalam penawaran penyedia jasa.\n- Pembayaran Termin: Pembayaran bertahap pada setiap penyelesaian milestone yang terverifikasi. Sistem menghasilkan Invoice untuk Klien dan Payout Receipt untuk penyedia jasa secara otomatis.\n- Pembayaran Akhir: Pelunasan sisa nilai proyek setelah seluruh tahap dinyatakan selesai dan disetujui Klien.\n\n6.3 Verifikasi dan Release Dana\n\nAdmin merilis dana kepada penyedia jasa hanya setelah:\n- Penyedia jasa mengunggah laporan progres lengkap (foto + deskripsi + metadata GPS).\n- Admin memverifikasi laporan progres tersebut.\n- Klien memberikan konfirmasi penyelesaian milestone.\n\n6.4 Ketentuan Pembayaran\n\n- Semua transaksi dilakukan melalui payment gateway resmi yang terintegrasi dengan Platform.\n- Pembayaran di luar Platform (off-platform payment) dilarang keras dan tidak mendapatkan perlindungan escrow dari BuildMatch.\n- BuildMatch tidak bertanggung jawab atas kerugian yang timbul akibat transaksi yang dilakukan di luar sistem.\n- Kebijakan Refund (Pengembalian Dana)\n\nPengembalian dana dapat diajukan dalam kondisi berikut:\n- Terbukti adanya wanprestasi penyedia jasa yang diputuskan melalui mekanisme dispute.\n- Proyek dibatalkan sebelum pekerjaan dimulai, dengan persetujuan kedua belah pihak.\n- Keputusan Admin dalam dispute menyatakan refund layak diberikan.\n\nCatatan: Refund tidak dapat diproses untuk pembayaran yang telah dilepaskan (released) atas pekerjaan yang sudah dikonfirmasi selesai oleh Klien.'
      },
      {
        'title': 'PASAL 7 — MONITORING DAN PELAPORAN PROGRES PROYEK',
        'content': '7.1 Kewajiban Pelaporan Progres\n\nPenyedia jasa wajib mengunggah laporan progres pada setiap penyelesaian milestone. Laporan yang valid harus mencakup:\n- Foto dokumentasi kondisi pekerjaan yang nyata dan terkini.\n- Deskripsi pekerjaan yang menjelaskan tahap yang diselesaikan.\n- Metadata GPS: koordinat latitude/longitude dan alamat lokasi unggah, yang secara otomatis disematkan sistem sebagai watermark validasi kehadiran di lapangan.\n\n7.2 Pemantauan oleh Klien\n\nKlien dapat memantau perkembangan proyek secara real-time melalui dashboard yang menampilkan indikator status setiap milestone. Milestone yang selesai ditandai dengan indikator visual berwarna hijau.\n\n7.3 Verifikasi Progres oleh Admin\n\nAdmin memiliki kewenangan untuk meninjau, memverifikasi, atau mempertanyakan laporan progres yang diunggah oleh penyedia jasa sebelum memutuskan untuk merilis pembayaran termin.\n\n7.4 Integritas Laporan\n\nPengguna dilarang mengunggah foto atau informasi progres yang tidak autentik, termasuk foto di luar lokasi proyek atau bukan dokumentasi pekerjaan sesungguhnya. Pelanggaran ini dapat mengakibatkan suspensi akun dan penundaan release dana.'
      },
      {
        'title': 'PASAL 8 — SISTEM RATING, ULASAN, DAN REPUTASI',
        'content': '8.1 Mekanisme Rating dan Ulasan\n\nSetelah proyek dinyatakan selesai, sistem membuka fitur rating dan ulasan dua arah:\n- Klien dapat memberikan rating bintang dan ulasan tertulis kepada Arsitek dan/atau Kontraktor.\n- Arsitek dan Kontraktor dapat memberikan ulasan balik terhadap Klien.\n\nRating rata-rata dihitung secara otomatis oleh sistem berdasarkan akumulasi seluruh ulasan yang diterima.\n\n8.2 Standar Ulasan\n\nSeluruh ulasan yang diberikan harus:\n- Objektif dan berbasis pengalaman nyata dari interaksi proyek yang telah berlangsung.\n- Tidak mengandung kata-kata kasar, ujaran kebencian, ancaman, informasi pribadi pihak lain, atau konten diskriminatif.\n- Tidak mengandung informasi promosi komersial atau tautan eksternal yang tidak relevan.\n\n8.3 Penghapusan Ulasan\n\nAdmin berhak menghapus ulasan yang terbukti melanggar standar ulasan, termasuk ulasan palsu, ulasan yang diperjualbelikan, atau kampanye penurunan rating yang terkoordinasi.'
      },
      {
        'title': 'PASAL 9 — PENANGANAN DISPUTE (PERSELISIHAN)',
        'content': '9.1 Prosedur Pengajuan Dispute\n\nApabila terjadi perselisihan yang tidak dapat diselesaikan secara bilateral, salah satu pihak dapat mengajukan dispute melalui fitur yang disediakan Platform. Dispute hanya dapat diajukan selama proyek masih aktif atau dalam batas 7 (tujuh) hari kalender setelah proyek dinyatakan selesai.\n\n9.2 Peran Admin dalam Penanganan Dispute\n\nAdmin bertindak sebagai mediator netral yang berwenang untuk:\n- Mengumpulkan dan menganalisis seluruh bukti digital di Platform (laporan progres, foto, chat, dokumen penawaran).\n- Meminta klarifikasi dari kedua belah pihak.\n- Menetapkan keputusan akhir yang bersifat mengikat: kelanjutan proyek, pengembalian dana, atau pemutusan proyek.\n\n9.3 Keputusan Dispute\n\nKeputusan Admin dalam penanganan dispute bersifat final dan mengikat bagi seluruh pihak. Segala bukti dan komunikasi yang dilakukan di luar Platform tidak akan dipertimbangkan dalam proses penanganan dispute.'
      },
      {
        'title': 'PASAL 10 — LARANGAN PENGGUNAAN DAN SANKSI',
        'content': '10.1 Larangan Mutlak\n\nPengguna dilarang keras melakukan hal-hal berikut:\n- Menyediakan informasi palsu atau menyesatkan kepada pengguna lain maupun Platform.\n- Melakukan transaksi keuangan di luar sistem escrow Platform (off-platform payment).\n- Mengunggah laporan progres yang tidak autentik.\n- Memanipulasi sistem rating dan ulasan dengan cara apapun.\n- Mengancam, melecehkan, atau melakukan kekerasan verbal maupun tertulis terhadap pengguna lain.\n- Menggunakan Platform untuk tujuan ilegal, pencucian uang, atau aktivitas yang melanggar hukum Indonesia.\n- Memindahtangankan hak akses akun kepada pihak lain.\n- Melakukan upaya hacking, injeksi kode berbahaya, atau interferensi terhadap infrastruktur teknis Platform.\n- Menggunakan data pengguna lain untuk tujuan komersial di luar Platform tanpa izin.\n\n10.2 Tindakan Sanksi\n\nAdmin memiliki kewenangan menjatuhkan sanksi berikut:\n- Peringatan tertulis: untuk pelanggaran ringan atau pertama.\n- Suspensi sementara: pembekuan akun untuk jangka waktu tertentu.\n- Suspensi permanen: penutupan akun definitif untuk pelanggaran berat atau berulang.\n- Penundaan release dana: penahanan pembayaran selama proses investigasi.\n- Pelaporan kepada otoritas berwenang: untuk pelanggaran yang berkaitan dengan tindak pidana.'
      },
      {
        'title': 'PASAL 11 — KEAMANAN DAN PRIVASI DATA',
        'content': '11.1 Data yang Dikumpulkan\n\nBuildMatch mengumpulkan dan memproses data pengguna meliputi:\n- Data identitas: nama lengkap, alamat email, nomor telepon.\n- Data profesional: portofolio, dokumen legalitas, spesialisasi.\n- Data proyek: deskripsi, foto, dokumen desain, laporan progres.\n- Data transaksi: riwayat pembayaran, nilai milestone, escrow.\n- Data teknis: metadata GPS, log aktivitas, alamat IP.\n\n11.2 Penggunaan Data\n\nData dikumpulkan semata-mata untuk:\n- Menyediakan, mengoperasikan, dan meningkatkan layanan.\n- Memfasilitasi proses matching antara Klien dan penyedia jasa.\n- Mendukung proses verifikasi, penanganan dispute, audit trail.\n- Mengirimkan notifikasi terkait aktivitas proyek dan transaksi.\n- Memenuhi kewajiban hukum yang berlaku.\n\n11.3 Keamanan Data\n\nPlatform menerapkan langkah-langkah keamanan teknis:\n- Row Level Security (RLS): pembatasan hak akses berdasarkan peran pengguna.\n- Enkripsi akun: perlindungan data sensitif standar industri.\n- Validasi transaksi otomatis: mencegah manipulasi pembayaran.\n- Penyimpanan terpusat menggunakan PostgreSQL dan Supabase dengan enkripsi at-rest dan in-transit.\n\n11.4 Pembagian Data kepada Pihas Ketiga\n\nBuildMatch tidak menjual atau memindahtangankan data pribadi pengguna untuk tujuan komersial. Data hanya dibagikan kepada:\n- Penyedia layanan teknis (infrastruktur cloud, payment gateway) yang terikat perjanjian kerahasiaan.\n- Otoritas hukum yang berwenang berdasarkan permintaan resmi dan sah.'
      },
      {
        'title': 'PASAL 12 — BIAYA LAYANAN PLATFORM (PLATFORM FEE)',
        'content': '12.1 Kebijakan Biaya Layanan\n\nBuildMatch menerapkan platform fee yang dibebankan kepada penyedia jasa (Arsitek dan Kontraktor) sebagai kompensasi atas penggunaan infrastruktur Platform, sistem escrow, dan fitur manajemen proyek.\n\nBesaran platform fee ditetapkan secara terpusat oleh Admin dan dapat ditinjau sewaktu-waktu. Perubahan besaran fee akan diberitahukan minimal 14 (empat belas) hari sebelum berlaku.\n\n12.2 Klien Bebas Biaya\n\nPenggunaan Platform oleh Klien untuk fungsi-fungsi dasar (posting proyek, perbandingan penawaran, pemantauan progres) tidak dikenakan biaya layanan platform.\n\n12.3 Pajak dan Kewajiban Perpajakan\n\nSetiap pengguna bertanggung jawab penuh atas kewajiban perpajakan yang timbul dari transaksi melalui Platform, sesuai peraturan perpajakan yang berlaku di Indonesia. BuildMatch tidak bertindak sebagai agen perpajakan pengguna.'
      },
      {
        'title': 'PASAL 13 — BATASAN TANGGUNG JAWAB DAN PENAFIAN',
        'content': '13.1 Batasan Peran Platform\n\nBuildMatch beroperasi semata-mata sebagai platform penghubung dan fasilitator antara Klien, Arsitek, dan Kontraktor. BuildMatch bukan merupakan pihak dalam perjanjian kerja antara Klien dan penyedia jasa, dan tidak bertanggung jawab atas:\n- Kualitas, keselamatan, legalitas, atau kepatutan hasil pekerjaan konstruksi maupun desain oleh penyedia jasa.\n- Ketidaksesuaian antara spesifikasi yang disepakati dan hasil akhir di lapangan.\n- Kerugian dari kesepakatan yang dilakukan di luar Platform.\n- Keterlambatan proyek akibat faktor di luar kendali Platform.\n\n13.2 Gangguan Layanan\n\nBuildMatch tidak menjamin Platform selalu tersedia tanpa gangguan. Platform dapat mengalami downtime akibat pemeliharaan terjadwal atau gangguan teknis. BuildMatch tidak bertanggung jawab atas kerugian akibat ketidaktersediaan layanan yang bersifat sementara.\n\n13.3 Ketergantungan pada Internet\n\nSeluruh fitur Platform bergantung pada koneksi internet yang stabil. BuildMatch tidak bertanggung jawab atas kegagalan akses atau kehilangan data akibat gangguan jaringan di sisi pengguna.'
      },
      {
        'title': 'PASAL 14 — PENGHENTIAN DAN PENONAKTIFAN AKUN',
        'content': '14.1 Penghentian oleh Pengguna\n\nPengguna dapat mengajukan penonaktifan akun kapan saja melalui menu pengaturan atau dengan menghubungi Admin. Permohonan diproses setelah seluruh proyek aktif diselesaikan dan seluruh kewajiban finansial dipenuhi.\n\n14.2 Penghentian oleh Platform\n\nBuildMatch berhak menangguhkan atau menonaktifkan akun tanpa pemberitahuan sebelumnya apabila:\n- Pengguna terbukti melanggar ketentuan dalam S&K ini.\n- Terdapat indikasi kuat adanya penipuan atau aktivitas ilegal.\n- Pengguna menyalahgunakan fitur Platform sehingga merugikan pengguna lain.\n- Dokumen verifikasi yang diberikan terbukti palsu atau tidak valid.\n\n14.3 Akibat Penonaktifan Akun\n\nSetelah akun dinonaktifkan:\n- Akses ke seluruh fitur Platform akan dihentikan.\n- Dana yang masih tertahan dalam escrow diproses sesuai status proyek yang berlaku.\n- Data akun dapat disimpan selama periode yang diperlukan untuk memenuhi kewajiban hukum.'
      },
      {
        'title': 'PASAL 15 — PERUBAHAN SYARAT DAN KETENTUAN',
        'content': 'BuildMatch berhak memperbarui S&K ini sewaktu-waktu untuk menyesuaikan dengan perkembangan layanan, kebutuhan hukum, atau perubahan operasional Platform.\n\nSetiap pembaruan yang bersifat material akan diberitahukan melalui:\n- Notifikasi push dalam aplikasi.\n- Pemberitahuan pada layar saat pengguna membuka aplikasi.\n- Email kepada alamat yang terdaftar (untuk pembaruan signifikan).\n\nPengguna yang melanjutkan penggunaan Platform setelah tanggal berlakunya S&K yang diperbarui dinyatakan telah menyetujui seluruh perubahan. Apabila tidak setuju, Anda dapat mengajukan penonaktifan akun sebelum S&K baru berlaku efektif.'
      },
      {
        'title': 'PASAL 16 — HUKUM YANG BERLAKU DAN PENYELESAIAN SENGKETA',
        'content': 'S&K ini diatur dan ditafsirkan berdasarkan hukum yang berlaku di Republik Indonesia, termasuk namun tidak terbatas pada:\n- UU No. 11 Tahun 2008 tentang Informasi dan Transaksi Elektronik (ITE) beserta perubahannya.\n- UU No. 8 Tahun 1999 tentang Perlindungan Konsumen.\n- PP No. 71 Tahun 2019 tentang Penyelenggaraan Sistem dan Transaksi Elektronik.\n- Peraturan perundang-undangan terkait jasa konstruksi.\n\nSetiap sengketa diselesaikan terlebih dahulu melalui musyawarah mufakat. Apabila tidak tercapai kesepakatan, sengketa diselesaikan melalui jalur hukum yang berlaku di yurisdiksi Kota Malang, Jawa Timur, Indonesia.'
      },
      {
        'title': 'PASAL 17 — KONTAK DAN PENGADUAN PENGGUNA',
        'content': 'Apabila Anda memiliki pertanyaan, keluhan, atau pengaduan terkait S&K ini atau layanan Platform, silakan menghubungi melalui saluran resmi berikut:\n\n- Fitur In-App Support: melalui menu Bantuan di dalam aplikasi.\n- Email Admin: tersedia melalui profil Admin resmi di Platform.\n- Institusi: Jurusan Teknologi Informasi, Politeknik Negeri Malang, Jl. Soekarno-Hatta No. 9, Malang 65141.\n\nPengaduan akan ditindaklanjuti maksimal 3 (tiga) hari kerja sejak diterimanya laporan yang lengkap dan valid.'
      }
    ];
  }
}
