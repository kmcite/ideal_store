import 'package:ideal_store/utils/core.dart';

import 'dart:ui';

import 'package:ideal_store/ui/ideal_ui.dart';

class GlassPanel extends SignalConsumer {
  const GlassPanel({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(12),
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
  });

  final Widget child;
  final EdgeInsets padding;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            color: (isDark ? const Color(0xFF1A211E) : Colors.white).withValues(
              alpha: isDark ? 0.72 : 0.68,
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: isDark ? 0.1 : 0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.06),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class GlassPillTile extends SignalConsumer {
  const GlassPillTile({
    required this.title,
    required this.subtitle,
    super.key,
    this.leading,
    this.onTap,
    this.trailing,
    this.accent,
  });

  final String title;
  final String subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: GlassPanel(
          borderRadius: const BorderRadius.all(Radius.circular(18)),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              if (accent != null) ...[
                Container(
                  width: 4,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class PersonGlyph extends SignalConsumer {
  const PersonGlyph({
    required this.name,
    super.key,
    this.owes = false,
  });

  final String name;
  final bool owes;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return CircleAvatar(
      backgroundColor: owes
          ? scheme.tertiaryContainer
          : scheme.secondaryContainer,
      foregroundColor: owes
          ? scheme.onTertiaryContainer
          : scheme.onSecondaryContainer,
      child: Text(letter, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}

class ProductGlyph extends SignalConsumer {
  const ProductGlyph({required this.name, super.key, this.lowStock = false});

  final String name;
  final bool lowStock;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return CircleAvatar(
      backgroundColor: lowStock
          ? scheme.errorContainer
          : scheme.primaryContainer,
      foregroundColor: lowStock
          ? scheme.onErrorContainer
          : scheme.onPrimaryContainer,
      child: Text(letter, style: const TextStyle(fontWeight: FontWeight.w700)),
    );
  }
}

class const StatusChip({
  required final String label,
  super.key,
  final Color? color,
}) extends SignalConsumer {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = color ?? scheme.secondaryContainer;
    final fg = color != null ? Colors.white : scheme.onSecondaryContainer;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class WorthBadge extends SignalConsumer {
  const WorthBadge({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE8B84A).withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFE8B84A).withValues(alpha: 0.5),
        ),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
