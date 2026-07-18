import 'package:flutter/material.dart';

import '../../../core/styles/app_text_style.dart';
import '../../../core/styles/colors.dart';

/// An uppercase Space-Mono section label, optionally with a coral accent value
/// pushed to the right (e.g. `ENERGY ………… HIGH`). See DESIGN.md → SectionLabel.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final label = Text(text.toUpperCase(), style: AppTextStyle.label);
    if (trailing == null) return label;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        label,
        Text(
          trailing!.toUpperCase(),
          style: AppTextStyle.mono
              .copyWith(color: AppColors.primaryDark, fontSize: 11),
        ),
      ],
    );
  }
}
