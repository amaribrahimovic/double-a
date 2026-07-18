import 'package:flutter/material.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';

/// Visual variant of an [AppChoiceChip].
enum ChipVariant { normal, add }

/// A pill choice chip with three states (see DESIGN.md → AppChoiceChip):
/// - selected → coral fill, white text, leading `✓`, coral shadow.
/// - unselected → white fill, hairline border, ink text.
/// - add → dashed border, transparent fill, `+` prefix (used for "Custom").
class AppChoiceChip extends StatelessWidget {
  const AppChoiceChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.variant = ChipVariant.normal,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final ChipVariant variant;

  @override
  Widget build(BuildContext context) {
    if (variant == ChipVariant.add) {
      return _Pill(
        onTap: onTap,
        child: CustomPaint(
          painter: _DashedBorderPainter(
            color: AppColors.ink.withValues(alpha: 0.32),
            radius: StyleConstants.radiusPill,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              '+ $label',
              style: AppTextStyle.chip.copyWith(color: AppColors.inkMuted),
            ),
          ),
        ),
      );
    }

    return _Pill(
      onTap: onTap,
      child: AnimatedContainer(
        duration: StyleConstants.animFast,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(StyleConstants.radiusPill),
          border: selected
              ? null
              : Border.all(color: AppColors.ink.withValues(alpha: 0.14)),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.28),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Text('✓',
                  style: TextStyle(color: Colors.white, fontSize: 12)),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: (selected
                      ? AppTextStyle.chipSelected
                      : AppTextStyle.chip)
                  .copyWith(color: selected ? Colors.white : AppColors.ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(StyleConstants.radiusPill),
      child: InkWell(
        borderRadius: BorderRadius.circular(StyleConstants.radiusPill),
        onTap: onTap,
        child: child,
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius.clamp(0, size.height / 2)),
    );
    final path = Path()..addRRect(rrect);
    const dash = 4.0, gap = 3.0;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, d + dash),
          paint,
        );
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
