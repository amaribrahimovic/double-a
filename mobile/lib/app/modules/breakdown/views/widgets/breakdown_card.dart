import 'package:flutter/material.dart';

import '../../../../core/styles/app_text_style.dart';
import '../../../../core/styles/colors.dart';
import '../../../../core/styles/style_constants.dart';
import '../../../../domain/delivery/entities/segment_breakdown.dart';

/// One white card in the full-breakdown list: a numbered segment, its spoken
/// text, a clean/mistake status pill, the mistakes heard, and the coaching note.
/// Clean segments lean green; segments with mistakes lean coral.
class BreakdownCard extends StatelessWidget {
  const BreakdownCard({
    super.key,
    required this.index,
    required this.segment,
  });

  /// 1-based position in the list (for the leading number badge).
  final int index;
  final SegmentBreakdown segment;

  @override
  Widget build(BuildContext context) {
    final clean = segment.isClean;
    final accent = clean ? AppColors.success : AppColors.primary;

    return Container(
      padding: const EdgeInsets.all(StyleConstants.spaceMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(StyleConstants.radiusCard),
        border: Border.all(color: AppColors.ink.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _NumberBadge(index: index, accent: accent),
              const SizedBox(width: 11),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    segment.text,
                    style: AppTextStyle.body.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: StyleConstants.spaceMd),
          _StatusPill(clean: clean, count: segment.mistakes.length),
          if (!clean) ...[
            const SizedBox(height: StyleConstants.spaceMd),
            ...segment.mistakes.map(
              (m) => _MistakeRow(text: m),
            ),
          ],
          if (segment.note.isNotEmpty) ...[
            const SizedBox(height: StyleConstants.spaceMd),
            _NoteBlock(note: segment.note, accent: accent),
          ],
        ],
      ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge({required this.index, required this.accent});

  final int index;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(StyleConstants.radiusSm),
      ),
      child: Text(
        index.toString().padLeft(2, '0'),
        style: AppTextStyle.mono.copyWith(color: accent, fontSize: 11),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.clean, required this.count});

  final bool clean;
  final int count;

  @override
  Widget build(BuildContext context) {
    final color = clean ? AppColors.success : AppColors.primaryDark;
    final label = clean
        ? 'DELIVERED WELL'
        : '$count ${count == 1 ? 'NOTE' : 'NOTES'}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(StyleConstants.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            clean ? Icons.check_rounded : Icons.graphic_eq_rounded,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyle.label.copyWith(color: color, letterSpacing: 1.4),
          ),
        ],
      ),
    );
  }
}

class _MistakeRow extends StatelessWidget {
  const _MistakeRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: StyleConstants.spaceSm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 7),
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: AppTextStyle.body.copyWith(fontSize: 14)),
          ),
        ],
      ),
    );
  }
}

class _NoteBlock extends StatelessWidget {
  const _NoteBlock({required this.note, required this.accent});

  final String note;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(StyleConstants.radiusMd),
        border: Border.all(color: accent.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'NOTE',
            style: AppTextStyle.label.copyWith(
              color: accent,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 5),
          Text(note, style: AppTextStyle.body.copyWith(fontSize: 14)),
        ],
      ),
    );
  }
}
