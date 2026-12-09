import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../utils/responsive.dart';

/// Abre um [Dialog] centralizado no Web desktop e mantém o
/// [showModalBottomSheet] original intacto no mobile.
Future<T?> showAdaptiveSheetOrDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useSafeArea = true,
  bool showDragHandle = false,
  Color? backgroundColor,
  double maxDialogWidth = 520,
  double? maxDialogHeight,
  bool wrapDialogSurface = false,
}) {
  if (!Responsive.isWebDesktop(context)) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      useSafeArea: useSafeArea,
      showDragHandle: showDragHandle,
      backgroundColor: backgroundColor,
      builder: builder,
    );
  }

  final isDark = Theme.of(context).brightness == Brightness.dark;

  return showDialog<T>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: isDark ? 0.65 : 0.45),
    builder: (dialogContext) {
      final content = builder(dialogContext);
      final wrapped = wrapDialogSurface
          ? ClipRRect(
              borderRadius: BorderRadius.circular(AppDimensions.radius2Xl),
              child: Material(color: AppColors.surface, child: content),
            )
          : content;

      return Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(AppDimensions.xxl),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxDialogWidth,
            maxHeight: maxDialogHeight ?? double.infinity,
          ),
          child: wrapped,
        ),
      );
    },
  );
}
