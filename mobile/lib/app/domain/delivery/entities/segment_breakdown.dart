/// One line of the per-segment delivery breakdown from `/analyze-delivery`
/// (`aiGeneratedData.fullBreakdown[]`). Pairs the segment's spoken text with the
/// mistakes Claude heard in it and a short coaching note. `mistakes` is empty
/// when the segment was delivered well.
class SegmentBreakdown {
  const SegmentBreakdown({
    required this.id,
    required this.text,
    required this.mistakes,
    required this.note,
  });

  /// Segment id — matches the plan's segment ids.
  final int id;

  /// The segment's spoken text.
  final String text;

  /// The mistakes heard in this segment; empty if delivered well.
  final List<String> mistakes;

  /// A short per-segment coaching note.
  final String note;

  /// True when there were no mistakes in this segment.
  bool get isClean => mistakes.isEmpty;
}
