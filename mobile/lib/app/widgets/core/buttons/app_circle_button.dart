import 'package:flutter/material.dart';

import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';

/// A round ghost affordance — a soft `ink @ 6%` circle with a centered glyph.
///
/// Used by [AppTopBar] for back / close and anywhere a compact round icon
/// button is needed. Pass either [glyph] (a character like `‹` / `✕`) or an
/// [icon]. See DESIGN.md → AppCircleButton.
class AppCircleButton extends StatelessWidget {
  const AppCircleButton({
    super.key,
    this.glyph,
    this.icon,
    this.onTap,
    this.size = StyleConstants.circleButton,
    this.glyphSize = 18,
    this.background,
    this.foreground,
  }) : assert(glyph != null || icon != null, 'Provide a glyph or an icon');

  final String? glyph;
  final IconData? icon;
  final VoidCallback? onTap;
  final double size;
  final double glyphSize;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final fg = foreground ?? AppColors.ink;
    return Semantics(
      button: true,
      child: Material(
        color: background ?? AppColors.ghostFill,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Center(
              child: icon != null
                  ? Icon(icon, size: glyphSize, color: fg)
                  : Text(
                      glyph!,
                      style: TextStyle(
                        fontSize: glyphSize,
                        height: 1,
                        color: fg,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
