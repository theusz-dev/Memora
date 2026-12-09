import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/widgets/glass_panel.dart';
import '../../../../core/widgets/pressable_scale.dart';
import '../../data/agent_text.dart';

/// Bottom input bar for the chat screen.
class ChatInputBar extends StatelessWidget {
  const ChatInputBar({
    super.key,
    required this.isDark,
    required this.controller,
    required this.onSend,
    required this.enabled,
    required this.isSending,
  });

  final bool isDark;
  final TextEditingController controller;
  final VoidCallback onSend;
  final bool enabled;
  final bool isSending;

  @override
  Widget build(BuildContext context) {
    final isWebDesktop = Responsive.isWebDesktop(context);
    final canSend = enabled && !isSending;

    final textField = TextField(
      controller: controller,
      enabled: canSend,
      minLines: 1,
      maxLines: isWebDesktop ? 5 : 4,
      textInputAction: TextInputAction.newline,
      style: AppTypography.bodyLarge.copyWith(
        color: AppColors.textPrimary,
        fontSize: 16,
      ),
      decoration: InputDecoration(
        hintText: AgentText.inputPlaceholder,
        hintStyle: AppTypography.bodyLarge.copyWith(
          color: AppColors.textTertiary,
        ),
        suffixIcon: Icon(
          Icons.mic_none_outlined,
          color: AppColors.textTertiary,
          size: 20,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.lg,
          vertical: 12,
        ),
        filled: true,
        fillColor: isDark
            ? AppColors.surfaceMuted.withValues(alpha: 0.5)
            : AppColors.surface.withValues(alpha: 0.6),
      ),
    );

    final inputWidget = isWebDesktop
        ? Focus(
            onKeyEvent: (node, event) {
              if (!canSend || event is! KeyDownEvent) {
                return KeyEventResult.ignored;
              }
              final isEnter =
                  event.logicalKey == LogicalKeyboardKey.enter ||
                  event.logicalKey == LogicalKeyboardKey.numpadEnter;
              if (isEnter && !HardwareKeyboard.instance.isShiftPressed) {
                onSend();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            },
            child: textField,
          )
        : textField;

    return GlassPanel(
      isDark: isDark,
      showGlow: false,
      showTopHighlight: true,
      borderRadius: isWebDesktop
          ? BorderRadius.circular(AppDimensions.radius2Xl)
          : const BorderRadius.only(
              topLeft: Radius.circular(AppDimensions.radius2Xl),
              topRight: Radius.circular(AppDimensions.radius2Xl),
            ),
      padding: const EdgeInsets.all(AppDimensions.md),
      child: SafeArea(
        top: false,
        bottom: !isWebDesktop,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(bottom: AppDimensions.md),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.md,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(
                    alpha: isDark ? 0.12 : 0.06,
                  ),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: AppColors.primary,
                      size: 11,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'TUTOR ATIVO • Consultando cards do deck',
                      style: AppTypography.labelSmall.copyWith(
                        color: isDark
                            ? AppColors.textSecondary
                            : AppColors.primary,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: inputWidget),
                const SizedBox(width: AppDimensions.sm),
                _SendButton(
                  onPressed: canSend ? onSend : null,
                  isSending: isSending,
                ),
              ],
            ),
            if (isWebDesktop) ...[
              const SizedBox(height: AppDimensions.xs),
              Text(
                AgentText.webSendHint,
                textAlign: TextAlign.right,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textTertiary,
                  fontSize: 10,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.onPressed, required this.isSending});

  final VoidCallback? onPressed;
  final bool isSending;

  @override
  Widget build(BuildContext context) {
    final active = onPressed != null;

    return PressableScale(
      onTap: onPressed,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active
              ? AppColors.primary
              : AppColors.borderStrong.withValues(alpha: 0.35),
        ),
        child: Center(
          child: isSending
              ? SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.onPrimary,
                  ),
                )
              : Icon(
                  Icons.arrow_upward,
                  color: active ? AppColors.onPrimary : AppColors.textTertiary,
                  size: 20,
                ),
        ),
      ),
    );
  }
}
