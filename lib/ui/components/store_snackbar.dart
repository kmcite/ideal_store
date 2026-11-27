import 'package:ideal_store/ui/ideal_ui.dart';

/// Brief success/error feedback via the scaffold snack bar.
void showStoreSnack(
  BuildContext context,
  String message, {
  bool isError = false,
  Duration duration = const Duration(seconds: 4),
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger
    ..clearSnackBars()
    ..hideCurrentMaterialBanner();

  final scheme = Theme.of(context).colorScheme;
  final snackTheme = Theme.of(context).snackBarTheme;
  final bg = isError ? scheme.errorContainer : scheme.inverseSurface;
  final fg = isError ? scheme.onErrorContainer : scheme.onInverseSurface;
  final icon = isError ? Icons.error_outline : Icons.check_circle_outline;

  messenger.showSnackBar(
    SnackBar(
      duration: duration,
      behavior: snackTheme.behavior ?? SnackBarBehavior.floating,
      backgroundColor: bg,
      showCloseIcon: true,
      closeIconColor: fg,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      shape: snackTheme.shape ??
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      content: Row(
        children: [
          Icon(icon, color: fg, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: fg, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    ),
  );
}