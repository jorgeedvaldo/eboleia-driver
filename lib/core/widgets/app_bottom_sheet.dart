import 'package:material_ui/material_ui.dart';
import 'package:ride_sharing_user_app/core/theme/app_colors.dart';
import 'package:ride_sharing_user_app/core/theme/app_radius.dart';
import 'package:ride_sharing_user_app/core/theme/app_spacing.dart';
import 'package:ride_sharing_user_app/core/theme/app_typography.dart';
import 'package:ride_sharing_user_app/core/widgets/app_button.dart';

/// Drag handle shown at the top of every sheet.
class AppSheetHandle extends StatelessWidget {
  const AppSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
        child: Container(
      width: 40,
      height: 4,
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration:
          BoxDecoration(color: Theme.of(context).dividerColor, borderRadius: BorderRadius.circular(AppRadius.pill)),
    ));
  }
}

/// Opens a modal bottom sheet with the design-system shape (radius 24),
/// handle, safe-area and keyboard padding.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
  bool isDismissible = true,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isDismissible: isDismissible,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    backgroundColor: Theme.of(context).cardColor,
    shape: const RoundedRectangleBorder(borderRadius: AppRadius.modalTopRadius),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
          top: false,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const AppSheetHandle(),
            if (title != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
                child: Text(title,
                    style: AppTypography.heading3.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color)),
              ),
            Flexible(child: builder(context)),
          ])),
    ),
  );
}

/// Confirmation dialog with the design-system shape and buttons.
Future<bool?> showAppConfirmDialog({
  required BuildContext context,
  required String title,
  String? message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.modalRadius),
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(title,
              textAlign: TextAlign.center,
              style: AppTypography.heading3.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color)),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(message,
                textAlign: TextAlign.center,
                style: AppTypography.bodyRegular.copyWith(color: Theme.of(context).hintColor)),
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(children: [
            Expanded(
                child: AppButton.outline(
                    label: cancelLabel,
                    outlineColor: AppColors.border,
                    onPressed: () => Navigator.of(context).pop(false))),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
                child: destructive
                    ? AppButton.destructive(label: confirmLabel, onPressed: () => Navigator.of(context).pop(true))
                    : AppButton(label: confirmLabel, onPressed: () => Navigator.of(context).pop(true))),
          ]),
        ]),
      ),
    ),
  );
}
