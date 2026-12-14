import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/ui/ideal_ui.dart';

import 'empty_state.dart';

class NotFoundPanel extends SignalConsumer {
  const NotFoundPanel({
    required this.title,
    super.key,
    this.message = 'It may have been removed.',
    this.onBack,
  });

  final String title;
  final String message;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.search_off_outlined,
      title: title,
      message: message,
      actionLabel: onBack != null ? 'Go back' : null,
      onAction: onBack,
    );
  }
}