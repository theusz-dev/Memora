import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/glass_panel.dart';
import '../drive_sync_controller.dart';
import '../drive_sync_text.dart';

class DriveSyncPanel extends ConsumerWidget {
  const DriveSyncPanel({super.key, required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(driveSyncControllerProvider);
    final controller = ref.read(driveSyncControllerProvider.notifier);
    final account = state.account;
    final shouldConnect = account == null || state.needsAuthorization;

    return GlassPanel(
      isDark: isDark,
      padding: const EdgeInsets.all(AppDimensions.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(DriveSyncText.title, style: AppTypography.headingMedium),
          const SizedBox(height: AppDimensions.sm),
          Text(account?.email ?? DriveSyncText.setup),
          if (account != null && state.lastSyncedAt != null) ...[
            const SizedBox(height: AppDimensions.xs),
            Text(
              DriveSyncText.lastSynced(state.lastSyncedAt!),
              style: AppTypography.bodySmall,
            ),
          ],
          if (state.message case final message?) ...[
            const SizedBox(height: AppDimensions.sm),
            Text(message),
          ],
          const SizedBox(height: AppDimensions.md),
          AppButton(
            label: account == null
                ? DriveSyncText.connect
                : shouldConnect
                ? DriveSyncText.reconnect
                : DriveSyncText.syncNow,
            icon: shouldConnect ? Icons.cloud_outlined : Icons.sync,
            isLoading: state.busy,
            onPressed: shouldConnect
                ? controller.connect
                : () => controller.sync(showStatus: true),
          ),
          if (account != null)
            AppButton(
              label: DriveSyncText.disconnect,
              variant: AppButtonVariant.text,
              onPressed: state.busy ? null : controller.disconnect,
            ),
        ],
      ),
    );
  }
}
