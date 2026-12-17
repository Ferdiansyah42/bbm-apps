import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/providers/navigation_provider.dart';
import '../../../core/security/location_security_service.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/motion_card.dart';
import '../../auth/providers/auth_provider.dart';
import '../../settings/models/spbn_settings.dart';
import '../../settings/providers/settings_provider.dart';
import '../models/siantri_models.dart';
import '../providers/siantri_provider.dart';

class SiAntriSolarScreen extends ConsumerStatefulWidget {
  const SiAntriSolarScreen({super.key});

  @override
  ConsumerState<SiAntriSolarScreen> createState() => _SiAntriSolarScreenState();
}

class _SiAntriSolarScreenState extends ConsumerState<SiAntriSolarScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fishermanNameController = TextEditingController(text: "Moh. Syafi'i");
  final _recommendationController = TextEditingController(
    text: 'REK-DKP-2026-084',
  );
  final _litersController = TextEditingController();

  BoatEngineTier _selectedEngine =
      kBoatEngineTiers[1]; // Default: Mesin 15 PK (45 L)

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authNotifierProvider);
    final user = auth.currentUser;
    if (user != null && user.isNelayan) {
      _fishermanNameController.text = user.nama;
      if (user.nomorRekomendasi != null && user.nomorRekomendasi!.isNotEmpty) {
        _recommendationController.text = user.nomorRekomendasi!;
      }
      if (user.kapasitasMesin != null) {
        final matched = kBoatEngineTiers
            .where(
              (t) =>
                  t.label == user.kapasitasMesin ||
                  user.kapasitasMesin!.contains(t.name),
            )
            .firstOrNull;
        if (matched != null) {
          _selectedEngine = matched;
        }
      }
    }
    _litersController.text = _selectedEngine.maxQuotaLiters.toInt().toString();
  }

  @override
  void dispose() {
    _fishermanNameController.dispose();
    _recommendationController.dispose();
    _litersController.dispose();
    super.dispose();
  }

  void _onEngineChanged(BoatEngineTier? newEngine) {
    if (newEngine == null) return;
    setState(() {
      _selectedEngine = newEngine;
      final currentInput = double.tryParse(_litersController.text) ?? 0;
      if (currentInput > newEngine.maxQuotaLiters || currentInput == 0) {
        _litersController.text = newEngine.maxQuotaLiters.toInt().toString();
      }
    });
  }

  void _fillMaxLiters() {
    setState(() {
      _litersController.text = _selectedEngine.maxQuotaLiters
          .toInt()
          .toString();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Jumlah permintaan diisi kuota maksimal: ${_selectedEngine.maxQuotaLiters.toInt()} Liter',
        ),
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _stepLiters(double delta) {
    final current =
        double.tryParse(_litersController.text) ??
        _selectedEngine.maxQuotaLiters;
    final newVal = (current + delta).clamp(5.0, _selectedEngine.maxQuotaLiters);
    setState(() {
      _litersController.text = newVal.toInt().toString();
    });
  }

  void _submitRegistration() {
    if (!_formKey.currentState!.validate()) return;

    final fishermanName = _fishermanNameController.text.trim();
    final recommendationNo = _recommendationController.text
        .trim()
        .toUpperCase();
    final liters = double.parse(_litersController.text.trim());

    final ticket = ref
        .read(siAntriProvider.notifier)
        .registerQueue(
          fishermanName: fishermanName,
          recommendationNumber: recommendationNo,
          engineTier: _selectedEngine,
          requestedLiters: liters,
        );

    // 1. Simpan ke activeTicketProvider
    ref.read(activeTicketProvider.notifier).setTicket(ticket);

    // 2. Berpindah otomatis ke tab Beranda (indeks 0) tempat tiket aktif dikelola terpusat
    ref.read(bottomNavIndexProvider.notifier).setIndex(0);

    // 3. Tampilkan snackbar notifikasi singkat
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Tiket #${ticket.queueNumber} berhasil diterbitkan! Pantau tiket aktif di Beranda.',
        ),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _refreshGpsLocation() async {
    await ref
        .read(geofenceSecurityNotifierProvider.notifier)
        .refreshLocation();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Lokasi GPS & jarak SPBN berhasil diperbarui.'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showTicketQrDialog(
    BuildContext context, {
    required String queueNumber,
    required String fishermanName,
    required String recommendationNumber,
    required String engineName,
    required double liters,
    required String qrPayload,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F2B48),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F2B48).withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  queueNumber,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                fishermanName,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$engineName • ${liters.toInt()} Liter',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: QrImageView(
                  data: qrPayload,
                  version: QrVersions.auto,
                  size: 200,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  recommendationNumber,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                    letterSpacing: 0.8,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tunjukkan QR ini ke petugas nozzle SPBN untuk scan barcode & pencairan kuota subsidi.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(siAntriProvider);
    final settings = ref.watch(settingsProvider);
    final geofenceAsync = ref.watch(geofenceSecurityNotifierProvider);
    final liveGeofence = geofenceAsync.value;
    final isAllowed = state.canRegisterWithLiveGps(settings, liveGeofence);
    final blockReason = state.getBlockReasonWithLiveGps(settings, liveGeofence);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF0284C7),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0284C7).withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.directions_boat_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Flexible(
                        child: Text(
                          'SiAntri Solar Nelayan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0284C7)
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'SPBN',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0284C7),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    settings.spbnName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Segarkan Lokasi GPS',
            icon: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: geofenceAsync.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      LucideIcons.locateFixed,
                      color: AppColors.primary,
                      size: 20.0,
                    ),
            ),
            onPressed: geofenceAsync.isLoading ? null : _refreshGpsLocation,
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(
          left: 16.0,
          right: 16.0,
          top: 12.0,
          bottom: 120.0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ==========================================
            // 1. HEADER & STATUS BAR SPBN (STOK TANGKI)
            // ==========================================
            MotionCard(
              index: 1,
              child: _buildHeaderStatusBar(context, state, settings),
            ),

            const SizedBox(height: 14),

            // ==========================================
            // 2. KARTU STATUS GEOFENCING (RADAR GPS ASLI)
            // ==========================================
            MotionCard(
              index: 3,
              child: _buildGeofencingStatusCard(
                context,
                settings,
                geofenceAsync,
              ),
            ),

            const SizedBox(height: 14),

            // ==========================================
            // 3. FORMULIR PENDAFTARAN ANTREAN (JIKA BELUM ADA TIKET)
            // ==========================================
            if (state.currentTicket == null) ...[
              MotionCard(
                index: 4,
                enableHover: false,
                child: _buildFishermanRegistrationForm(
                  context,
                  state,
                  settings,
                  isAllowed,
                  blockReason,
                  liveGeofence,
                ),
              ),
              const SizedBox(height: 14),
            ] else ...[
              // Info Banner: Tiket aktif sudah terbit & dikelola di Beranda
              MotionCard(
                index: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFBBF7D0),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF10B981).withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Color(0xFF10B981),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          LucideIcons.check,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tiket Aktif: ${state.currentTicket!.queueNumber}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF065F46),
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Tiket dikelola terpusat di Beranda (Home).',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Color(0xFF047857),
                              ),
                            ),
                          ],
                        ),
                      ),
                      OutlinedButton(
                        onPressed: () {
                          ref.read(bottomNavIndexProvider.notifier).setIndex(0);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0F2B48),
                          side: const BorderSide(color: Color(0xFF0F2B48)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Buka Home',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            // ==========================================
            // 4. DAFTAR ANTREAN LIVE (FIFO)
            // ==========================================
            MotionCard(index: 5, child: _buildLiveQueueSection(context, state)),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // WIDGET 1: HEADER & STATUS BAR SPBN
  // ==========================================
  Widget _buildHeaderStatusBar(
    BuildContext context,
    SiAntriState state,
    SpbnSettings settings,
  ) {
    final percentage = (state.tankPercentage * 100).toStringAsFixed(1);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0D9488),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D9488).withValues(alpha: 0.24),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Nama SPBN & Badge Ketersediaan
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.anchor_rounded,
                        color: Color(0xFF93C5FD),
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        settings.spbnName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.22),
                  border: Border.all(color: const Color(0xFF34D399)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF34D399),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'Solar Tersedia',
                      style: TextStyle(
                        color: Color(0xFF34D399),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Sisa Stok Tangki & Progress Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: const [
                        Icon(
                          Icons.opacity_rounded,
                          size: 13,
                          color: Color(0xFF38BDF8),
                        ),
                        SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Sisa Stok Tangki SPBN',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  '${AppFormatters.formatNumber(state.tankStockLiters)} L ',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                            TextSpan(
                              text:
                                  '/ ${AppFormatters.formatNumber(state.tankCapacityLiters)} L',
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 13,
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                ),
                child: Text(
                  '$percentage%',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Progress Bar Sisa Stok Tangki
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: state.tankPercentage,
              minHeight: 10,
              backgroundColor: Colors.white.withValues(alpha: 0.15),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF38BDF8),
              ),
            ),
          ),
          const SizedBox(height: 4),
          // Indikator Skala Level Tangki (E - 25% - 50% - 75% - F)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'E',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '25%',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 9),
                ),
                Text(
                  '50%',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 9),
                ),
                Text(
                  '75%',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 9),
                ),
                Text(
                  'F',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Ringkasan Info Bawah: Antrean Aktif & Estimasi
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: const Color(0xFF38BDF8)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.groups_rounded,
                          color: Color(0xFF93C5FD),
                          size: 17,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Antrean Aktif',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFCBD5E1),
                                fontSize: 10,
                              ),
                            ),
                            Text(
                              '${state.activeQueueCount} Kapal',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDE047)
                              .withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          LucideIcons.clock,
                          color: Color(0xFFFDE047),
                          size: 17,
                        ),
                      ),
                      const SizedBox(width: 7),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Est. Layanan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Color(0xFFCBD5E1),
                                fontSize: 10,
                              ),
                            ),
                            Text(
                              '~8 Mnt / Kapal',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12.5,
                              ),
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
        ],
      ),
    );
  }

  // ==========================================
  // WIDGET 2: KARTU STATUS GEOFENCING (RADAR GPS ASLI)
  // ==========================================
  Widget _buildGeofencingStatusCard(
    BuildContext context,
    SpbnSettings settings,
    AsyncValue<GeofenceSecurityState> geofenceAsync,
  ) {
    final geofence = geofenceAsync.value;
    final bool isLoading =
        geofenceAsync.isLoading ||
        geofence?.status == GeofenceValidationStatus.checking;
    final status = geofence?.status;
    final pos = geofence?.position;

    Color cardBg;
    Color borderColor;
    Color iconColor;
    IconData statusIcon;
    String badgeTitle;
    String subtitleText;
    String? actionLabel;
    VoidCallback? actionCallback;

    if (!settings.isGeofenceEnabled) {
      // Admin mematikan penguncian Geofencing (Mode Uji Jarak Jauh),
      // namun pembacaan jarak GPS asli tetap ditampilkan transparan.
      cardBg = const Color(0xFFEFF6FF);
      borderColor = const Color(0xFFBFDBFE);
      iconColor = const Color(0xFF1D4ED8);
      statusIcon = LucideIcons.shieldOff;
      badgeTitle = 'Mode Uji Jarak Jauh (Diatur Admin)';
      subtitleText = geofence != null && geofence.hasPosition
          ? 'Jarak GPS Anda: ${geofence.formattedDistance} dari SPBN. Penguncian radius sementara dinonaktifkan Admin.'
          : 'Penguncian radius GPS dinonaktifkan Admin. Pendaftaran antrean dapat dilakukan dari luar radius SPBN.';
    } else if (isLoading && geofence == null) {
      cardBg = const Color(0xFFF8FAFC);
      borderColor = const Color(0xFFCBD5E1);
      iconColor = const Color(0xFF0284C7);
      statusIcon = LucideIcons.radar;
      badgeTitle = 'Memindai Sinyal GPS Asli...';
      subtitleText =
          'Menghitung jarak Haversine ke ${settings.spbnName} (Batas ${settings.radiusMeters.toStringAsFixed(0)} m).';
    } else if (status == GeofenceValidationStatus.mockGpsDetected) {
      cardBg = const Color(0xFFFEF2F2);
      borderColor = const Color(0xFFFECACA);
      iconColor = AppColors.danger;
      statusIcon = LucideIcons.triangleAlert;
      badgeTitle = 'TERDETEKSI LOKASI PALSU (FAKE GPS)';
      subtitleText =
          'Akses antrean diblokir otomatis demi keamanan kuota subsidi nelayan. Matikan aplikasi lokasi palsu.';
    } else if (status == GeofenceValidationStatus.serviceDisabled) {
      cardBg = const Color(0xFFFFF7ED);
      borderColor = const Color(0xFFFED7AA);
      iconColor = AppColors.warning;
      statusIcon = LucideIcons.mapPinOff;
      badgeTitle = 'Layanan GPS Perangkat Nonaktif';
      subtitleText =
          'Aktifkan GPS smartphone agar jarak ke dermaga SPBN dapat diverifikasi.';
      actionLabel = 'Aktifkan GPS';
      actionCallback = () async {
        await ref.read(locationSecurityServiceProvider).openLocationSettings();
      };
    } else if (status == GeofenceValidationStatus.permissionDenied) {
      cardBg = const Color(0xFFFEF2F2);
      borderColor = const Color(0xFFFECACA);
      iconColor = AppColors.danger;
      statusIcon = LucideIcons.shieldAlert;
      badgeTitle = 'Izin Lokasi GPS Ditolak';
      subtitleText =
          'Aplikasi memerlukan izin lokasi presisi untuk memvalidasi radius antrean SPBN.';
      actionLabel = 'Izinkan';
      actionCallback = () async {
        final granted =
            await ref.read(locationSecurityServiceProvider).checkPermission();
        if (!granted) {
          await ref.read(locationSecurityServiceProvider).openAppSettings();
        }
        await _refreshGpsLocation();
      };
    } else if (status == GeofenceValidationStatus.accuracyTooLow) {
      cardBg = const Color(0xFFFFF7ED);
      borderColor = const Color(0xFFFED7AA);
      iconColor = AppColors.warning;
      statusIcon = LucideIcons.wifiOff;
      final acc = (geofence?.accuracy ?? 0).toStringAsFixed(1);
      badgeTitle = 'Akurasi Sinyal GPS Lemah (±$acc m)';
      subtitleText =
          'Galat GPS melebihi batas toleransi 35 m. Harap berpindah ke ruang terbuka lalu segarkan GPS.';
    } else if (status == GeofenceValidationStatus.validInside &&
        geofence != null) {
      cardBg = const Color(0xFFF0FDF4);
      borderColor = const Color(0xFFBBF7D0);
      iconColor = AppColors.success;
      statusIcon = LucideIcons.circleCheck;
      badgeTitle =
          'Di Dalam Radius SPBN (${geofence.formattedShortDistance})';
      subtitleText =
          'Lokasi GPS valid di area SPBN (Batas maks ${settings.radiusMeters.toStringAsFixed(0)} m).';
    } else if (status == GeofenceValidationStatus.outsideGeofence &&
        geofence != null) {
      cardBg = const Color(0xFFFFF7ED);
      borderColor = const Color(0xFFFED7AA);
      iconColor = AppColors.warning;
      statusIcon = LucideIcons.mapPinOff;
      badgeTitle =
          'Di Luar Radius SPBN (${geofence.formattedShortDistance})';
      subtitleText =
          'Tombol pendaftaran terkunci. Dekati dermaga SPBN hingga radius ≤ ${settings.radiusMeters.toStringAsFixed(0)} m.';
    } else {
      cardBg = const Color(0xFFF8FAFC);
      borderColor = const Color(0xFFCBD5E1);
      iconColor = AppColors.textSecondary;
      statusIcon = LucideIcons.locateOff;
      badgeTitle = 'Sinyal GPS Belum Terkunci';
      subtitleText =
          geofence?.message ?? 'Tekan Segarkan GPS untuk mengambil koordinat terkini.';
    }

    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(statusIcon, color: iconColor, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      badgeTitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: iconColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitleText,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        LucideIcons.rotateCw,
                        size: 19.0,
                        color: iconColor,
                      ),
                tooltip: 'Segarkan Lokasi GPS',
                onPressed: isLoading ? null : _refreshGpsLocation,
              ),
            ],
          ),
          const Divider(height: 16),
          // Baris Telemetri GPS Real-Time (Jarak Haversine, Akurasi, dan Koordinat)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _buildGpsMetricChip(
                icon: LucideIcons.navigation,
                label: geofence?.hasPosition == true
                    ? 'Jarak: ${geofence!.formattedShortDistance}'
                    : 'Jarak: -',
              ),
              _buildGpsMetricChip(
                icon: LucideIcons.crosshair,
                label: geofence?.accuracy != null
                    ? 'Akurasi: ±${geofence!.accuracy!.toStringAsFixed(0)} m'
                    : 'Akurasi: -',
              ),
              _buildGpsMetricChip(
                icon: LucideIcons.radar,
                label: 'Radius: ${settings.radiusMeters.toStringAsFixed(0)} m',
              ),
              if (pos != null)
                _buildGpsMetricChip(
                  icon: LucideIcons.mapPin,
                  label:
                      '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}',
                ),
              if (actionLabel != null && actionCallback != null)
                InkWell(
                  onTap: actionCallback,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: iconColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      actionLabel,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGpsMetricChip({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // WIDGET 3: FORM AMBIL NOMOR ANTREAN NELAYAN
  // ==========================================
  Widget _buildFishermanRegistrationForm(
    BuildContext context,
    SiAntriState state,
    SpbnSettings settings,
    bool isAllowed,
    String? blockReason,
    GeofenceSecurityState? liveGeofence,
  ) {
    final currentLiters =
        double.tryParse(_litersController.text) ??
        _selectedEngine.maxQuotaLiters;
    const subsidizedRate = 6800; // Rp 6.800 per liter
    const marketRate = 13500; // Rp 13.500 per liter solar non-subsidi industri
    final totalSubsidized = (currentLiters * subsidizedRate).toInt();
    final totalSaved = (currentLiters * (marketRate - subsidizedRate)).toInt();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2B48).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Form
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    LucideIcons.ticket,
                    color: AppColors.primary,
                    size: 20.0,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ambil Nomor Antrean Nelayan',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Input identitas kapal & rekomendasi DKP',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // 1. Input Nama Lengkap Nelayan
            TextFormField(
              controller: _fishermanNameController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Nama Lengkap Nelayan',
                hintText: "Contoh: Moh. Syafi'i",
                prefixIcon: Icon(
                  LucideIcons.user,
                  color: AppColors.primary,
                  size: 20.0,
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Nama nelayan wajib diisi';
                }
                return null;
              },
            ),

            const SizedBox(height: 12),

            // 2. Input Nomor Surat Rekomendasi / Barcode
            TextFormField(
              controller: _recommendationController,
              onChanged: (_) => setState(() {}),
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Nomor Surat Rekomendasi / Barcode',
                hintText: 'Contoh: REK-DKP-2026-084',
                prefixIcon: const Icon(
                  LucideIcons.qrCode,
                  color: AppColors.primary,
                ),
                suffixIcon: IconButton(
                  tooltip: 'Gunakan nomor rekomendasi default DKP',
                  icon: const Icon(
                    LucideIcons.sparkles,
                    color: AppColors.primary,
                  ),
                  onPressed: () {
                    setState(() {
                      _recommendationController.text = 'REK-DKP-2026-084';
                    });
                  },
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Nomor surat rekomendasi wajib diisi';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // ==========================================
            // BAGIAN 2: PILIHAN SPESIFIKASI MESIN KAPAL (TACTILE CARDS)
            // ==========================================
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Flexible(
                  child: Text(
                    'Pilih Kapasitas Mesin Kapal:',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                SizedBox(width: 8),
                Text(
                  'Standar DKP Jatim',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: kBoatEngineTiers.map((tier) {
                final isSelected = _selectedEngine.id == tier.id;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: _HoverEngineCard(
                      isSelected: isSelected,
                      tier: tier,
                      onTap: () => _onEngineChanged(tier),
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 14),

            // ==========================================
            // BAGIAN 3: METERAN PENGISIAN SOLAR SUBSIDI
            // ==========================================
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Volume Permintaan Solar:',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFFDE68A)),
                        ),
                        child: Text(
                          'Maks: ${_selectedEngine.maxQuotaLiters.toInt()} Liter',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      // Tombol Kurang 5L
                      IconButton(
                        onPressed: () => _stepLiters(-5),
                        icon: const Icon(LucideIcons.circleMinus),
                        color: AppColors.primary,
                        tooltip: 'Kurangi 5 Liter',
                      ),
                      // Input Permintaan Solar (Liter)
                      Expanded(
                        child: TextFormField(
                          controller: _litersController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: AppColors.primary,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Permintaan Solar (Liter)',
                            hintText:
                                'Contoh: ${_selectedEngine.maxQuotaLiters.toInt()}',
                            suffixText: 'Liter',
                            prefixIcon: const Icon(
                              LucideIcons.fuel,
                              color: AppColors.primary,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (val) {
                            final liters = double.tryParse(val ?? '');
                            if (liters == null || liters <= 0) {
                              return 'Jumlah liter harus lebih dari 0';
                            }
                            if (liters > _selectedEngine.maxQuotaLiters) {
                              return 'Maksimal ${_selectedEngine.maxQuotaLiters.toInt()} L untuk ${_selectedEngine.name}';
                            }
                            return null;
                          },
                        ),
                      ),
                      // Tombol Tambah 5L
                      IconButton(
                        onPressed: () => _stepLiters(5),
                        icon: const Icon(LucideIcons.circlePlus),
                        color: AppColors.primary,
                        tooltip: 'Tambah 5 Liter',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Pilihan Cepat & Tombol Isi Maksimal
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Flexible(
                            child: Text(
                              'Pilihan Cepat:',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          InkWell(
                            onTap: _fillMaxLiters,
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFBAE6FD),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.flash_on_rounded,
                                    size: 14,
                                    color: Color(0xFF0369A1),
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Isi Maksimal',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0369A1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ...[15.0, 30.0, 45.0, 60.0]
                              .where((l) => l <= _selectedEngine.maxQuotaLiters)
                              .map((l) {
                                return InkWell(
                                  onTap: () {
                                    setState(() {
                                      _litersController.text = l
                                          .toInt()
                                          .toString();
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: const Color(0xFFCBD5E1),
                                      ),
                                    ),
                                    child: Text(
                                      '${l.toInt()}L',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                );
                              }),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Estimasi Biaya & Subsidi Pemerintah
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Estimasi Biaya Subsidi:',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: Color(0xFF166534),
                                ),
                              ),
                              Text(
                                'Rp ${AppFormatters.formatNumber(totalSubsidized.toDouble())} (Rp 6.800/L)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Hemat Rp ${AppFormatters.formatNumber(totalSaved.toDouble())}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF166534),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // 5. Tombol Utama "Daftar & Dapatkan Tiket QR"
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isAllowed ? _submitRegistration : null,
                icon: Icon(
                  isAllowed
                      ? LucideIcons.scanQrCode
                      : (liveGeofence?.status ==
                              GeofenceValidationStatus.mockGpsDetected
                          ? LucideIcons.triangleAlert
                          : LucideIcons.lock),
                  size: 22,
                ),
                label: Text(
                  isAllowed
                      ? 'Daftar & Dapatkan Tiket QR'
                      : (liveGeofence?.status ==
                              GeofenceValidationStatus.mockGpsDetected
                          ? 'Diblokir — Fake GPS Terdeteksi'
                          : (liveGeofence?.status ==
                                  GeofenceValidationStatus.outsideGeofence
                              ? 'Terkunci (Di Luar Radius ${liveGeofence!.formattedShortDistance})'
                              : 'Tombol Terkunci (Validasi GPS)')),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    letterSpacing: 0.2,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(
                    0xFF0D9488,
                  ), // Maritime Emerald Teal
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  disabledForegroundColor: Colors.grey.shade700,
                  elevation: isAllowed ? 3 : 0,
                  shadowColor: const Color(0xFF0D9488).withValues(alpha: 0.35),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),

            // Penjelasan tombol saat terkunci berdasarkan pembacaan GPS asli
            if (!isAllowed && blockReason != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    LucideIcons.info,
                    size: 14,
                    color: AppColors.danger,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      blockReason,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // WIDGET 4: DAFTAR ANTREAN LIVE (FIFO) & PAPAN GILIRAN
  // ==========================================
  Widget _buildLiveQueueSection(BuildContext context, SiAntriState state) {
    final activeTicket = ref.watch(activeTicketProvider);
    final servingItem = state.currentServingQueue;
    final queues = state.liveQueues;

    // Hitung posisi tiket aktif nelayan dalam antrean
    int? myQueueIndex;
    int queuesAhead = 0;
    bool isMyTurn = false;

    if (activeTicket != null) {
      myQueueIndex = queues.indexWhere(
        (q) => q.queueNumber == activeTicket.queueNumber,
      );
      if (myQueueIndex != -1) {
        final servingIndex = queues.indexWhere((q) => q.isServing);
        if (servingIndex != -1) {
          if (myQueueIndex == servingIndex) {
            isMyTurn = true;
            queuesAhead = 0;
          } else if (myQueueIndex > servingIndex) {
            queuesAhead = myQueueIndex - servingIndex;
          }
        } else {
          queuesAhead = myQueueIndex;
        }
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2B48).withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Seksi Antrean
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        LucideIcons.listOrdered,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Papan Giliran Antrean SPBN',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Urutan pelayanan dispenser (FIFO)',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFF0284C7),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${queues.length} Kapal',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0284C7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ==========================================
          // 1. PAPAN INFORMASI DUA BLOK (NOW SERVING & GILIRAN SAYA)
          // ==========================================
          Row(
            children: [
              // BLOK KIRI: SEDANG DILAYANI DI DISPENSER
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF86EFAC),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFF16A34A),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Flexible(
                            child: Text(
                              'SEDANG DILAYANI',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF16A34A),
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        servingItem?.queueNumber ?? 'KOSONG',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF166534),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        servingItem?.fishermanName ?? 'Belum ada kapal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F2B48),
                        ),
                      ),
                      Text(
                        servingItem != null
                            ? '${servingItem.liters.toInt()} L • ${servingItem.engineName}'
                            : 'Dispenser Standby',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF15803D),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 10),

              // BLOK KANAN: STATUS GILIRAN ANDA
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: activeTicket == null
                        ? const Color(0xFFF8FAFC)
                        : isMyTurn
                        ? const Color(0xFFDCFCE7)
                        : (queuesAhead == 1
                              ? const Color(0xFFFEF3C7)
                              : const Color(0xFFEFF6FF)),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: activeTicket == null
                          ? const Color(0xFFE2E8F0)
                          : isMyTurn
                          ? const Color(0xFF34D399)
                          : (queuesAhead == 1
                                ? const Color(0xFFFCD34D)
                                : const Color(0xFF93C5FD)),
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.person_pin_circle_rounded,
                            size: 13,
                            color: activeTicket == null
                                ? const Color(0xFF64748B)
                                : isMyTurn
                                ? const Color(0xFF16A34A)
                                : (queuesAhead == 1
                                      ? const Color(0xFFD97706)
                                      : const Color(0xFF0284C7)),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'GILIRAN ANDA',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                color: activeTicket == null
                                    ? const Color(0xFF64748B)
                                    : isMyTurn
                                    ? const Color(0xFF16A34A)
                                    : (queuesAhead == 1
                                          ? const Color(0xFFD97706)
                                          : const Color(0xFF0284C7)),
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        activeTicket?.queueNumber ?? 'BELUM ADA',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: activeTicket == null
                              ? const Color(0xFF94A3B8)
                              : isMyTurn
                              ? const Color(0xFF166534)
                              : (queuesAhead == 1
                                    ? const Color(0xFFB45309)
                                    : const Color(0xFF0F2B48)),
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        activeTicket == null
                            ? 'Ambil tiket di Beranda'
                            : isMyTurn
                            ? 'SIAPKAN PERAHU ANDA!'
                            : (queuesAhead == 1
                                  ? 'BERIKUTNYA! (1 Kapal lagi)'
                                  : 'Kurang $queuesAhead Kapal lagi'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: activeTicket == null
                              ? const Color(0xFF64748B)
                              : isMyTurn
                              ? const Color(0xFF15803D)
                              : (queuesAhead == 1
                                    ? const Color(0xFFB45309)
                                    : const Color(0xFF0369A1)),
                        ),
                      ),
                      Text(
                        activeTicket == null
                            ? 'Waktu tunggu ~${queues.length * 8} mnt'
                            : isMyTurn
                            ? 'Merapat ke Dispenser 1'
                            : 'Estimasi: ~${queuesAhead * 8} menit',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10,
                          color: activeTicket == null
                              ? const Color(0xFF94A3B8)
                              : isMyTurn
                              ? const Color(0xFF16A34A)
                              : (queuesAhead == 1
                                    ? const Color(0xFF92400E)
                                    : const Color(0xFF64748B)),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // ==========================================
          // 2. BANNER PENGUMUMAN STATUS GILIRAN (JIKA ADA TIKET)
          // ==========================================
          if (activeTicket != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isMyTurn
                    ? const Color(0xFFDCFCE7)
                    : (queuesAhead == 1
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFEFF6FF)),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isMyTurn
                      ? const Color(0xFF86EFAC)
                      : (queuesAhead == 1
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFFBFDBFE)),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isMyTurn
                        ? Icons.campaign_rounded
                        : (queuesAhead == 1
                              ? Icons.notification_important_rounded
                              : Icons.info_outline_rounded),
                    size: 19,
                    color: isMyTurn
                        ? const Color(0xFF16A34A)
                        : (queuesAhead == 1
                              ? const Color(0xFFD97706)
                              : const Color(0xFF0284C7)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isMyTurn
                          ? 'Perhatian: Nomor #${activeTicket.queueNumber} sedang dipanggil! Silakan segera sandarkan perahu di dermaga dispenser 1.'
                          : (queuesAhead == 1
                                ? 'Persiapan: Setelah kapal #${servingItem?.queueNumber} selesai, giliran Anda #${activeTicket.queueNumber} akan dipanggil berikutnya!'
                                : 'Posisi Antrean: Masih ada $queuesAhead perahu di depan Anda. Anda dapat beristirahat sejenak di dermaga (~${queuesAhead * 8} mnt).'),
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        color: isMyTurn
                            ? const Color(0xFF14532D)
                            : (queuesAhead == 1
                                  ? const Color(0xFF78350F)
                                  : const Color(0xFF1E3A8A)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // ==========================================
          // 3. DAFTAR ANTREAN BERURUTAN (DENGAN PENANDA JELAS)
          // ==========================================
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Urutan Pelayanan Fisik:',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF475569),
                ),
              ),
              Text(
                'Estimasi ~8 mnt / kapal',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          if (queues.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 22),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Column(
                children: [
                  Icon(
                    LucideIcons.ship,
                    size: 28,
                    color: Color(0xFF94A3B8),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Belum Ada Kapal yang Mengantre',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Dispenser SPBN siap melayani. Daftar di atas untuk menjadi antrean pertama (SLR-001).',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: queues.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final queue = queues[index];
              final isServing = queue.isServing;
              final isMyTicket =
                  activeTicket != null &&
                  queue.queueNumber == activeTicket.queueNumber;
              final isNext =
                  index == 1 && (queues.isNotEmpty && queues[0].isServing);

              return Container(
                decoration: BoxDecoration(
                  color: isMyTicket
                      ? const Color(0xFFEFF6FF)
                      : (isServing
                            ? const Color(0xFFF0FDF4)
                            : const Color(0xFFF8FAFC)),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isMyTicket
                        ? const Color(0xFF0284C7)
                        : (isServing
                              ? const Color(0xFF86EFAC)
                              : const Color(0xFFE2E8F0)),
                    width: isMyTicket ? 2.0 : 1.0,
                  ),
                  boxShadow: isMyTicket
                      ? [
                          BoxShadow(
                            color: const Color(0xFF0284C7)
                                .withValues(alpha: 0.12),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
                child: Column(
                  children: [
                    // Tag Khusus "TIKET ANDA" di bagian atas kartu jika ini tiket pengguna
                    if (isMyTicket) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0284C7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  LucideIcons.star,
                                  color: Colors.white,
                                  size: 12,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'TIKET ANDA (KAPAL ANDA)',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            isServing
                                ? '● Sedang Dilayani Sekarang'
                                : (isNext
                                      ? '● Giliran Berikutnya'
                                      : '● Urutan ke-${index + 1}'),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: isServing
                                  ? const Color(0xFF16A34A)
                                  : const Color(0xFF0284C7),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],

                    Row(
                      children: [
                        // Lingkaran Urutan Antrean
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: isServing
                                ? const Color(0xFF16A34A)
                                : (isNext
                                      ? const Color(0xFFD97706)
                                      : const Color(0xFF64748B)),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 10),

                        // Badge Kode Antrean
                        Container(
                          width: 76,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: isServing
                                ? const Color(0xFFDCFCE7)
                                : (isMyTicket
                                      ? const Color(0xFFDBEAFE)
                                      : Colors.white),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isServing
                                  ? const Color(0xFF34D399)
                                  : (isMyTicket
                                        ? const Color(0xFF93C5FD)
                                        : const Color(0xFFCBD5E1)),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                queue.queueNumber,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                  color: isServing
                                      ? const Color(0xFF047857)
                                      : (isMyTicket
                                            ? const Color(0xFF0F2B48)
                                            : AppColors.textPrimary),
                                ),
                              ),
                              Text(
                                isServing
                                    ? 'Di Pompa'
                                    : (isNext ? 'Standby' : 'Menunggu'),
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: isServing
                                      ? const Color(0xFF047857)
                                      : (isNext
                                            ? const Color(0xFFB45309)
                                            : const Color(0xFF64748B)),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 10),

                        // Info Nelayan & Kapal
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                queue.fishermanName,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: isMyTicket
                                      ? const Color(0xFF0F2B48)
                                      : AppColors.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: const Color(0xFFE2E8F0),
                                        ),
                                      ),
                                      child: Text(
                                        queue.engineName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0F2B48),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    '${queue.liters.toInt()} L',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF15803D),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 6),

                        // Tombol QR
                        OutlinedButton.icon(
                          onPressed: () => _showTicketQrDialog(
                            context,
                            queueNumber: queue.queueNumber,
                            fishermanName: queue.fishermanName,
                            recommendationNumber: queue.recommendationNumber,
                            engineName: queue.engineName,
                            liters: queue.liters,
                            qrPayload: queue.qrData,
                          ),
                          icon: const Icon(Icons.qr_code_rounded, size: 14),
                          label: const Text(
                            'QR',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF0F2B48),
                            side: const BorderSide(color: Color(0xFFCBD5E1)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 5,
                            ),
                            visualDensity: VisualDensity.compact,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Card pilihan mesin kapal dengan animasi hover & micro-interaction
class _HoverEngineCard extends StatefulWidget {
  final bool isSelected;
  final BoatEngineTier tier;
  final VoidCallback onTap;

  const _HoverEngineCard({
    required this.isSelected,
    required this.tier,
    required this.onTap,
  });

  @override
  State<_HoverEngineCard> createState() => _HoverEngineCardState();
}

class _HoverEngineCardState extends State<_HoverEngineCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.identity()
            ..translateByDouble(0.0, _isHovered ? -3.0 : 0.0, 0.0, 1.0),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? const Color(0xFFEFF6FF)
                : (_isHovered
                      ? const Color(0xFFF1F5F9)
                      : const Color(0xFFF8FAFC)),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: widget.isSelected
                  ? AppColors.primary
                  : (_isHovered
                        ? const Color(0xFF93C5FD)
                        : const Color(0xFFE2E8F0)),
              width: widget.isSelected ? 2.0 : 1.0,
            ),
            boxShadow: widget.isSelected || _isHovered
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(
                        alpha: widget.isSelected ? 0.18 : 0.10,
                      ),
                      blurRadius: _isHovered ? 10 : 8,
                      offset: Offset(0, _isHovered ? 4 : 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Icon(
                widget.tier.id == 'pk_30'
                    ? Icons.directions_boat_rounded
                    : Icons.sailing_rounded,
                size: 20,
                color: widget.isSelected
                    ? AppColors.primary
                    : (_isHovered
                          ? AppColors.primary
                          : const Color(0xFF64748B)),
              ),
              const SizedBox(height: 4),
              Text(
                widget.tier.name.replaceAll('Mesin ', ''),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: widget.isSelected
                      ? AppColors.primary
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: widget.isSelected
                      ? const Color(0xFFDBEAFE)
                      : const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${widget.tier.maxQuotaLiters.toInt()}L',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: widget.isSelected
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
