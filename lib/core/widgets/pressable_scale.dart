import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';

/// Subtle press feedback for tappable elements, with pointer hover cursor on
/// desktop/Web.
class PressableScale extends StatefulWidget {
  const PressableScale({
    super.key,
    required this.onTap,
    required this.child,
    this.scale = 0.97,
  });

  final VoidCallback? onTap;
  final Widget child;
  final double scale;

  @override
  State<PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<PressableScale> {
  var _pressed = false;
  var _hovered = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final isInteractive = widget.onTap != null;

    return MouseRegion(
      cursor: isInteractive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: isInteractive ? (_) => _setHovered(true) : null,
      onExit: isInteractive ? (_) => _setHovered(false) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onTapDown: isInteractive ? (_) => _setPressed(true) : null,
        onTapUp: isInteractive ? (_) => _setPressed(false) : null,
        onTapCancel: isInteractive ? () => _setPressed(false) : null,
        child: AnimatedScale(
          scale: _pressed ? widget.scale : 1,
          duration: AppDimensions.animFast,
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _hovered && !_pressed ? 0.94 : 1.0,
            duration: AppDimensions.animFast,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
