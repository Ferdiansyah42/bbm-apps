import 'package:material_ui/material_ui.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Motion & Scroll-Reveal Component (Intersection Observer equivalent in Flutter).
/// 
/// Fitur:
/// 1. Fade-in On Scroll / Scroll Reveal (Intersection Observer):
///    Mendeteksi saat widget masuk ke dalam viewport layar (via VisibilityDetector).
///    Animasi fade-in, slide-up, dan scale halus baru dipicu saat elemen terlihat oleh mata.
/// 2. Efek Hover: Transform translateY ke atas (-3.5px) saat pointer kursor berada di atas card.
/// 3. Efek Tap/Click: Micro-scale down lembut saat card ditekan.
/// 4. Animate Once: Begitu kartu sudah masuk pandangan, status terkunci (tidak berkedip saat scroll bolak-balik).
class MotionCard extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration? delay;
  final Duration duration;
  final bool enableHover;
  final double hoverOffsetY;
  final VoidCallback? onTap;

  /// Mengaktifkan teknik Intersection Observer (Fade-In on Scroll)
  final bool enableScrollReveal;

  /// Ambang batas persentase visibilitas untuk memicu animasi (default 10% terlihat)
  final double visibleThreshold;

  const MotionCard({
    super.key,
    required this.child,
    this.index = 0,
    this.delay,
    this.duration = const Duration(milliseconds: 380),
    this.enableHover = true,
    this.hoverOffsetY = -3.5,
    this.onTap,
    this.enableScrollReveal = true,
    this.visibleThreshold = 0.10,
  });

  @override
  State<MotionCard> createState() => _MotionCardState();
}

class _MotionCardState extends State<MotionCard> {
  late final Key _visibilityKey;
  bool _isRevealed = false;
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _visibilityKey = widget.key ?? UniqueKey();
    if (!widget.enableScrollReveal) {
      _isRevealed = true;
    }
  }

  void _handleVisibilityChanged(VisibilityInfo info) {
    if (!_isRevealed && info.visibleFraction >= widget.visibleThreshold) {
      final effectiveDelay = widget.delay ??
          Duration(milliseconds: (widget.index * 60).clamp(0, 300));

      if (effectiveDelay == Duration.zero) {
        if (mounted) setState(() => _isRevealed = true);
      } else {
        Future.delayed(effectiveDelay, () {
          if (mounted && !_isRevealed) {
            setState(() => _isRevealed = true);
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget content = widget.child;

    if (widget.enableHover) {
      content = MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        cursor: widget.onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: GestureDetector(
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            transform: Matrix4.identity()
              ..translateByDouble(
                0.0,
                _isPressed ? 1.0 : (_isHovered ? widget.hoverOffsetY : 0.0),
                0.0,
                1.0,
              )
              ..scaleByDouble(
                _isPressed ? 0.985 : 1.0,
                _isPressed ? 0.985 : 1.0,
                1.0,
                1.0,
              ),
            child: widget.child,
          ),
        ),
      );
    } else if (widget.onTap != null) {
      content = GestureDetector(
        onTap: widget.onTap,
        child: content,
      );
    }

    if (widget.enableScrollReveal) {
      content = AnimatedOpacity(
        opacity: _isRevealed ? 1.0 : 0.0,
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        child: AnimatedSlide(
          offset: _isRevealed ? Offset.zero : const Offset(0, 0.07),
          duration: widget.duration,
          curve: Curves.easeOutCubic,
          child: content,
        ),
      );

      return VisibilityDetector(
        key: _visibilityKey,
        onVisibilityChanged: _handleVisibilityChanged,
        child: content,
      );
    }

    return content;
  }
}
