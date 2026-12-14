import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../features/siantri_solar/models/siantri_models.dart';

/// Widget Tiket Antrean model Horizontal Split Boarding Pass (dengan QR Code di sisi kanan).
class BoardingPassTicketCard extends StatelessWidget {
  final SiAntriTicket ticket;
  final bool isMyTurn;
  final int queuesAhead;
  final VoidCallback onQrTap;

  const BoardingPassTicketCard({
    super.key,
    required this.ticket,
    required this.isMyTurn,
    required this.queuesAhead,
    required this.onQrTap,
  });

  String _formatShortDate(DateTime date) {
    const days = ['SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB', 'MIN'];
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MEI',
      'JUN',
      'JUL',
      'AGU',
      'SEP',
      'OKT',
      'NOV',
      'DES',
    ];
    final dayName = days[(date.weekday - 1).clamp(0, 6)];
    final monthName = months[(date.month - 1).clamp(0, 11)];
    return '$dayName ${date.day} $monthName';
  }

  String _formatCompactRupiah(double liters) {
    final total = (liters * 6800).round();
    final str = total.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final posFromEnd = str.length - i;
      buffer.write(str[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buffer.write('.');
      }
    }
    return 'Rp ${buffer.toString()}';
  }

  @override
  Widget build(BuildContext context) {
    final liters = ticket.requestedLiters.toInt();
    final shortEngine = ticket.engineTier.name.replaceAll('Mesin ', '');
    final statusShort = isMyTurn
        ? 'Di Nozzle'
        : (queuesAhead == 1 ? 'Berikutnya' : 'Ke-${queuesAhead + 1}');
    final waitLabel = isMyTurn
        ? 'Sekarang'
        : (queuesAhead <= 1 ? '~8 mnt' : '~${queuesAhead * 8} mnt');
    final headerColor = const Color(0xFF0D9488);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F2B48).withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipPath(
        clipper: _BoardingPassClipper(splitFraction: 0.65, notchRadius: 9),
        child: Container(
          color: Colors.white,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ==========================================
              // 1. STRIP HEADER ATAS (SOLID TEAL CERAH)
              // ==========================================
              Container(
                color: headerColor,
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    // Header Kiri (65%)
                    const Expanded(
                      flex: 65,
                      child: Padding(
                        padding: EdgeInsets.only(left: 16, right: 10),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.ship,
                              color: Color(0xFFFDE68A),
                              size: 15,
                            ),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'SiAntri Solar',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Header Kanan Stub (35%)
                    Expanded(
                      flex: 35,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          _formatShortDate(ticket.createdAt),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ==========================================
              // 2. BADAN TIKET (KIRI UTAMA 65% | SOBEKAN | KANAN STUB QR 35%)
              // ==========================================
              SizedBox(
                height: 200,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // BAGIAN KIRI: INFO ANTREAN & PERJALANAN KE DISPENSER
                    Expanded(
                      flex: 65,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(15, 14, 12, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Baris Label Atas (DERMAGA • estimasi • NOZZLE)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Flexible(
                                  child: Text(
                                    'DERMAGA',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF94A3B8),
                                      letterSpacing: 0.4,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    waitLabel,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: isMyTurn
                                          ? const Color(0xFF10B981)
                                          : headerColor,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Flexible(
                                  child: Text(
                                    'NOZZLE',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF94A3B8),
                                      letterSpacing: 0.4,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 2),

                            // Baris Kode Besar + Jalur Lengkung Kapal
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Text(
                                  'BRN',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F172A),
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    child: SizedBox(
                                      height: 24,
                                      child: CustomPaint(
                                        painter: _ArcRoutePainter(
                                          color: headerColor,
                                        ),
                                        child: Center(
                                          child: Padding(
                                            padding: const EdgeInsets.only(bottom: 5),
                                            child: Icon(
                                              LucideIcons.ship,
                                              size: 14,
                                              color: headerColor,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const Text(
                                  'DSP',
                                  style: TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F172A),
                                    letterSpacing: -0.5,
                                  ),
                                ),
                              ],
                            ),

                            // Baris Sub-nama Lokasi
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Branta Pesisir',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0D9488),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    'Pompa 1',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0D9488),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 6),

                            // Baris Jam & Volume Liter
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    ticket.formattedEstimatedTime,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1E293B),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    '$liters Liter',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFFF59E0B),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            // 3 Kolom Info Bawah (ANTREAN | MESIN | STATUS)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: _buildBottomInfoCol(
                                    'ANTREAN',
                                    ticket.queueNumber,
                                    CrossAxisAlignment.start,
                                  ),
                                ),
                                Expanded(
                                  child: _buildBottomInfoCol(
                                    'MESIN',
                                    shortEngine,
                                    CrossAxisAlignment.center,
                                  ),
                                ),
                                Expanded(
                                  child: _buildBottomInfoCol(
                                    'STATUS',
                                    statusShort,
                                    CrossAxisAlignment.end,
                                    valueColor: isMyTurn
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // GARIS PUTUS-PUTUS VERTIKAL (PERFORATED TEAR LINE)
                    SizedBox(
                      width: 1,
                      child: CustomPaint(
                        painter: _VerticalDashedLinePainter(
                          color: const Color(0xFFCBD5E1),
                        ),
                      ),
                    ),

                    // BAGIAN KANAN (STUB): ESTIMASI BIAYA + QR CODE
                    Expanded(
                      flex: 35,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 12, 10, 12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              children: [
                                const Text(
                                  'EST. BIAYA',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF94A3B8),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    _formatCompactRupiah(ticket.requestedLiters),
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w900,
                                      color: headerColor,
                                    ),
                                  ),
                                ),
                                const Text(
                                  'Solar Subsidi',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    color: Color(0xFF64748B),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 8),

                            // QR Code (Tap untuk perbesar)
                            GestureDetector(
                              onTap: onQrTap,
                              child: Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                        width: 1.2,
                                      ),
                                    ),
                                    child: QrImageView(
                                      data: ticket.qrData.isNotEmpty
                                          ? ticket.qrData
                                          : 'SIANTRI-PASS-${ticket.queueNumber}',
                                      version: QrVersions.auto,
                                      size: 66,
                                      padding: EdgeInsets.zero,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  const Text(
                                    'Tap QR',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF0D9488),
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
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomInfoCol(
    String label,
    String value,
    CrossAxisAlignment align, {
    Color valueColor = const Color(0xFF0F172A),
  }) {
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFF94A3B8),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

/// Clipper berbentuk Boarding Pass dengan lekukan setengah lingkaran di garis sobekan atas & bawah.
class _BoardingPassClipper extends CustomClipper<Path> {
  final double splitFraction;
  final double notchRadius;

  const _BoardingPassClipper({
    this.splitFraction = 0.65,
    this.notchRadius = 9.0,
  });

  @override
  Path getClip(Size size) {
    final splitX = size.width * splitFraction;
    final r = notchRadius;
    const corner = 20.0;

    final path = Path();
    // Mulai dari sudut kiri atas
    path.moveTo(0, corner);
    path.quadraticBezierTo(0, 0, corner, 0);

    // Garis atas menuju coakan sobekan atas
    path.lineTo(splitX - r, 0);
    path.arcToPoint(
      Offset(splitX + r, 0),
      radius: Radius.circular(r),
      clockwise: false,
    );

    // Garis atas kanan menuju sudut kanan atas
    path.lineTo(size.width - corner, 0);
    path.quadraticBezierTo(size.width, 0, size.width, corner);

    // Garis kanan menuju sudut kanan bawah
    path.lineTo(size.width, size.height - corner);
    path.quadraticBezierTo(
      size.width,
      size.height,
      size.width - corner,
      size.height,
    );

    // Garis bawah menuju coakan sobekan bawah
    path.lineTo(splitX + r, size.height);
    path.arcToPoint(
      Offset(splitX - r, size.height),
      radius: Radius.circular(r),
      clockwise: false,
    );

    // Garis bawah kiri menuju sudut kiri bawah
    path.lineTo(corner, size.height);
    path.quadraticBezierTo(0, size.height, 0, size.height - corner);

    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant _BoardingPassClipper oldClipper) {
    return oldClipper.splitFraction != splitFraction ||
        oldClipper.notchRadius != notchRadius;
  }
}

/// Garis putus-putus vertikal di garis sobekan tiket.
class _VerticalDashedLinePainter extends CustomPainter {
  final Color color;

  const _VerticalDashedLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;

    const dashHeight = 4.5;
    const dashSpace = 4.0;
    double y = 10;
    while (y < size.height - 10) {
      canvas.drawLine(Offset(0, y), Offset(0, y + dashHeight), paint);
      y += dashHeight + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Garis lengkung perjalanan dari BRN ke DSP (seperti garis pesawat di boarding pass).
class _ArcRoutePainter extends CustomPainter {
  final Color color;

  const _ArcRoutePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final leftPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final rightPaint = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Titik awal kiri
    canvas.drawCircle(Offset(3, size.height * 0.72), 2.5, dotPaint);

    // Lengkung kiri solid ke tengah
    final leftArc = Path()
      ..moveTo(5, size.height * 0.72)
      ..quadraticBezierTo(
        size.width * 0.25,
        size.height * 0.22,
        size.width * 0.42,
        size.height * 0.32,
      );
    canvas.drawPath(leftArc, leftPaint);

    // Lengkung kanan putus-putus ke tujuan
    final rightArc = Path()
      ..moveTo(size.width * 0.58, size.height * 0.32)
      ..quadraticBezierTo(
        size.width * 0.76,
        size.height * 0.22,
        size.width - 4,
        size.height * 0.72,
      );
    for (final metric in rightArc.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + 3.5).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), rightPaint);
        distance += 7.0;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
