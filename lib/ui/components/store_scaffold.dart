import 'package:ideal_store/utils/core.dart';
import 'package:ideal_store/navigation/app_router.dart';
import 'package:ideal_store/ui/ideal_ui.dart';

import 'desk_background.dart';

/// Full-screen routes with desk gradient behind a transparent app bar.
class StoreScaffold extends SignalConsumer {
  const StoreScaffold({
    required this.title,
    required this.body,
    super.key,
    this.actions,
    this.onBack,
    this.floatingActionButton,
  });

  final String title;
  final Widget body;
  final List<Widget>? actions;
  final VoidCallback? onBack;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(title),
        leading: BackButton(
          onPressed: onBack ?? () => storeRouter().pop(),
        ),
        actions: actions,
      ),
      floatingActionButton: floatingActionButton,
      body: Stack(
        children: [
          const Positioned.fill(child: DeskBackground()),
          SafeArea(child: body),
        ],
      ),
    );
  }
}
