import 'package:flutter/material.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';

/// The primary call-to-action: a 52px coral pill with white [label] text, a
/// coral drop shadow and an optional [trailingIcon]. Shows a spinner and
/// disables while [isLoading]. See DESIGN.md → AppCtaButton.
class AppCtaButton extends StatelessWidget {
  const AppCtaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.trailingIcon,
    this.isLoading = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? trailingIcon;
  final bool isLoading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final active = enabled && !isLoading && onPressed != null;
    return Opacity(
      opacity: active ? 1 : 0.4,
      child: Semantics(
        button: true,
        enabled: active,
        label: label,
        child: GestureDetector(
          onTap: active ? onPressed : null,
          child: Container(
            height: StyleConstants.ctaHeight,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(StyleConstants.radiusButton),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: AppColors.coralShadow,
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: AppTextStyle.button
                              .copyWith(color: Colors.white),
                        ),
                        if (trailingIcon != null) ...[
                          const SizedBox(width: StyleConstants.spaceSm),
                          Icon(trailingIcon, size: 18, color: Colors.white),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
