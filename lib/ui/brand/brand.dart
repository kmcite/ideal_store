import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/ui/ideal_ui.dart';

/// Shared brand palette — matches [idealStoreLightTheme] / desk gradient.
abstract final class BrandColors {
  static const green = Color(0xFF1B6B4A);
  static const greenLight = Color(0xFF2E9B6E);
  static const gold = Color(0xFFE8B84A);
  static const cream = Color(0xFFFAFAF8);
  static const desk = Color(0xFFF2F0EB);
  static const ink = Color(0xFF1A1F1C);
}

/// Launcher / splash artwork (`assets/brand/`).
class BrandMark extends SignalConsumer {
  const BrandMark({
    super.key,
    this.size = 48,
    this.borderRadius = 14,
  });

  final double size;
  final double borderRadius;

  static const _asset = 'assets/brand/app_icon.jpg';

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Image.asset(
        _asset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _fallback(context),
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(
        Icons.storefront_rounded,
        color: scheme.onPrimaryContainer,
        size: size * 0.55,
      ),
    );
  }
}