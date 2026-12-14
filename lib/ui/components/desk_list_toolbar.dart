import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/ui/ideal_ui.dart';

/// Shared top bar for desk tab list screens (search + actions).
class DeskListToolbar extends SignalConsumer {
  const DeskListToolbar({
    super.key,
    this.search,
    this.actions = const [],
  });

  final Widget? search;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
      child: Row(
        children: [
          if (search != null) Expanded(child: search!),
          for (var i = 0; i < actions.length; i++) ...[
            if (search != null || i > 0) const SizedBox(width: 4),
            actions[i],
          ],
        ],
      ),
    );
  }
}
