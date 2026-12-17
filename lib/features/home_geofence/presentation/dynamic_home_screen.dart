import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/providers/navigation_provider.dart';
import '../../../core/repositories/mock_spbn_repository.dart';
import '../../../core/security/location_security_service.dart';
import '../../../core/widgets/boarding_pass_ticket_card.dart';
import '../../../core/widgets/maritime_mesh_background.dart';
import '../../../core/widgets/motion_card.dart';
import '../../auth/providers/auth_provider.dart';
import '../../quota_qr/presentation/digital_pass_screen.dart';
import '../../settings/models/spbn_settings.dart';
import '../../settings/providers/settings_provider.dart';
import '../../siantri_solar/models/siantri_models.dart';
import '../../siantri_solar/presentation/digital_receipt_sheet.dart';
import '../../siantri_solar/providers/siantri_provider.dart';

class DynamicHomeScreen extends ConsumerStatefulWidget {
  const DynamicHomeScreen({super.key});

  @override
  ConsumerState<DynamicHomeScreen> createState() => _DynamicHomeScreenState();
}

class _DynamicHomeScreenState extends ConsumerState<DynamicHomeScreen> {
  int _selectedTabSegment = 0; // 0: Ambil Antrean, 1: Cek Kuota, 2: Info SPBN
  String _selectedSession = 'Pagi (07:00 - 09:00)';
  int _selectedLiters = 30;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final user = authState.currentUser;
    final fishermanAsync = ref.watch(fishermanProfileProvider);
    final letterAsync = ref.watch(recommendationLetterProvider);
    final activeTicket = ref.watch(activeTicketProvider);

    // Data Radar & Deteksi Geofence Otomatis (GPS Asli)
    final geofenceState = ref.watch(geofenceSecurityNotifierProvider);
    final settings = ref.watch(settingsProvider);

    // Data Ketersediaan Solar & Antrean Realtime
    final siantriState = ref.watch(siAntriProvider);
    final stationAsync = ref.watch(spbnStationProvider);

    final displayName = user?.nama ?? fishermanAsync.value?.name ?? "Moh. Syafi'i";
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 120), // Ruang untuk floating navbar
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ==========================================
            // 1. HEADER HERO MARITIM DENGAN ILUSTRASI KAPAL SUNRISE
            // ==========================================
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(34),
                bottomRight: Radius.circular(34),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/hero_harbor_sunrise.jpg',
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF071E3D).withValues(alpha: 0.85),
                            const Color(0xFF0F4C81).withValues(alpha: 0.62),
                            const Color(0xFF0D9488).withValues(alpha: 0.40),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                      top: topPadding + 16,
                      left: 22,
                      right: 22,
                      bottom: 84, // Ruang untuk overlap kartu putih
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF59E0B).withValues(alpha: 0.24),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: const Color(0xFFFBBF24).withValues(alpha: 0.65),
                                      ),
                                    ),
                                    child: Text(
                                      'Halo, $displayName',
                                      style: const TextStyle(
                                        color: Color(0xFFFEF3C7),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.3,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Siap Melaut Hari Ini?',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Tombol Lonceng Notifikasi Glassmorphic
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  const Icon(
                                    LucideIcons.bell,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                  Positioned(
                                    top: 11,
                                    right: 12,
                                    child: Container(
                                      width: 7,
                                      height: 7,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFFF59E0B),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ==========================================
            // 2. KARTU FORMULIR UTAMA (OVERLAPPING WHITE CARD)
            // ==========================================
            Transform.translate(
              offset: const Offset(0, -60),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F2B48).withValues(alpha: 0.10),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Segmented Tab Switcher (Ambil Antrean / Cek Kuota / Info SPBN)
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            _buildTabItem(0, 'Ambil Antrean'),
                            _buildTabItem(1, 'Cek Kuota'),
                            _buildTabItem(2, 'Info SPBN'),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Konten Dinamis Berdasarkan Tab Terpilih
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        switchInCurve: Curves.easeInOut,
                        switchOutCurve: Curves.easeInOut,
                        child: _selectedTabSegment == 0
                            ? _buildAmbilAntreanView(displayName)
                            : _selectedTabSegment == 1
                                ? _buildCekKuotaView(letterAsync, user, siantriState)
                                : _buildInfoSpbnView(stationAsync, siantriState),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // ==========================================
            // 3. POSTER PROMO SPBN, RADAR OTOMATIS & KETERSEDIAAN SOLAR
            // ==========================================
            Transform.translate(
              offset: const Offset(0, -45),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    // 0. BANNER INFO SPBN SOLAR SUBSIDI (KOMPOSISI PENUH & INFORMATIF)
                    MotionCard(
                      index: 0,
                      enableHover: false,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: MaritimeMeshBackground(
                          backgroundColor: const Color(0xFF0D9488),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 3.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF59E0B),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: const Text(
                                              'SOLAR SUBSIDI TEPAT SASARAN',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.7,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          const Text(
                                            'Antre Solar Cepat\nTanpa Ribet di Dermaga',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w900,
                                              height: 1.22,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Tunjukkan QR Digital saat giliran tiba di nozzle SPBN.',
                                            style: TextStyle(
                                              color: Colors.white.withValues(alpha: 0.85),
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    // Kartu Harga Subsidi Glassmorphic di Kanan
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: const Color(0xFFFBBF24).withValues(alpha: 0.50),
                                          width: 1.2,
                                        ),
                                      ),
                                      child: const Column(
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                LucideIcons.fuel,
                                                color: Color(0xFFFDE68A),
                                                size: 13,
                                              ),
                                              SizedBox(width: 4),
                                              Text(
                                                'BIO SOLAR',
                                                style: TextStyle(
                                                  color: Color(0xFFFDE68A),
                                                  fontSize: 9.5,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.6,
                                                ),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 3),
                                          Text(
                                            'Rp 6.800',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                          Text(
                                            'per Liter',
                                            style: TextStyle(
                                              color: Color(0xFFBAE6FD),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.10),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              LucideIcons.mapPin,
                                              color: Color(0xFF38BDF8),
                                              size: 13,
                                            ),
                                            SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                '1. Radius GPS',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              LucideIcons.qrCode,
                                              color: Color(0xFFFBBF24),
                                              size: 13,
                                            ),
                                            SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                '2. Scan QR',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.end,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              LucideIcons.circleCheck,
                                              color: Color(0xFF34D399),
                                              size: 13,
                                            ),
                                            SizedBox(width: 5),
                                            Flexible(
                                              child: Text(
                                                '3. Isi Solar',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // A. KARTU DETEKSI RADAR GEOFENCE OTOMATIS (GPS ASLI)
                    MotionCard(
                      index: 1,
                      enableHover: false,
                      child: _buildAutoRadarDetectionCard(
                        context,
                        ref,
                        geofenceState,
                        settings,
                      ),
                    ),

                    const SizedBox(height: 14),

                    // B. DUA KARTU RINGKASAN: KETERSEDIAAN SOLAR & INFORMASI ANTREAN
                    MotionCard(
                      index: 2,
                      enableHover: false,
                      child: Row(
                        children: [
                          // Ketersediaan Solar SPBN
                          Expanded(
                            child: _buildSolarStockCard(siantriState, stationAsync),
                          ),
                          const SizedBox(width: 12),
                          // Informasi Antrean Realtime
                          Expanded(
                            child: _buildLiveQueueInfoCard(siantriState, activeTicket),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // C. TIKET BOARDING PASS AKTIF
                    MotionCard(
                      index: 3,
                      enableHover: false,
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Text(
                                    'Tiket Antrean Aktif',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F2B48),
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: activeTicket != null
                                          ? const Color(0xFFDCFCE7)
                                          : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: activeTicket != null
                                            ? const Color(0xFF86EFAC)
                                            : const Color(0xFFE2E8F0),
                                      ),
                                    ),
                                    child: Text(
                                      activeTicket != null ? '1 Aktif' : '0 Aktif',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: activeTicket != null
                                            ? const Color(0xFF16A34A)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              GestureDetector(
                                onTap: () {
                                  ref.read(bottomNavIndexProvider.notifier).setIndex(1);
                                },
                                child: const Text(
                                  'Pantau Live Antrean',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF0284C7),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Kartu Boarding Pass Tiket atau Empty State
                          if (activeTicket != null)
                            _buildBoardingPassTicket(context, activeTicket, siantriState)
                          else
                            _buildEmptyTicketCard(context),
                        ],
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

  /// 1. Tampilan Tab Ambil Antrean (Formulir Ambil Tiket)
  Widget _buildAmbilAntreanView(String displayName) {
    return Column(
      key: const ValueKey<int>(0),
      children: [
        // Dual Box Section (SPBN Tujuan & Jumlah Diambil)
        Row(
          children: [
            // Kotak Kiri: SPBN Tujuan
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.mapPin, size: 14, color: Color(0xFF64748B)),
                        SizedBox(width: 4),
                        Text(
                          'SPBN Tujuan',
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text(
                      'SPBN',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F2B48),
                        letterSpacing: 0.5,
                      ),
                    ),
                    Text(
                      'Branta Pesisir',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFF334155),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Buka • 06:00 - 18:00',
                      style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF16A34A),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Kotak Kanan: Jumlah Diambil (Bisa diklik untuk pilih ukuran jeriken/liter)
            Expanded(
              child: InkWell(
                onTap: () => _showLitersPickerBottomSheet(context),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFE2E8F0),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'Jumlah Diambil',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(width: 3),
                          Icon(
                            LucideIcons.chevronDown,
                            size: 15,
                            color: Color(0xFF0284C7),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$_selectedLiters',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F2B48),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 3),
                          const Text(
                            'Liter',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F2B48),
                            ),
                          ),
                        ],
                      ),
                      const Text(
                        'Bio Solar Subsidi',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF334155),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Pilih Jeriken ▾',
                          style: TextStyle(
                            fontSize: 9.5,
                            color: Color(0xFF0284C7),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Baris 1: Tanggal & Sesi Waktu
        Row(
          children: [
            Expanded(
              child: _buildSelectorBox(
                icon: LucideIcons.calendar,
                label: 'Tanggal Ambil',
                value: 'Hari Ini, 28 Nov',
                hasDropdown: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildSelectorBox(
                icon: LucideIcons.clock,
                label: 'Sesi Antrean',
                value: _selectedSession,
                hasDropdown: true,
                onTap: () {
                  setState(() {
                    _selectedSession = _selectedSession.startsWith('Pagi')
                        ? 'Siang (13:00 - 15:00)'
                        : 'Pagi (07:00 - 09:00)';
                  });
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Baris 2: Kapal & Status Rekomendasi
        Row(
          children: [
            Expanded(
              child: _buildSelectorBox(
                icon: LucideIcons.ship,
                label: 'Kapal Nelayan',
                value: 'KM Bintang Laut',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildSelectorBox(
                icon: LucideIcons.badgeCheck,
                label: 'Surat Rekomendasi',
                value: 'Aktif DKP 2026',
                valueColor: const Color(0xFF16A34A),
              ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Tombol Aksi Utama (Terhubung ke Validasi GPS Asli & Saklar Admin)
        Builder(
          builder: (context) {
            final siantriState = ref.watch(siAntriProvider);
            final settings = ref.watch(settingsProvider);
            final geofenceAsync = ref.watch(geofenceSecurityNotifierProvider);
            final liveGeofence = geofenceAsync.value;
            final isAllowed = siantriState.canRegisterWithLiveGps(
              settings,
              liveGeofence,
            );
            final blockReason = siantriState.getBlockReasonWithLiveGps(
              settings,
              liveGeofence,
            );
            final isMock =
                liveGeofence?.status == GeofenceValidationStatus.mockGpsDetected;
            final isGpsLoading = geofenceAsync.isLoading &&
                settings.isGeofenceEnabled &&
                liveGeofence == null;

            String buttonLabel = 'Ambil Tiket Antrean Sekarang';
            if (!isAllowed) {
              if (isMock) {
                buttonLabel = 'Diblokir — Fake GPS Terdeteksi';
              } else if (isGpsLoading) {
                buttonLabel = 'Memindai Lokasi GPS...';
              } else if (liveGeofence?.status ==
                  GeofenceValidationStatus.outsideGeofence) {
                buttonLabel =
                    'Di Luar Radius (${liveGeofence!.formattedShortDistance})';
              } else {
                buttonLabel = 'Antrean Terkunci (Validasi GPS)';
              }
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 52,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isAllowed
                        ? () {
                            final currentActive = ref.read(activeTicketProvider);
                            if (currentActive != null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Anda sudah memiliki tiket antrean aktif (${currentActive.queueNumber})',
                                  ),
                                  backgroundColor: const Color(0xFFF59E0B),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }

                            final newTicket = ref
                                .read(siAntriProvider.notifier)
                                .registerQueue(
                                  fishermanName: displayName,
                                  recommendationNumber: 'REK-DKP-2026-084',
                                  engineTier: kBoatEngineTiers[0],
                                  requestedLiters: _selectedLiters.toDouble(),
                                );

                            ref
                                .read(activeTicketProvider.notifier)
                                .setTicket(newTicket);

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Tiket antrean #${newTicket.queueNumber} berhasil diterbitkan!',
                                ),
                                backgroundColor: AppColors.success,
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF59E0B),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: isMock
                          ? const Color(0xFFFEE2E2)
                          : const Color(0xFFE2E8F0),
                      disabledForegroundColor: isMock
                          ? AppColors.danger
                          : const Color(0xFF64748B),
                      elevation: isAllowed ? 3 : 0,
                      shadowColor:
                          const Color(0xFFF59E0B).withValues(alpha: 0.35),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isAllowed
                              ? LucideIcons.ticket
                              : (isMock
                                  ? LucideIcons.triangleAlert
                                  : LucideIcons.lock),
                          size: 20,
                          color: isAllowed
                              ? Colors.white
                              : (isMock
                                  ? AppColors.danger
                                  : const Color(0xFF64748B)),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            buttonLabel,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                              color: isAllowed
                                  ? Colors.white
                                  : (isMock
                                      ? AppColors.danger
                                      : const Color(0xFF475569)),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!isAllowed && blockReason != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isMock
                          ? const Color(0xFFFEF2F2)
                          : const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isMock
                            ? const Color(0xFFFECACA)
                            : const Color(0xFFFED7AA),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          isMock ? LucideIcons.shieldAlert : LucideIcons.info,
                          size: 14,
                          color: isMock ? AppColors.danger : AppColors.warning,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            blockReason,
                            style: TextStyle(
                              fontSize: 11,
                              color: isMock
                                  ? AppColors.danger
                                  : const Color(0xFF9A3412),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  /// 2. Tampilan Tab Cek Kuota (Rincian Alokasi Kuota Nelayan)
  Widget _buildCekKuotaView(AsyncValue letterAsync, dynamic user, SiAntriState siantriState) {
    final letter = letterAsync.value;
    final totalQuota = letter?.allocatedQuota ?? 120.0;
    final remainingQuota = letter?.remainingQuota ?? 90.0;
    final usedQuota = (totalQuota - remainingQuota).clamp(0.0, totalQuota);
    final percent = totalQuota > 0 ? (remainingQuota / totalQuota).clamp(0.0, 1.0) : 0.75;
    final barcode = letter?.barcodeNumber ?? 'REK-DKP-2026-084';

    return Column(
      key: const ValueKey<int>(1),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Kartu Sisa Kuota Nelayan
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(LucideIcons.fuel, color: Color(0xFF16A34A), size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Sisa Kuota Bulanan Solar Anda',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF166534),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${(percent * 100).toInt()}% Tersedia',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF16A34A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '${remainingQuota.toInt()}',
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF166534),
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Liter',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF166534),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'dari jatah subsidi ${totalQuota.toInt()} L bulan ini',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF15803D),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: percent,
                  minHeight: 8,
                  backgroundColor: const Color(0xFFDCFCE7),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF16A34A)),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Sudah Terpakai: ${usedQuota.toInt()} L',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF15803D),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'Sisa Bisa Dibeli: ${remainingQuota.toInt()} L',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF166534),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Grid Rincian Rekomendasi
        Row(
          children: [
            Expanded(
              child: _buildSelectorBox(
                icon: LucideIcons.fileText,
                label: 'Surat Rekomendasi DKP',
                value: barcode,
                valueColor: const Color(0xFF0F2B48),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildSelectorBox(
                icon: LucideIcons.calendarDays,
                label: 'Masa Berlaku Izin',
                value: 's/d 31 Des 2026',
                valueColor: const Color(0xFF16A34A),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Info Jatah Per Melaut & Edukasi Kuota
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(LucideIcons.circleCheck, size: 16, color: Color(0xFF16A34A)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Batas Pembelian: Maksimal 30 Liter per hari (Mesin 10 PK KM Bintang Laut).',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF334155),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Divider(color: Color(0xFFE2E8F0), height: 1),
              const SizedBox(height: 8),
              const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(LucideIcons.info, size: 16, color: Color(0xFF0284C7)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '💡 Catatan: Jatah solar subsidi ini akan terpotong otomatis setiap kali Anda selesai mengisi di SPBN, dan diisi ulang otomatis pada tanggal 1 setiap bulan.',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // ==========================================
        // DAFTAR RIWAYAT PENGISIAN & STRUK DIGITAL (DI DALAM CEK KUOTA)
        // ==========================================
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F2B48).withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(LucideIcons.receipt, color: Color(0xFF0F2B48), size: 19),
                      SizedBox(width: 8),
                      Text(
                        'Riwayat Pengisian & Struk',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F2B48),
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Bulan Ini',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Transaksi 1: 28 Nov 2026 (Terbaru)
              _buildHistoryReceiptItem(
                context: context,
                txId: 'TRX-20261128-014',
                queueNum: '#A-014',
                dateStr: '28 Nov 2026 • 08:35 WIB',
                liters: 30.0,
                fishermanName: user?.nama ?? "Moh. Syafi'i",
                boatName: 'KM Bintang Laut (< 5 GT)',
                barcode: barcode,
                quotaBefore: 120.0,
                remainingQuota: 90.0,
              ),

              const SizedBox(height: 8),

              // Transaksi 2: 21 Nov 2026
              _buildHistoryReceiptItem(
                context: context,
                txId: 'TRX-20261121-009',
                queueNum: '#A-009',
                dateStr: '21 Nov 2026 • 07:45 WIB',
                liters: 30.0,
                fishermanName: user?.nama ?? "Moh. Syafi'i",
                boatName: 'KM Bintang Laut (< 5 GT)',
                barcode: barcode,
                quotaBefore: 150.0,
                remainingQuota: 120.0,
              ),

              const SizedBox(height: 8),

              // Transaksi 3: 14 Nov 2026
              _buildHistoryReceiptItem(
                context: context,
                txId: 'TRX-20261114-003',
                queueNum: '#A-003',
                dateStr: '14 Nov 2026 • 08:10 WIB',
                liters: 30.0,
                fishermanName: user?.nama ?? "Moh. Syafi'i",
                boatName: 'KM Bintang Laut (< 5 GT)',
                barcode: barcode,
                quotaBefore: 180.0,
                remainingQuota: 150.0,
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Tombol Cek Detail di Profil
        SizedBox(
          height: 48,
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              ref.read(bottomNavIndexProvider.notifier).setIndex(2); // Pindah ke Profil
            },
            icon: const Icon(Icons.person_outline_rounded, size: 18),
            label: const Text(
              'Buka Rincian Akun & Kapal Nelayan',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0F2B48),
              side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 3. Tampilan Tab Info SPBN (Informasi Operasional & Pompa SPBN)
  Widget _buildInfoSpbnView(AsyncValue stationAsync, SiAntriState siantriState) {
    final station = stationAsync.value;
    final isOpen = station?.isOpen ?? true;
    final stock = siantriState.tankStockLiters;
    final capacity = siantriState.tankCapacityLiters;

    return Column(
      key: const ValueKey<int>(2),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Status Buka SPBN
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F9FF),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFBAE6FD)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Color(0xFF0284C7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.local_gas_station_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SPBN 54.693.01 Branta Pesisir',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F2B48),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isOpen ? 'Buka Setiap Hari • 06:00 - 18:00 WIB' : 'Tutup Sementara',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isOpen ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                      ),
                    ),
                    const Text(
                      'Dermaga Pelabuhan Branta, Pamekasan',
                      style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Dua Baris Info: Stok Tangki & Kondisi Pompa
        Row(
          children: [
            Expanded(
              child: _buildSelectorBox(
                icon: LucideIcons.droplet,
                label: 'Stok Solar Tangki',
                value: '${(stock / 1000).toStringAsFixed(1)}k / ${(capacity / 1000).toInt()}k L',
                valueColor: const Color(0xFF0F2B48),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildSelectorBox(
                icon: LucideIcons.zap,
                label: 'Dispenser Aktif',
                value: '2 Pompa Normal',
                valueColor: const Color(0xFF16A34A),
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        // Petugas Jaga
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: const Row(
            children: [
              Icon(LucideIcons.headset, size: 18, color: Color(0xFF0F2B48)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Petugas Operator: Bpk. Sugiono & Tim SPBN Branta',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF334155),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Tombol Kontak Bantuan SPBN
        SizedBox(
          height: 48,
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Layanan SPBN Branta: Siap melayani pengisian BBM solar nelayan.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: const Icon(LucideIcons.phone, size: 18),
            label: const Text(
              'Bantuan Operasional SPBN',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F2B48),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Kartu Deteksi Otomatis Radar Geofence berbasis GPS Asli
  Widget _buildAutoRadarDetectionCard(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<GeofenceSecurityState> geofenceAsync,
    SpbnSettings settings,
  ) {
    final geofence = geofenceAsync.value;
    final bool isChecking =
        geofenceAsync.isLoading ||
        geofence?.status == GeofenceValidationStatus.checking;
    final bool isGeofenceOn = settings.isGeofenceEnabled;
    final status = geofence?.status;

    Color borderColor;
    Color badgeBg;
    Color accentColor;
    IconData icon;
    String title;
    String subtitle;
    String? actionLabel;
    VoidCallback? actionCallback;

    if (isChecking && geofence == null) {
      borderColor = const Color(0xFFBFDBFE);
      badgeBg = const Color(0xFFEFF6FF);
      accentColor = const Color(0xFF2563EB);
      icon = LucideIcons.radar;
      title = 'Memindai Lokasi GPS...';
      subtitle = 'Mengukur jarak ke ${settings.spbnName}';
    } else if (!isGeofenceOn) {
      // Admin menonaktifkan pembatasan radius untuk uji jarak jauh, namun jarak GPS asli tetap ditampilkan
      borderColor = const Color(0xFFBFDBFE);
      badgeBg = const Color(0xFFEFF6FF);
      accentColor = const Color(0xFF1D4ED8);
      icon = LucideIcons.shieldOff;
      title = 'Mode Uji Jarak Jauh (Admin)';
      if (geofence != null && geofence.hasPosition) {
        final acc = (geofence.accuracy ?? 0).toStringAsFixed(0);
        subtitle =
            'Jarak GPS asli: ${geofence.formattedShortDistance} • Akurasi ±$acc m • Radius bebas';
      } else {
        subtitle =
            'Pembatasan radius dimatikan oleh Admin • Pendaftaran antrean dibuka';
      }
    } else if (status == GeofenceValidationStatus.mockGpsDetected) {
      borderColor = const Color(0xFFFECACA);
      badgeBg = const Color(0xFFFEE2E2);
      accentColor = AppColors.danger;
      icon = LucideIcons.triangleAlert;
      title = 'Fake GPS Terdeteksi (Diblokir)';
      subtitle = 'Matikan aplikasi lokasi palsu untuk membuka akses antrean.';
    } else if (status == GeofenceValidationStatus.serviceDisabled) {
      borderColor = const Color(0xFFFED7AA);
      badgeBg = const Color(0xFFFEF3C7);
      accentColor = const Color(0xFFD97706);
      icon = LucideIcons.mapPinOff;
      title = 'GPS Perangkat Nonaktif';
      subtitle = 'Aktifkan layanan lokasi (GPS) pada HP Anda.';
      actionLabel = 'Aktifkan';
      actionCallback = () async {
        await ref.read(locationSecurityServiceProvider).openLocationSettings();
      };
    } else if (status == GeofenceValidationStatus.permissionDenied) {
      borderColor = const Color(0xFFFECACA);
      badgeBg = const Color(0xFFFEE2E2);
      accentColor = AppColors.danger;
      icon = LucideIcons.shieldAlert;
      title = 'Izin Lokasi Ditolak';
      subtitle = 'Izinkan akses lokasi presisi agar jarak SPBN terverifikasi.';
      actionLabel = 'Izinkan';
      actionCallback = () async {
        final granted =
            await ref.read(locationSecurityServiceProvider).checkPermission();
        if (!granted) {
          await ref.read(locationSecurityServiceProvider).openAppSettings();
        }
        await ref
            .read(geofenceSecurityNotifierProvider.notifier)
            .refreshLocation();
      };
    } else if (status == GeofenceValidationStatus.accuracyTooLow) {
      borderColor = const Color(0xFFFED7AA);
      badgeBg = const Color(0xFFFEF3C7);
      accentColor = const Color(0xFFD97706);
      icon = LucideIcons.wifiOff;
      final acc = (geofence?.accuracy ?? 0).toStringAsFixed(0);
      title = 'Akurasi GPS Lemah (±$acc m)';
      subtitle = geofence?.hasPosition == true
          ? 'Jarak ${geofence!.formattedShortDistance} • Pindah ke ruang terbuka (≤ 35 m)'
          : 'Batas galat maksimal 35 m • Berpindah ke ruang terbuka';
    } else if (status == GeofenceValidationStatus.validInside &&
        geofence != null) {
      borderColor = const Color(0xFFBBF7D0);
      badgeBg = const Color(0xFFDCFCE7);
      accentColor = const Color(0xFF16A34A);
      icon = LucideIcons.radar;
      final acc = (geofence.accuracy ?? 0).toStringAsFixed(0);
      title = 'Dalam Radius SPBN (${geofence.formattedShortDistance})';
      subtitle =
          'GPS terverifikasi • Akurasi ±$acc m • Batas ${settings.radiusMeters.toStringAsFixed(0)} m';
    } else if (status == GeofenceValidationStatus.outsideGeofence &&
        geofence != null) {
      borderColor = const Color(0xFFFED7AA);
      badgeBg = const Color(0xFFFEF3C7);
      accentColor = const Color(0xFFD97706);
      icon = LucideIcons.mapPinOff;
      final acc = (geofence.accuracy ?? 0).toStringAsFixed(0);
      title = 'Di Luar Radius (${geofence.formattedShortDistance})';
      subtitle =
          'Batas ${settings.radiusMeters.toStringAsFixed(0)} m • Akurasi ±$acc m • Menuju dermaga';
    } else {
      borderColor = const Color(0xFFE2E8F0);
      badgeBg = const Color(0xFFF1F5F9);
      accentColor = const Color(0xFF475569);
      icon = LucideIcons.locateOff;
      title = 'Sinyal GPS Belum Terkunci';
      subtitle = geofence?.message ?? 'Tekan segarkan untuk memindai posisi GPS.';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2B48).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: badgeBg, shape: BoxShape.circle),
            child: Icon(icon, color: accentColor, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: accentColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          if (actionLabel != null && actionCallback != null)
            TextButton(
              onPressed: actionCallback,
              style: TextButton.styleFrom(
                foregroundColor: accentColor,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
              ),
              child: Text(
                actionLabel,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          IconButton(
            tooltip: 'Segarkan GPS',
            onPressed: isChecking
                ? null
                : () {
                    ref
                        .read(geofenceSecurityNotifierProvider.notifier)
                        .refreshLocation();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Memindai ulang sinyal GPS perangkat...'),
                        duration: Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
            icon: isChecking
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    LucideIcons.rotateCw,
                    size: 20,
                    color: Color(0xFF0F2B48),
                  ),
          ),
        ],
      ),
    );
  }

  /// Kartu Informasi Ketersediaan Stok Solar
  Widget _buildSolarStockCard(SiAntriState siantri, AsyncValue stationAsync) {
    final stock = siantri.tankStockLiters;
    final capacity = siantri.tankCapacityLiters;
    final bool available = siantri.isAvailable;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2B48).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(LucideIcons.fuel, size: 16, color: Color(0xFFD97706)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: available ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  available ? 'Tersedia' : 'Habis',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: available ? const Color(0xFF16A34A) : const Color(0xFFDC2626),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Stok Solar SPBN',
            style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            '${(stock / 1000).toStringAsFixed(1)}k L',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F2B48),
            ),
          ),
          Text(
            'Kapasitas ${(capacity / 1000).toInt()}k Liter',
            style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }

  /// Kartu Informasi Antrean SPBN Realtime
  Widget _buildLiveQueueInfoCard(SiAntriState siantri, SiAntriTicket? activeTicket) {
    final waiting = siantri.liveQueues.where((q) => q.isWaiting).length;
    final serving = siantri.currentServingQueue?.queueNumber ?? 'Kosong';

    String myTurnText = 'Sedang layani: $serving';
    Color myTurnColor = const Color(0xFF64748B);

    if (activeTicket != null) {
      final myIndex = siantri.liveQueues.indexWhere((q) => q.queueNumber == activeTicket.queueNumber);
      final servingIndex = siantri.liveQueues.indexWhere((q) => q.isServing);
      if (myIndex != -1 && servingIndex != -1) {
        if (myIndex == servingIndex) {
          myTurnText = 'GILIRAN ANDA SEKARANG!';
          myTurnColor = const Color(0xFF16A34A);
        } else if (myIndex == servingIndex + 1) {
          myTurnText = 'Giliran Anda berikutnya!';
          myTurnColor = const Color(0xFFD97706);
        } else if (myIndex > servingIndex) {
          final ahead = myIndex - servingIndex;
          myTurnText = 'Sisa $ahead kapal di depan Anda';
          myTurnColor = const Color(0xFF0284C7);
        }
      } else {
        myTurnText = 'Tiket Anda: #${activeTicket.queueNumber}';
        myTurnColor = const Color(0xFF0284C7);
      }
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2B48).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(LucideIcons.users, size: 16, color: Color(0xFF0284C7)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Live SPBN',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0284C7),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Antrean Nelayan',
            style: TextStyle(fontSize: 11, color: Color(0xFF64748B), fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            '$waiting Kapal',
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F2B48),
            ),
          ),
          Text(
            myTurnText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: myTurnColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem(int index, String title) {
    final isSelected = _selectedTabSegment == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTabSegment = index;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected ? const Color(0xFF0F2B48) : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }

  /// Modal Bottom Sheet untuk memilih jumlah solar (ukuran jeriken)
  void _showLitersPickerBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Icon(LucideIcons.fuel, color: Color(0xFF0F2B48), size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Pilih Jumlah Solar (Liter)',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F2B48),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Batas maksimal per hari untuk mesin 10 PK adalah 30 Liter.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 16),
                _buildLiterOptionTile(
                  liters: 15,
                  title: '15 Liter',
                  subtitle: '1 Jeriken Sedang',
                  ctx: ctx,
                ),
                const SizedBox(height: 10),
                _buildLiterOptionTile(
                  liters: 20,
                  title: '20 Liter',
                  subtitle: '1 Jeriken Besar',
                  ctx: ctx,
                ),
                const SizedBox(height: 10),
                _buildLiterOptionTile(
                  liters: 30,
                  title: '30 Liter (Jatah Penuh)',
                  subtitle: '2 Jeriken • Batas Maksimal Harian',
                  isRecommended: true,
                  ctx: ctx,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLiterOptionTile({
    required int liters,
    required String title,
    required String subtitle,
    required BuildContext ctx,
    bool isRecommended = false,
  }) {
    final isSelected = _selectedLiters == liters;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedLiters = liters;
        });
        Navigator.pop(ctx);
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
              color: isSelected ? const Color(0xFF16A34A) : const Color(0xFF94A3B8),
              size: 20,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? const Color(0xFF166534) : const Color(0xFF0F2B48),
                        ),
                      ),
                      if (isRecommended) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Jatah Penuh',
                            style: TextStyle(
                              fontSize: 9.5,
                              color: Color(0xFF16A34A),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  ),
                ],
              ),
            ),
            Text(
              '$liters L',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: isSelected ? const Color(0xFF166534) : const Color(0xFF475569),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryReceiptItem({
    required BuildContext context,
    required String txId,
    required String queueNum,
    required String dateStr,
    required double liters,
    required String fishermanName,
    required String boatName,
    required String barcode,
    required double quotaBefore,
    required double remainingQuota,
  }) {
    return InkWell(
      onTap: () {
        DigitalReceiptSheet.show(
          context,
          transactionId: txId,
          queueNumber: queueNum,
          fishermanName: fishermanName,
          boatName: boatName,
          recommendationNumber: barcode,
          liters: liters,
          quotaBefore: quotaBefore,
          remainingQuota: remainingQuota,
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF16A34A), size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        queueNum,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F2B48),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '• ${liters.toInt()} L Bio Solar',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF166534),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    dateStr,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF0F2B48),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.receipt, color: Colors.white, size: 12),
                  SizedBox(width: 4),
                  Text(
                    'Struk',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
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

  Widget _buildSelectorBox({
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    bool hasDropdown = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 13, color: const Color(0xFF64748B)),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: valueColor ?? const Color(0xFF0F2B48),
                    ),
                  ),
                ),
                if (hasDropdown)
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: Color(0xFF64748B),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Membangun tiket antrean bergaya boarding pass (dengan cutouts & barcode seperti di foto)
  Widget _buildBoardingPassTicket(
    BuildContext context,
    SiAntriTicket ticket,
    SiAntriState siantriState,
  ) {
    final queueNumber = ticket.queueNumber;

    // Hitung posisi giliran antrean
    final queues = siantriState.liveQueues;
    final servingIndex = queues.indexWhere((q) => q.isServing);
    final myIndex = queues.indexWhere((q) => q.queueNumber == queueNumber);

    bool isMyTurn = false;
    int queuesAhead = 0;
    if (myIndex != -1) {
      if (servingIndex != -1 && myIndex == servingIndex) {
        isMyTurn = true;
        queuesAhead = 0;
      } else if (servingIndex != -1 && myIndex > servingIndex) {
        queuesAhead = myIndex - servingIndex;
      } else {
        queuesAhead = myIndex;
      }
    }

    void openQrPass() {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => const SizedBox(
          height: 550,
          child: DigitalPassScreen(),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tiket Boarding Pass Horizontal (Model Split dengan QR di Kanan)
        BoardingPassTicketCard(
          ticket: ticket,
          isMyTurn: isMyTurn,
          queuesAhead: queuesAhead,
          onQrTap: openQrPass,
        ),

        const SizedBox(height: 10),

        // Tombol Aksi Cepat di Bawah Tiket: Buka Pas QR & Batalkan
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: openQrPass,
                icon: const Icon(LucideIcons.maximize2, size: 15),
                label: const Text(
                  'Perbesar Pas QR',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0D9488),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: () => _confirmCancelTicket(context, ticket),
              icon: const Icon(LucideIcons.circleX, size: 15),
              label: const Text(
                'Batalkan',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFDC2626),
                side: const BorderSide(color: Color(0xFFFCA5A5)),
                backgroundColor: const Color(0xFFFEF2F2),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Tampilan saat belum ada tiket antrean aktif
  Widget _buildEmptyTicketCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2B48).withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              LucideIcons.ticket,
              size: 32,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Belum Ada Tiket Antrean Aktif',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2B48),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Silakan pilih jumlah liter pada formulir di atas dan tekan "Ambil Tiket Antrean Sekarang" untuk mendapatkan nomor antrean SPBN.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  /// Konfirmasi pembatalan tiket antrean aktif
  void _confirmCancelTicket(BuildContext context, SiAntriTicket ticket) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFFEE2E2),
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.triangleAlert, color: Color(0xFFDC2626), size: 20),
            ),
            const SizedBox(width: 10),
            const Text('Batalkan Antrean?', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Text(
          'Nomor antrean #${ticket.queueNumber} (${ticket.requestedLiters.toInt()} L) akan dihapus dari antrean SPBN. Anda dapat mengambil antrean baru kapan saja.',
          style: const TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Kembali', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(activeTicketProvider.notifier).clearTicket();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Tiket antrean berhasil dibatalkan.'),
                  backgroundColor: Color(0xFFDC2626),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Ya, Batalkan', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
