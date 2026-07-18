import 'package:flutter/material.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';

/// White rounded multiline text field styled per the Overtone design: hairline
/// border, soft shadow, coral cursor, an optional bottom-left [footer]
/// (e.g. `33 WORDS · ~13s`) and an optional [trailingAction] (e.g. a Paste
/// button) pinned top-right. See DESIGN.md → AppTextArea.
class AppTextArea extends StatelessWidget {
  const AppTextArea({
    super.key,
    required this.controller,
    this.hintText,
    this.footer,
    this.trailingAction,
    this.height,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? hintText;
  final String? footer;
  final Widget? trailingAction;

  /// Fixed height for the field. Leave null to let the parent size it (e.g.
  /// inside an [Expanded] so the field fills the remaining space).
  final double? height;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(StyleConstants.spaceMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(StyleConstants.radiusInput),
        border: Border.all(color: AppColors.ink.withValues(alpha: 0.10)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              cursorColor: AppColors.primary,
              cursorWidth: 2,
              style: AppTextStyle.body,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: hintText,
                hintStyle:
                    AppTextStyle.body.copyWith(color: AppColors.inkFaint),
                contentPadding:
                    EdgeInsets.only(bottom: footer != null ? 22 : 0),
              ),
            ),
          ),
          if (trailingAction != null)
            Positioned(top: 0, right: 0, child: trailingAction!),
          if (footer != null)
            Positioned(
              left: 0,
              bottom: 0,
              child: Text(
                footer!,
                style: AppTextStyle.meta.copyWith(color: AppColors.inkFaint),
              ),
            ),
        ],
      ),
    );
  }
}
