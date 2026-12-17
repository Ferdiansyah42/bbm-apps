import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_card.dart';
import '../../auth/providers/auth_provider.dart';
import '../../settings/models/spbn_settings.dart';
import '../../settings/presentation/settings_screen.dart';
import '../../settings/providers/settings_provider.dart';
import '../../siantri_solar/models/siantri_models.dart';
import '../../siantri_solar/presentation/digital_receipt_sheet.dart';
import '../../siantri_solar/providers/siantri_provider.dart';

class OperatorPanelScreen extends ConsumerStatefulWidget {
  const OperatorPanelScreen({super.key});

  @override
  ConsumerState<OperatorPanelScreen> createState() => _OperatorPanelScreenState();
}

class _OperatorPanelScreenState extends ConsumerState<OperatorPanelScreen> {
  final _verifyController = TextEditingController();
  final _historySearchController = TextEditingController();
  Map<String, dynamic>? _verificationResult;
  int _selectedTab = 0; // 0: Dispenser, 1: Tangki & Status, 2: Riwayat
  String _historyQuery = '';

  @override
  void dispose() {
    _verifyController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  void _checkTicketValidity(SiAntriState state, [String? explicitQuery]) {
    final query = (explicitQuery ?? _verifyController.text).trim().toUpperCase();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(LucideIcons.info, color: Colors.white, size: 18),
              SizedBox(width: 8),
              Text('Ketik atau pindai nomor antrean (SLR-XXX) / DKP'),
            ],
          ),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    _verifyController.text = query;

    // Bersihkan format QR jika membawa prefix SIANTRI-SPBN-MADURA:SLR-00X:REK-XXX:LITER
    String cleanCode = query;
    if (query.startsWith('SIANTRI-SPBN-MADURA:')) {
      final parts = query.split(':');
      if (parts.length >= 2) {
        cleanCode = parts[1].toUpperCase();
      }
    }

    // 1. Cari di live queues
    final inLive = state.liveQueues.where(
      (q) =>
          q.queueNumber.toUpperCase() == cleanCode ||
          q.recommendationNumber.toUpperCase().contains(cleanCode),
    ).firstOrNull;

    // 2. Cari di tiket aktif pengguna
    final active = (state.currentTicket != null &&
            (state.currentTicket!.queueNumber.toUpperCase() == cleanCode ||
                state.currentTicket!.recommendationNumber.toUpperCase().contains(cleanCode)))
        ? state.currentTicket
        : null;

    // 3. Cari di riwayat selesai hari ini
    final inHistory = state.completedTransactions.where(
      (t) =>
          t.queueNumber.toUpperCase() == cleanCode ||
          t.recommendationNumber.toUpperCase().contains(cleanCode),
    ).firstOrNull;

    if (inLive != null) {
      final engineMax = _getMaxQuotaForEngine(inLive.engineName);
      final isAnomaly = inLive.liters > engineMax;
      setState(() {
        _verificationResult = {
          'isValid': true,
          'statusText': inLive.isServing ? 'Sedang Dilayani di Nozzle' : 'Menunggu di Dermaga',
          'queueNumber': inLive.queueNumber,
          'fishermanName': inLive.fishermanName,
          'recommendation': inLive.recommendationNumber,
          'engineName': inLive.engineName,
          'liters': inLive.liters,
          'isAnomaly': isAnomaly,
          'anomalyScore': isAnomaly ? 0.89 : 0.08,
          'anomalyMessage': isAnomaly
              ? 'Peringatan: Permintaan ${inLive.liters.toInt()}L melebihi kuota wajar ${inLive.engineName} ($engineMax L)!'
              : 'Verifikasi Valid: Kuota sesuai rekomendasi DKP & kapasitas kapal.',
        };
      });
    } else if (active != null) {
      final engineMax = active.engineTier.maxQuotaLiters;
      final isAnomaly = active.requestedLiters > engineMax;
      setState(() {
        _verificationResult = {
          'isValid': true,
          'statusText': 'Terdaftar Aktif (Mode Nelayan)',
          'queueNumber': active.queueNumber,
          'fishermanName': active.fishermanName,
          'recommendation': active.recommendationNumber,
          'engineName': active.engineTier.name,
          'liters': active.requestedLiters,
          'isAnomaly': isAnomaly,
          'anomalyScore': isAnomaly ? 0.89 : 0.08,
          'anomalyMessage': isAnomaly
              ? 'Peringatan: Permintaan melebihi kuota mesin kapal!'
              : 'Verifikasi Valid: Tiket aktif dan siap dilayani.',
        };
      });
    } else if (inHistory != null) {
      setState(() {
        _verificationResult = {
          'isValid': true,
          'statusText': 'Sudah Selesai Diisi Hari Ini',
          'queueNumber': inHistory.queueNumber,
          'fishermanName': inHistory.fishermanName,
          'recommendation': inHistory.recommendationNumber,
          'engineName': inHistory.engineName,
          'liters': inHistory.liters,
          'isAnomaly': false,
          'anomalyScore': 0.02,
          'anomalyMessage': 'Transaksi telah selesai diverifikasi pada ${inHistory.formattedTime}.',
        };
      });
    } else {
      setState(() {
        _verificationResult = {
          'isValid': false,
          'message': 'Tiket atau Barcode "$cleanCode" tidak ditemukan di SPBN ini.',
        };
      });
    }
  }

  double _getMaxQuotaForEngine(String engineName) {
    for (final tier in kBoatEngineTiers) {
      if (engineName.contains(tier.name) || tier.name.contains(engineName)) {
        return tier.maxQuotaLiters;
      }
    }
    return 60.0;
  }

  void _completeServing() {
    final tx = ref.read(siAntriProvider.notifier).completeCurrentServing();
    if (tx != null) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(LucideIcons.circleCheck, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Pengisian ${tx.liters.toInt()} L untuk ${tx.fishermanName} (${tx.queueNumber}) selesai!',
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  void _skipServing() {
    final skipped = ref.read(siAntriProvider.notifier).skipCurrentServing();
    if (skipped != null) {
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(LucideIcons.stepForward, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Antrean ${skipped.queueNumber} dilewati. Kapal berikutnya dimajukan.'),
              ),
            ],
          ),
          backgroundColor: const Color(0xFFD97706),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  void _addStock([double liters = 4000.0]) {
    ref.read(siAntriProvider.notifier).addTankStock(liters);
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(LucideIcons.truck, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Bongkar tangki sukses! Saldo solar SPBN bertambah +${AppFormatters.formatNumber(liters)} Liter.',
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0D9488),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _openQrCameraScanner(BuildContext context, SiAntriState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _QrScannerModal(
        liveQueues: state.liveQueues,
        activeTicket: state.currentTicket,
        onCodeScanned: (scanned) {
          _checkTicketValidity(state, scanned);
        },
      ),
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Selamat Pagi';
    if (hour >= 11 && hour < 15) return 'Selamat Siang';
    if (hour >= 15 && hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  Color _getStatusColor(SolarAvailabilityStatus status) {
    switch (status) {
      case SolarAvailabilityStatus.available:
        return const Color(0xFF10B981);
      case SolarAvailabilityStatus.runningLow:
        return const Color(0xFFF59E0B);
      case SolarAvailabilityStatus.empty:
        return const Color(0xFFEF4444);
      case SolarAvailabilityStatus.tankerOtw:
        return const Color(0xFF0284C7);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(siAntriProvider);
    final settings = ref.watch(settingsProvider);
    final serving = state.currentServingQueue;
    final waitingQueues = state.liveQueues.where((q) => !q.isServing).toList();
    final topPadding = MediaQuery.of(context).padding.top;
    final statusColor = _getStatusColor(state.solarStatus);

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openQrCameraScanner(context, state),
        backgroundColor: const Color(0xFFF59E0B),
        foregroundColor: Colors.white,
        elevation: 4,
        icon: const Icon(LucideIcons.scanQrCode, size: 20),
        label: const Text(
          'Scan QR',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 96),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ==========================================
            // 1. HEADER HERO DINAMIS ADMIN SPBN (FOTO KAPAL SUNRISE)
            // ==========================================
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(32),
                bottomRight: Radius.circular(32),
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
                            const Color(0xFF071E3D).withValues(alpha: 0.88),
                            const Color(0xFF0F4C81).withValues(alpha: 0.68),
                            const Color(0xFF0D9488).withValues(alpha: 0.45),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.only(
                      top: topPadding + 14,
                      left: 20,
                      right: 16,
                      bottom: 76,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(LucideIcons.fuel, size: 12, color: Colors.white),
                                  const SizedBox(width: 5),
                                  Text(
                                    state.solarStatus.label,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  tooltip: 'Pengaturan Geofence',
                                  icon: Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.16),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      LucideIcons.sliders,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                                    );
                                  },
                                ),
                                IconButton(
                                  tooltip: 'Keluar / Logout',
                                  icon: Container(
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEF4444).withValues(alpha: 0.25),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      LucideIcons.logOut,
                                      size: 18,
                                      color: Color(0xFFFECACA),
                                    ),
                                  ),
                                  onPressed: () => _showLogoutDialog(context),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          '${_getGreeting()}, Admin SPBN',
                          style: const TextStyle(
                            color: Color(0xFFFEF3C7),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          settings.spbnName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ==========================================
            // 2. KARTU METRIK LIVE & TAB DINAMIS (OVERLAPPING)
            // ==========================================
            Transform.translate(
              offset: const Offset(0, -56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Kartu Ringkas Tangki + 3 Metrik Live
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F2B48).withValues(alpha: 0.09),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Sisa Stok Tangki Solar',
                                    style: TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  RichText(
                                    text: TextSpan(
                                      children: [
                                        TextSpan(
                                          text: '${AppFormatters.formatNumber(state.tankStockLiters)} L ',
                                          style: const TextStyle(
                                            color: Color(0xFF0F172A),
                                            fontSize: 22,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                        TextSpan(
                                          text: '/ ${AppFormatters.formatNumber(state.tankCapacityLiters)} L',
                                          style: const TextStyle(
                                            color: Color(0xFF94A3B8),
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF0D9488).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${(state.tankPercentage * 100).toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    color: Color(0xFF0D9488),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: state.tankPercentage,
                              minHeight: 8,
                              backgroundColor: const Color(0xFFE2E8F0),
                              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0D9488)),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _buildMiniMetricBox(
                                  label: 'Di Nozzle',
                                  value: serving?.queueNumber ?? 'Standby',
                                  color: const Color(0xFF0D9488),
                                  icon: LucideIcons.fuel,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildMiniMetricBox(
                                  label: 'Menunggu',
                                  value: '${state.waitingQueueCount} Kapal',
                                  color: const Color(0xFFF59E0B),
                                  icon: LucideIcons.ship,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildMiniMetricBox(
                                  label: 'Tersalur',
                                  value: '${state.totalLitersDispensedToday.toInt()} L',
                                  color: const Color(0xFF10B981),
                                  icon: LucideIcons.droplets,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          // Segmented Tab Switcher Dinamis
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              children: [
                                _buildOperatorTab(0, 'Dispenser', LucideIcons.fuel),
                                _buildOperatorTab(1, 'Tangki', LucideIcons.sliders),
                                _buildOperatorTab(2, 'Riwayat', LucideIcons.receipt),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Kartu Kontrol Cepat Geofencing GPS (Khusus Admin/Operator)
                    _buildAdminGeofenceControlCard(context, settings),

                    const SizedBox(height: 14),

                    // ==========================================
                    // 3. KONTEN DINAMIS SESUAI TAB AKTIF
                    // ==========================================
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: _selectedTab == 0
                          ? Column(
                              key: const ValueKey<int>(0),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                MotionCard(
                                  index: 1,
                                  child: _buildDispenserControlCard(context, serving),
                                ),
                                const SizedBox(height: 14),
                                MotionCard(
                                  index: 2,
                                  enableHover: false,
                                  child: _buildQuickVerificationCard(context, state),
                                ),
                                if (waitingQueues.isNotEmpty) ...[
                                  const SizedBox(height: 14),
                                  MotionCard(
                                    index: 3,
                                    child: _buildWaitingQueuesCard(context, waitingQueues),
                                  ),
                                ],
                              ],
                            )
                          : _selectedTab == 1
                              ? Column(
                                  key: const ValueKey<int>(1),
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    MotionCard(
                                      index: 1,
                                      child: _buildTankManagementCard(context, state),
                                    ),
                                  ],
                                )
                              : Column(
                                  key: const ValueKey<int>(2),
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    MotionCard(
                                      index: 1,
                                      child: _buildCompletedTransactionsCard(context, state),
                                    ),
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

  /// Kartu Kontrol Cepat Hidup/Matikan Geofencing GPS Khusus Admin
  Widget _buildAdminGeofenceControlCard(
    BuildContext context,
    SpbnSettings settings,
  ) {
    final bool isOn = settings.isGeofenceEnabled;
    final Color accentColor =
        isOn ? const Color(0xFF0D9488) : const Color(0xFF2563EB);
    final Color bgColor =
        isOn ? const Color(0xFFF0FDFA) : const Color(0xFFEFF6FF);
    final Color borderColor =
        isOn ? const Color(0xFF99F6E4) : const Color(0xFFBFDBFE);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isOn ? LucideIcons.radar : LucideIcons.shieldOff,
              color: accentColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOn
                      ? 'Validasi GPS Geofence: AKTIF'
                      : 'Validasi GPS Geofence: NONAKTIF',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isOn
                      ? 'Nelayan wajib ≤ ${settings.radiusMeters.toStringAsFixed(0)} m & bukan Fake GPS'
                      : 'Mode uji jarak jauh aktif (bisa daftar dari kampus/luar radius)',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Atur Titik Koordinat & Radius',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
            icon: Icon(LucideIcons.mapPin, size: 18, color: accentColor),
          ),
          Switch(
            value: isOn,
            activeThumbColor: accentColor,
            onChanged: (value) {
              ref.read(settingsProvider.notifier).setGeofenceEnabled(value);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    value
                        ? 'Geofencing GPS DIAKTIFKAN. Nelayan wajib berada dalam radius ${settings.radiusMeters.toStringAsFixed(0)} m.'
                        : 'Geofencing GPS DIMATIKAN (Mode Uji Jarak Jauh). Nelayan dapat mendaftar dari luar radius.',
                  ),
                  backgroundColor: value ? AppColors.success : AppColors.info,
                  behavior: SnackBarBehavior.floating,
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMiniMetricBox({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildOperatorTab(int index, String label, IconData icon) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF0D9488) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? Colors.white : const Color(0xFF64748B),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? Colors.white : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(LucideIcons.logOut, color: AppColors.danger, size: 22),
            SizedBox(width: 10),
            Text('Keluar Akun Operator?', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: const Text(
          'Anda akan dialihkan kembali ke layar login utama.',
          style: TextStyle(fontSize: 13.5, color: Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authNotifierProvider.notifier).logout();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // WIDGET 2: KARTU KONTROL DISPENSER
  // ==========================================
  Widget _buildDispenserControlCard(BuildContext context, LiveQueueItem? serving) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(LucideIcons.fuel, color: Color(0xFF0F766E), size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Kontrol Dispenser Nozzle',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: serving != null
                      ? const Color(0xFF10B981).withValues(alpha: 0.15)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: serving != null
                            ? const Color(0xFF10B981)
                            : const Color(0xFF94A3B8),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      serving != null ? 'NOZZLE ON' : 'STANDBY',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: serving != null
                            ? const Color(0xFF047857)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 24),

          if (serving != null) ...[
            // Banner Nomor Antrean
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF0D9488),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0D9488).withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'KAPAL SEDANG DIISI',
                        style: TextStyle(
                          color: Color(0xFFCCFBF1),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        serving.queueNumber,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${serving.liters.toInt()} LITER',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F766E),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Rincian Nelayan
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  _buildKeyValueRow('Nama Nelayan', serving.fishermanName, icon: LucideIcons.user),
                  const SizedBox(height: 8),
                  _buildKeyValueRow('Surat Rekomendasi DKP', serving.recommendationNumber, icon: LucideIcons.fileText),
                  const SizedBox(height: 8),
                  _buildKeyValueRow('Kapasitas Mesin', serving.engineName, icon: LucideIcons.ship),
                  const SizedBox(height: 8),
                  _buildKeyValueRow(
                    'Volume Diisi',
                    '${serving.liters.toInt()} Liter Solar Subsidi',
                    icon: LucideIcons.droplets,
                    isHighlight: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Tombol Aksi Operator
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: _completeServing,
                    icon: const Icon(LucideIcons.circleCheck, size: 18),
                    label: const Text(
                      'Verifikasi & Selesai',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      elevation: 2,
                      shadowColor: const Color(0xFF10B981).withValues(alpha: 0.35),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: _skipServing,
                    icon: const Icon(LucideIcons.stepForward, size: 17),
                    label: const Text(
                      'Lewati',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFD97706),
                      side: const BorderSide(color: Color(0xFFF59E0B), width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
              alignment: Alignment.center,
              child: const Column(
                children: [
                  Icon(LucideIcons.clock, size: 36, color: Color(0xFF94A3B8)),
                  SizedBox(height: 8),
                  Text(
                    'Nozzle Standby',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Tidak ada perahu yang sedang merapat ke nozzle. Scan QR nelayan di bawah atau panggil antrean berikutnya.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.3),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // WIDGET 3: KARTU VERIFIKASI CEPAT / KAMERA SCANNER QR
  // ==========================================
  Widget _buildQuickVerificationCard(BuildContext context, SiAntriState state) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(LucideIcons.scanLine, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Verifikasi Cepat Tiket / QR Code',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Gunakan kamera smartphone petugas atau ketik kode tiket untuk memverifikasi kuota & anomali.',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),

          // Tombol Buka Kamera Scanner QR Interaktif (Solid Amber Cerah)
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => _openQrCameraScanner(context, state),
              icon: const Icon(LucideIcons.scanQrCode, size: 20),
              label: const Text(
                'Pindai QR Nelayan (Kamera)',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF59E0B),
                foregroundColor: Colors.white,
                elevation: 2,
                shadowColor: const Color(0xFFF59E0B).withValues(alpha: 0.30),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Input Manual Cadangan
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: TextField(
                    controller: _verifyController,
                    textCapitalization: TextCapitalization.characters,
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                    decoration: const InputDecoration(
                      hintText: 'Atau ketik: SLR-001 / REK-DKP',
                      hintStyle: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                      prefixIcon: Icon(LucideIcons.search, size: 18, color: Color(0xFF64748B)),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    ),
                    onSubmitted: (val) => _checkTicketValidity(state, val),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: () => _checkTicketValidity(state),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0284C7),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: const Text('Cek', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),

          // Hasil Verifikasi Tiket
          if (_verificationResult != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _verificationResult!['isValid'] == true
                    ? (_verificationResult!['isAnomaly'] == true
                        ? const Color(0xFFFEF2F2)
                        : const Color(0xFFF0FDF4))
                    : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _verificationResult!['isValid'] == true
                      ? (_verificationResult!['isAnomaly'] == true
                          ? const Color(0xFFF87171)
                          : const Color(0xFF86EFAC))
                      : const Color(0xFFFCD34D),
                ),
              ),
              child: _verificationResult!['isValid'] == true
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _verificationResult!['isAnomaly'] == true
                                  ? LucideIcons.triangleAlert
                                  : LucideIcons.circleCheck,
                              color: _verificationResult!['isAnomaly'] == true
                                  ? AppColors.danger
                                  : AppColors.success,
                              size: 19,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${_verificationResult!['queueNumber']} • ${_verificationResult!['statusText']}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                  color: _verificationResult!['isAnomaly'] == true
                                      ? AppColors.danger
                                      : const Color(0xFF166534),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Nelayan: ${_verificationResult!['fishermanName']} | Rekomendasi: ${_verificationResult!['recommendation']}',
                          style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_verificationResult!['engineName']} • Permintaan: ${_verificationResult!['liters'].toInt()} L',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        const Divider(height: 14),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: _verificationResult!['isAnomaly'] == true
                                    ? const Color(0xFFEF4444)
                                    : const Color(0xFF10B981),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Score: ${_verificationResult!['anomalyScore']}',
                                style: const TextStyle(fontSize: 10.5, color: Colors.white, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _verificationResult!['anomalyMessage'],
                                style: TextStyle(
                                  fontSize: 11,
                                  color: _verificationResult!['isAnomaly'] == true
                                      ? const Color(0xFF991B1B)
                                      : const Color(0xFF166534),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Tombol Aksi Langsung jika tiket menunggu
                        if (_verificationResult!['statusText'].toString().contains('Menunggu')) ...[
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                final qNum = _verificationResult!['queueNumber'];
                                ref.read(siAntriProvider.notifier).serveSpecificQueue(qNum);
                                setState(() {
                                  _verificationResult = null;
                                  _verifyController.clear();
                                });
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Kapal $qNum sekarang diposisikan di Nozzle Dispenser!'),
                                    backgroundColor: AppColors.success,
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              },
                              icon: const Icon(LucideIcons.play, size: 16),
                              label: const Text('Layani di Nozzle Sekarang'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F766E),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ),
                        ],
                      ],
                    )
                  : Text(
                      _verificationResult!['message'],
                      style: const TextStyle(fontSize: 12.5, color: Color(0xFFB45309)),
                    ),
            ),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // WIDGET 4: DAFTAR ANTREAN MENUNGGU (WAITING QUEUE)
  // ==========================================
  Widget _buildWaitingQueuesCard(BuildContext context, List<LiveQueueItem> waitingQueues) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(LucideIcons.ship, color: Color(0xFF0284C7), size: 19),
                  SizedBox(width: 8),
                  Text(
                    'Kapal Menunggu Giliran',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${waitingQueues.length} Kapal',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0369A1),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: waitingQueues.length,
            separatorBuilder: (_, _) => const Divider(height: 14),
            itemBuilder: (context, index) {
              final queue = waitingQueues[index];
              return Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      queue.queueNumber,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        color: Color(0xFF0F2B48),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          queue.fishermanName,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                        ),
                        Text(
                          '${queue.engineName} • ${queue.liters.toInt()} L',
                          style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      ref.read(siAntriProvider.notifier).serveSpecificQueue(queue.queueNumber);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Kapal ${queue.queueNumber} dimajukan ke Nozzle Dispenser!'),
                          backgroundColor: AppColors.success,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      side: const BorderSide(color: Color(0xFF0284C7)),
                    ),
                    child: const Text('Layani', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ==========================================
  // WIDGET 5: MANAJEMEN STOK TANGKI SPBN
  // ==========================================
  Widget _buildTankManagementCard(BuildContext context, SiAntriState state) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(LucideIcons.sliders, color: AppColors.primary, size: 20),
              SizedBox(width: 8),
              Text(
                'Manajemen Status & Saldo Tangki SPBN',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Ubah status ketersediaan solar yang langsung tampil pada layar nelayan:',
            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),

          // Pilihan Status Ketersediaan
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: SolarAvailabilityStatus.values.map((status) {
              final isSelected = state.solarStatus == status;
              Color chipColor;
              switch (status) {
                case SolarAvailabilityStatus.available:
                  chipColor = const Color(0xFF10B981);
                  break;
                case SolarAvailabilityStatus.runningLow:
                  chipColor = const Color(0xFFF59E0B);
                  break;
                case SolarAvailabilityStatus.empty:
                  chipColor = const Color(0xFFEF4444);
                  break;
                case SolarAvailabilityStatus.tankerOtw:
                  chipColor = const Color(0xFF3B82F6);
                  break;
              }

              return ChoiceChip(
                label: Text(status.label),
                selected: isSelected,
                selectedColor: chipColor.withValues(alpha: 0.2),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? chipColor : AppColors.textSecondary,
                ),
                side: BorderSide(color: isSelected ? chipColor : const Color(0xFFCBD5E1)),
                onSelected: (_) {
                  ref.read(siAntriProvider.notifier).setSolarStatus(status);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Status SPBN diubah: "${status.label}"'),
                      duration: const Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              );
            }).toList(),
          ),

          const SizedBox(height: 16),

          // Pilihan Cepat Bongkar Tangki Dinamis (+1.000 L / +2.000 L / +4.000 L)
          const Text(
            'Tambah Stok / Bongkar Tangki Cepat:',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _addStock(1000.0),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0D9488),
                    side: const BorderSide(color: Color(0xFF0D9488)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('+1.000 L', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _addStock(2000.0),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0D9488),
                    side: const BorderSide(color: Color(0xFF0D9488)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('+2.000 L', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _addStock(4000.0),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D9488),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('+4.000 L', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // WIDGET 6: RIWAYAT PENGISIAN SELESAI HARI INI
  // ==========================================
  Widget _buildCompletedTransactionsCard(BuildContext context, SiAntriState state) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(LucideIcons.receipt, color: AppColors.primary, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Riwayat Transaksi Selesai',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${state.completedTransactions.length} Kapal',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.droplets, size: 16, color: Color(0xFF16A34A)),
                const SizedBox(width: 8),
                Text(
                  'Total Solar Tersalur Hari Ini: ${state.totalLitersDispensedToday.toInt()} Liter',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF15803D),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Kolom Pencarian Riwayat Dinamis
          Container(
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: TextField(
              controller: _historySearchController,
              onChanged: (val) => setState(() => _historyQuery = val.trim().toLowerCase()),
              style: const TextStyle(fontSize: 13),
              decoration: const InputDecoration(
                hintText: 'Cari nama nelayan, tiket, atau DKP...',
                hintStyle: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                prefixIcon: Icon(LucideIcons.search, size: 16, color: Color(0xFF64748B)),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
            ),
          ),

          const SizedBox(height: 14),

          if (state.completedTransactions.where((tx) {
            if (_historyQuery.isEmpty) return true;
            return tx.fishermanName.toLowerCase().contains(_historyQuery) ||
                tx.queueNumber.toLowerCase().contains(_historyQuery) ||
                tx.recommendationNumber.toLowerCase().contains(_historyQuery);
          }).isNotEmpty)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.completedTransactions.where((tx) {
                if (_historyQuery.isEmpty) return true;
                return tx.fishermanName.toLowerCase().contains(_historyQuery) ||
                    tx.queueNumber.toLowerCase().contains(_historyQuery) ||
                    tx.recommendationNumber.toLowerCase().contains(_historyQuery);
              }).length,
              separatorBuilder: (_, _) => const Divider(height: 14),
              itemBuilder: (context, index) {
                final filtered = state.completedTransactions.where((tx) {
                  if (_historyQuery.isEmpty) return true;
                  return tx.fishermanName.toLowerCase().contains(_historyQuery) ||
                      tx.queueNumber.toLowerCase().contains(_historyQuery) ||
                      tx.recommendationNumber.toLowerCase().contains(_historyQuery);
                }).toList();
                final tx = filtered[index];
                return InkWell(
                  onTap: () {
                    DigitalReceiptSheet.show(
                      context,
                      transactionId: tx.id,
                      queueNumber: tx.queueNumber,
                      fishermanName: tx.fishermanName,
                      recommendationNumber: tx.recommendationNumber,
                      engineName: tx.engineName,
                      liters: tx.liters,
                      transactionTime: tx.completedAt,
                    );
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: const BoxDecoration(
                            color: Color(0xFFDCFCE7),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(LucideIcons.circleCheck, size: 16, color: Color(0xFF166534)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${tx.queueNumber} • ${tx.fishermanName}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  Text(
                                    '${tx.liters.toInt()} L',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13.5,
                                      color: Color(0xFF0F766E),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    '${tx.engineName} • ${tx.recommendationNumber}',
                                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                  ),
                                  const Text(
                                    'Lihat Struk 🧾',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF0284C7),
                                      fontWeight: FontWeight.w700,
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
                );
              },
            )
          else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16.0),
              child: Center(
                child: Text(
                  'Belum ada transaksi selesai hari ini',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildKeyValueRow(String key, String value, {required IconData icon, bool isHighlight = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: AppColors.textMuted),
            const SizedBox(width: 6),
            Text(key, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isHighlight ? 13.5 : 12.5,
            fontWeight: isHighlight ? FontWeight.w800 : FontWeight.w600,
            color: isHighlight ? const Color(0xFF0F766E) : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

/// ============================================================================
/// MODAL SCANNER QR KAMERA INTERAKTIF (DENGAN ANIMASI LASER SCANNER)
/// ============================================================================
class _QrScannerModal extends StatefulWidget {
  final List<LiveQueueItem> liveQueues;
  final SiAntriTicket? activeTicket;
  final Function(String scannedCode) onCodeScanned;

  const _QrScannerModal({
    required this.liveQueues,
    required this.activeTicket,
    required this.onCodeScanned,
  });

  @override
  State<_QrScannerModal> createState() => _QrScannerModalState();
}

class _QrScannerModalState extends State<_QrScannerModal>
    with SingleTickerProviderStateMixin {
  late AnimationController _laserController;
  late Animation<double> _laserAnimation;
  bool _isFlashlightOn = false;

  @override
  void initState() {
    super.initState();
    _laserController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _laserAnimation = Tween<double>(begin: 0.1, end: 0.9).animate(
      CurvedAnimation(parent: _laserController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _laserController.dispose();
    super.dispose();
  }

  void _triggerScan(String code) {
    HapticFeedback.mediumImpact();
    widget.onCodeScanned(code);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final modalHeight = mediaQuery.size.height * 0.78;

    return Container(
      height: modalHeight,
      decoration: const BoxDecoration(
        color: Color(0xFF0A1120), // Dark Camera Viewport
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kamera Scanner QR Nelayan',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Arahkan ke QR Pass untuk verifikasi otomatis',
                      style: TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  ],
                ),
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _isFlashlightOn ? LucideIcons.zap : LucideIcons.zapOff,
                        color: _isFlashlightOn ? const Color(0xFFFDE047) : Colors.white60,
                        size: 20,
                      ),
                      tooltip: 'Flash',
                      onPressed: () {
                        setState(() {
                          _isFlashlightOn = !_isFlashlightOn;
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.x, color: Colors.white70, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white12, height: 1),

          // Area Viewfinder Kamera
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Background visual camera pattern
                Container(
                  color: Colors.black54,
                ),

                // Frame Viewfinder
                Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFF38BDF8).withValues(alpha: 0.6),
                      width: 2,
                    ),
                  ),
                  child: Stack(
                    children: [
                      // Siku-siku target scanner
                      _buildCornerBracket(top: 0, left: 0),
                      _buildCornerBracket(top: 0, right: 0),
                      _buildCornerBracket(bottom: 0, left: 0),
                      _buildCornerBracket(bottom: 0, right: 0),

                      // Laser Scanner Line bergerak
                      AnimatedBuilder(
                        animation: _laserAnimation,
                        builder: (context, child) {
                          return Positioned(
                            top: 240 * _laserAnimation.value,
                            left: 8,
                            right: 8,
                            child: Container(
                              height: 3,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Colors.transparent,
                                    Color(0xFF38BDF8),
                                    Color(0xFF34D399),
                                    Colors.transparent,
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF38BDF8).withValues(alpha: 0.8),
                                    blurRadius: 8,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

                // Keterangan di bawah frame
                const Positioned(
                  bottom: 18,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(LucideIcons.scanLine, size: 14, color: Color(0xFF38BDF8)),
                      SizedBox(width: 6),
                      Text(
                        'Posisikan QR Nelayan di dalam kotak',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bagian Bawah: Opsi Demo Cepat Pindai
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              color: Color(0xFF0F172A),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(LucideIcons.sparkles, size: 15, color: Color(0xFF38BDF8)),
                    SizedBox(width: 6),
                    Text(
                      'Pilih Cepat untuk Simulasi Scan (Demo):',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Tombol-tombol tiket aktif untuk simulasi scan instan
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      if (widget.activeTicket != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ElevatedButton.icon(
                            onPressed: () => _triggerScan(widget.activeTicket!.queueNumber),
                            icon: const Icon(LucideIcons.qrCode, size: 15),
                            label: Text(
                              'Pindai ${widget.activeTicket!.queueNumber} (Tiket Nelayan)',
                              style: const TextStyle(fontSize: 12),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F766E),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                      ...widget.liveQueues.map((q) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: OutlinedButton(
                            onPressed: () => _triggerScan(q.queueNumber),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Color(0xFF38BDF8)),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: Text(
                              '${q.queueNumber} (${q.fishermanName})',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCornerBracket({double? top, double? bottom, double? left, double? right}) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          border: Border(
            top: top != null ? const BorderSide(color: Color(0xFF38BDF8), width: 3.5) : BorderSide.none,
            bottom: bottom != null ? const BorderSide(color: Color(0xFF38BDF8), width: 3.5) : BorderSide.none,
            left: left != null ? const BorderSide(color: Color(0xFF38BDF8), width: 3.5) : BorderSide.none,
            right: right != null ? const BorderSide(color: Color(0xFF38BDF8), width: 3.5) : BorderSide.none,
          ),
        ),
      ),
    );
  }
}
