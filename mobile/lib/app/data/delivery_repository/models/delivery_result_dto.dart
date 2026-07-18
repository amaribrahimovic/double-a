import '../../../domain/delivery/entities/delivery_result.dart';
import '../../../domain/delivery/entities/segment_breakdown.dart';

/// Wire representation of the `POST /analyze-delivery` response. Only the
/// `aiGeneratedData` block is surfaced to the UI; `previousData` (the echoed
/// segments/intent) is ignored — the app already holds the plan.
class DeliveryResultDto {
  const DeliveryResultDto(this.result);

  final DeliveryResult result;

  factory DeliveryResultDto.fromJson(Map<String, dynamic> json) {
    final ai = json['aiGeneratedData'] as Map<String, dynamic>? ?? {};
    final headline = ai['headline'] as Map<String, dynamic>? ?? {};
    final comparedTo = headline['comparedTo'] as Map<String, dynamic>? ?? {};
    final stats = ai['supportingStats'] as Map<String, dynamic>? ?? {};
    final pitch = stats['pitchMatch'] as Map<String, dynamic>? ?? {};
    final pace = stats['pace'] as Map<String, dynamic>? ?? {};
    final coaching = ai['coaching'] as Map<String, dynamic>? ?? {};
    final breakdown = ai['fullBreakdown'] as List<dynamic>? ?? const [];

    int asInt(Object? v) => (v as num? ?? 0).toInt();

    SegmentBreakdown asSegment(Object? entry) {
      final map = entry as Map<String, dynamic>? ?? {};
      return SegmentBreakdown(
        id: asInt(map['id']),
        text: map['text'] as String? ?? '',
        mistakes: (map['mistakes'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        note: map['note'] as String? ?? '',
      );
    }

    return DeliveryResultDto(
      DeliveryResult(
        score: asInt(headline['score']),
        verdict: headline['verdict'] as String? ?? '',
        comparedEmotions: (comparedTo['deliveryEmotion'] as List<dynamic>? ??
                const [])
            .map((e) => e.toString())
            .toList(),
        comparedEnergy: comparedTo['energy'] as String? ?? 'medium',
        pitchScore: asInt(pitch['score']),
        paceScore: asInt(pace['score']),
        paceActualWpm: asInt(pace['actualWpm']),
        paceTargetWpm: asInt(pace['targetWpm']),
        paceVerdict: pace['verdict'] as String? ?? '',
        coachingPrimary: coaching['primary'] as String? ?? '',
        coachingAudienceNote: coaching['audienceNote'] as String? ?? '',
        fullBreakdown: breakdown.map(asSegment).toList(),
      ),
    );
  }

  DeliveryResult toEntity() => result;
}
