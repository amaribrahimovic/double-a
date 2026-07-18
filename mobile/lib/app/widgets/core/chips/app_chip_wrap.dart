import 'package:flutter/material.dart';

import '../../../core/styles/style_constants.dart';
import '../labels/section_label.dart';
import 'app_choice_chip.dart';

/// A labelled group of selectable chips plus an `+ Custom` chip, laid out in a
/// wrapping row. The parent owns selection state and passes it in; this widget
/// is purely presentational. See DESIGN.md → AppChipWrap.
class AppChipWrap extends StatelessWidget {
  const AppChipWrap({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onToggle,
    this.onAddCustom,
    this.customLabel = 'Custom',
  });

  /// Section label, e.g. `YOU SOUND`.
  final String label;

  /// All chip labels in display order (suggested first, then custom values).
  final List<String> options;

  /// Currently-selected labels.
  final Set<String> selected;

  /// Called when a chip is tapped (toggle). The parent enforces "min one".
  final ValueChanged<String> onToggle;

  /// Called when the `+ Custom` chip is tapped. Omit to hide it.
  final VoidCallback? onAddCustom;

  final String customLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(label),
        const SizedBox(height: 10),
        Wrap(
          spacing: StyleConstants.spaceSm,
          runSpacing: StyleConstants.spaceSm,
          children: [
            for (final option in options)
              AppChoiceChip(
                label: option,
                selected: selected.contains(option),
                onTap: () => onToggle(option),
              ),
            if (onAddCustom != null)
              AppChoiceChip(
                label: customLabel,
                variant: ChipVariant.add,
                onTap: onAddCustom,
              ),
          ],
        ),
      ],
    );
  }
}
