import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/constants/app_colors.dart';

/// Modal Bottom Sheet Struk Digital Resmi Pengisian Solar Bersubsidi SPBN Branta
class DigitalReceiptSheet extends StatelessWidget {
  final String transactionId;
  final String queueNumber;
  final String fishermanName;
  final String boatName;
  final String recommendationNumber;
  final String engineName;
  final double liters;
  final double pricePerLiter;
  final DateTime transactionTime;
  final String operatorName;
  final double quotaBefore;
  final double remainingQuota;

  const DigitalReceiptSheet({
    super.key,
    this.transactionId = 'TRX-20261128-014',
    this.queueNumber = '#A-014',
    this.fishermanName = "Moh. Syafi'i",
    this.boatName = 'KM Bintang Laut (< 5 GT)',
    this.recommendationNumber = 'REK-DKP-2026-084',
    this.engineName = 'Mesin 10 PK',
    this.liters = 30.0,
    this.pricePerLiter = 6800.0,
    required this.transactionTime,
    this.operatorName = 'Bpk. Sugiono (Nozzle 01)',
    this.quotaBefore = 120.0,
    this.remainingQuota = 90.0,
  });

  static void show(
    BuildContext context, {
    String? transactionId,
    String? queueNumber,
    String? fishermanName,
    String? boatName,
    String? recommendationNumber,
    String? engineName,
    double? liters,
    double? pricePerLiter,
    DateTime? transactionTime,
    String? operatorName,
    double? quotaBefore,
    double? remainingQuota,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DigitalReceiptSheet(
        transactionId: transactionId ?? 'TRX-20261128-014',
        queueNumber: queueNumber ?? '#A-014',
        fishermanName: fishermanName ?? "Moh. Syafi'i",
        boatName: boatName ?? 'KM Bintang Laut (< 5 GT)',
        recommendationNumber: recommendationNumber ?? 'REK-DKP-2026-084',
        engineName: engineName ?? 'Mesin 10 PK',
        liters: liters ?? 30.0,
        pricePerLiter: pricePerLiter ?? 6800.0,
        transactionTime: transactionTime ?? DateTime.now(),
        operatorName: operatorName ?? 'Bpk. Sugiono (Nozzle 01)',
        quotaBefore: quotaBefore ?? 120.0,
        remainingQuota: remainingQuota ?? 90.0,
      ),
    );
  }

  double get totalPrice => liters * pricePerLiter;

  String _formatCurrency(double amount) {
    final intVal = amount.toInt();
    final str = intVal.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count % 3 == 0 && i > 0) {
        buffer.write('.');
      }
    }
    return 'Rp ${buffer.toString().split('').reversed.join('')}';
  }

  String _formatDateTime(DateTime dt) {
    const months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    final day = dt.day.toString().padLeft(2, '0');
    final month = months[dt.month];
    final year = dt.year;
    final hour = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$day $month $year • $hour:$min WIB';
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return Container(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.92,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle
          const SizedBox(height: 12),
          Center(
            child: Container(
              width: 44,
              height: 4.5,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Header Modal: Judul & Tombol Tutup
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(LucideIcons.receipt, color: Color(0xFF0F2B48), size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Bukti Transaksi Resmi',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F2B48),
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(LucideIcons.x, color: Color(0xFF64748B), size: 22),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Tutup',
                ),
              ],
            ),
          ),

          const Divider(color: Color(0xFFF1F5F9), height: 1),

          // Body Struk (Scrollable)
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Column(
                children: [
                  // ==========================================
                  // KARTU STRUK FISIK (DENGAN TAMPILAN RESMI)
                  // ==========================================
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F2B48).withValues(alpha: 0.06),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. KOP SPBN BRANTA PESISIR
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                          decoration: const BoxDecoration(
                            color: Color(0xFF0F2B48),
                            borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF0284C7),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      LucideIcons.fuel,
                                      color: Colors.white,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'SPBN 54.693.01 BRANTA',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Dermaga Pelabuhan Branta, Pamekasan - Madura',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF16A34A).withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFF16A34A).withValues(alpha: 0.5)),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(LucideIcons.circleCheck, color: Color(0xFF4ADE80), size: 13),
                                    SizedBox(width: 5),
                                    Text(
                                      'TRANSAKSI LUNAS & SAH',
                                      style: TextStyle(
                                        color: Color(0xFF4ADE80),
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // 2. NOMOR TIKET & WAKTU
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          child: Column(
                            children: [
                              _buildReceiptRow('No. Transaksi', transactionId, isBold: true),
                              const SizedBox(height: 6),
                              _buildReceiptRow('Nomor Antrean', queueNumber, valueColor: const Color(0xFF0284C7), isBold: true),
                              const SizedBox(height: 6),
                              _buildReceiptRow('Waktu Pengisian', _formatDateTime(transactionTime)),
                              const SizedBox(height: 6),
                              _buildReceiptRow('Petugas Dispenser', operatorName),
                            ],
                          ),
                        ),

                        // Garis Putus-putus Khas Struk
                        _buildDashedLine(),

                        // 3. IDENTITAS NELAYAN & KAPAL DKP
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'DATA PENERIMA SUBSIDI (DKP)',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF64748B),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildReceiptRow('Nama Nelayan', fishermanName, isBold: true),
                              const SizedBox(height: 6),
                              _buildReceiptRow('Nama Perahu', boatName),
                              const SizedBox(height: 6),
                              _buildReceiptRow('No. Rekomendasi', recommendationNumber, valueColor: const Color(0xFF0F2B48)),
                              const SizedBox(height: 6),
                              _buildReceiptRow('Kapasitas Mesin', engineName),
                            ],
                          ),
                        ),

                        // Garis Putus-putus Khas Struk
                        _buildDashedLine(),

                        // 4. RINCIAN HARGA & TOTAL BAYAR
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'RINCIAN PEMBELIAN BBM',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF64748B),
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Bio Solar Subsidi',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0F2B48),
                                        ),
                                      ),
                                      Text(
                                        '${liters.toInt()} Liter @ ${_formatCurrency(pricePerLiter)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF64748B),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    _formatCurrency(totalPrice),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFF0F2B48),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'TOTAL DIBAYAR',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF0F2B48),
                                      ),
                                    ),
                                    Text(
                                      _formatCurrency(totalPrice),
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF16A34A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Garis Putus-putus Khas Struk
                        _buildDashedLine(),

                        // 5. STATUS JATAH KUOTA DKP SETELAH PENGISIAN
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF0FDF4),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: const Color(0xFFBBF7D0)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Row(
                                  children: [
                                    Icon(LucideIcons.pieChart, size: 15, color: Color(0xFF16A34A)),
                                    SizedBox(width: 6),
                                    Text(
                                      'Sisa Jatah Kuota DKP Anda',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF166534),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Jatah Awal: ${quotaBefore.toInt()} L',
                                      style: const TextStyle(fontSize: 11, color: Color(0xFF15803D)),
                                    ),
                                    Text(
                                      'Diisi: -${liters.toInt()} L',
                                      style: const TextStyle(fontSize: 11, color: Color(0xFFDC2626), fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      'Sisa: ${remainingQuota.toInt()} L',
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF166534), fontWeight: FontWeight.w900),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        // 6. QR CODE OTENTIKASI & VALIDASI POLAIRUD/SYAHBANDAR
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFAFAFA),
                            borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
                          ),
                          child: Column(
                            children: [
                              QrImageView(
                                data: 'STRUK-SPBN-BRANTA:$transactionId:$recommendationNumber:${liters.toInt()}L:LUNAS',
                                version: QrVersions.auto,
                                size: 100.0,
                                eyeStyle: const QrEyeStyle(
                                  eyeShape: QrEyeShape.square,
                                  color: Color(0xFF0F2B48),
                                ),
                                dataModuleStyle: const QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.square,
                                  color: Color(0xFF0F2B48),
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Scan QR untuk verifikasi keabsahan solar resmi\n(Bukti sah saat pemeriksaan oleh Syahbandar / Polairud)',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  color: Color(0xFF64748B),
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // ==========================================
                  // TOMBOL AKSI: SIMPAN STRUK & TUTUP
                  // ==========================================
                  Row(
                    children: [
                      // Tombol Salin Rincian / Simpan
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              final textData = '''
=== BUKTI TRANSAKSI SPBN BRANTA ===
No. Transaksi : $transactionId
Nomor Tiket   : $queueNumber
Nelayan       : $fishermanName ($boatName)
Surat DKP     : $recommendationNumber
Volume Solar  : ${liters.toInt()} Liter
Total Bayar   : ${_formatCurrency(totalPrice)} (LUNAS)
Sisa Kuota DKP: ${remainingQuota.toInt()} Liter
Waktu         : ${_formatDateTime(transactionTime)}
===================================
''';
                              Clipboard.setData(ClipboardData(text: textData));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Rincian struk berhasil disalin ke papan klip!'),
                                  backgroundColor: AppColors.success,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            icon: const Icon(LucideIcons.copy, size: 17),
                            label: const Text(
                              'Salin Bukti',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F2B48),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Tombol Tutup
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF334155),
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Tutup Struk',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptRow(String label, String value, {bool isBold = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: Color(0xFF64748B),
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: valueColor ?? const Color(0xFF0F2B48),
          ),
        ),
      ],
    );
  }

  Widget _buildDashedLine() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.constrainWidth();
        const dashWidth = 5.0;
        const dashSpace = 3.5;
        final count = (width / (dashWidth + dashSpace)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(count, (_) {
            return Container(
              width: dashWidth,
              height: 1.2,
              margin: const EdgeInsets.symmetric(horizontal: dashSpace / 2),
              color: const Color(0xFFCBD5E1),
            );
          }),
        );
      },
    );
  }
}
