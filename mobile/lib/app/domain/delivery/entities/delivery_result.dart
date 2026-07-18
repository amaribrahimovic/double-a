import 'segment_breakdown.dart';

/// The outcome of `POST /analyze-delivery` — how the recorded take measured up
/// against the chosen delivery plan. UI-facing entity for the Results screen
/// (Step 4): an overall match headline + verdict, supporting pitch/pace stats,
/// Claude's coaching cues, and a per-segment [fullBreakdown].
class DeliveryResult {
  const DeliveryResult({
    required this.score,
    required this.verdict,
    required this.comparedEmotions,
    required this.comparedEnergy,
    required this.pitchScore,
    required this.paceScore,
    required this.paceActualWpm,
    required this.paceTargetWpm,
    required this.paceVerdict,
    required this.coachingPrimary,
    required this.coachingAudienceNote,
    required this.fullBreakdown,
  });

  /// Overall delivery-match score, 0–100.
  final int score;

  /// One-line comparison of delivered vs. intended.
  final String verdict;

  /// The delivery emotions the creator was aiming for.
  final List<String> comparedEmotions;

  /// Target energy tier: `low` | `medium` | `high`.
  final String comparedEnergy;

  final int pitchScore;
  final int paceScore;
  final int paceActualWpm;
  final int paceTargetWpm;

  /// e.g. "slightly slow", "on pace", "a bit fast".
  final String paceVerdict;

  /// The single most useful coaching cue.
  final String coachingPrimary;

  /// One line tying the delivery to the target audience.
  final String coachingAudienceNote;

  /// Per-segment breakdown of what was delivered well vs. the mistakes heard,
  /// one entry per plan segment. Shown on the full-breakdown screen.
  final List<SegmentBreakdown> fullBreakdown;

  /// Number of breakdown segments that had at least one mistake.
  int get segmentsWithMistakes =>
      fullBreakdown.where((s) => !s.isClean).length;

  /// Qualitative label for the score ring.
  String get matchLabel {
    if (score >= 85) return 'Great match';
    if (score >= 70) return 'Strong match';
    if (score >= 50) return 'Getting there';
    return 'Keep at it';
  }
}
