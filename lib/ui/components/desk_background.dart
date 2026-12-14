import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/ui/ideal_ui.dart';

import '../brand/brand.dart';

/// Soft shop-floor gradient behind the main desk.
class DeskBackground extends SignalConsumer {
  const DeskBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFF0A0F0D),
                  const Color(0xFF152019),
                  const Color(0xFF0F1412),
                ]
              : [
                  const Color(0xFFF7F4EE),
                  const Color(0xFFE8F0EB),
                  BrandColors.desk,
                ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -80,
            right: -40,
            child: _orb(
              isDark ? BrandColors.greenLight : BrandColors.green,
              220,
            ),
          ),
          Positioned(
            bottom: 120,
            left: -60,
            child: _orb(
              BrandColors.gold,
              160,
              opacity: isDark ? 0.12 : 0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _orb(Color color, double size, {double opacity = 0.18}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: opacity),
      ),
    );
  }
}
