import '../../../domain/delivery/entities/delivery_plan.dart';
import '../../../domain/delivery/entities/emphasis.dart';
import 'intent_dto.dart';

/// Wire representation of the `POST /analyze` response — the full delivery plan.
/// Hand-mapped to the [DeliveryPlan] domain entity at the repository boundary.
class DeliveryPlanDto {
  const DeliveryPlanDto({
    required this.attemptId,
    required this.script,
    required this.language,
    required this.delivery,
    required this.intent,
    required this.segments,
  });

  final String attemptId;
  final String script;
  final String language;
  final DeliverySpecDto delivery;
  final IntentDto intent;
  final List<SegmentDto> segments;

  factory DeliveryPlanDto.fromJson(Map<String, dynamic> json) =>
      DeliveryPlanDto(
        attemptId: json['attemptId'] as String? ?? '',
        script: json['script'] as String? ?? '',
        language: json['language'] as String? ?? 'en',
        delivery: DeliverySpecDto.fromJson(
          json['delivery'] as Map<String, dynamic>? ?? {},
        ),
        intent: IntentDto.fromJson(
          json['intent'] as Map<String, dynamic>? ?? {},
        ),
        segments: (json['segments'] as List<dynamic>? ?? const [])
            .map((e) => SegmentDto.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  DeliveryPlan toEntity() => DeliveryPlan(
    attemptId: attemptId,
    script: script,
    language: language,
    delivery: delivery.toEntity(),
    intent: intent.toEntity(),
    segments: segments.map((s) => s.toEntity()).toList(),
  );
}

class DeliverySpecDto {
  const DeliverySpecDto({required this.targetWpm, required this.pitch});

  final int targetWpm;
  final PitchRangeDto pitch;

  factory DeliverySpecDto.fromJson(Map<String, dynamic> json) =>
      DeliverySpecDto(
        targetWpm: (json['targetWpm'] as num? ?? 150).toInt(),
        pitch: PitchRangeDto.fromJson(
          json['pitch'] as Map<String, dynamic>? ?? {},
        ),
      );

  DeliverySpec toEntity() =>
      DeliverySpec(targetWpm: targetWpm, pitch: pitch.toEntity());
}

class PitchRangeDto {
  const PitchRangeDto({
    required this.baseHz,
    required this.minHz,
    required this.maxHz,
  });

  final double baseHz;
  final double minHz;
  final double maxHz;

  factory PitchRangeDto.fromJson(Map<String, dynamic> json) => PitchRangeDto(
    baseHz: (json['baseHz'] as num? ?? 180).toDouble(),
    minHz: (json['minHz'] as num? ?? 120).toDouble() / 2,
    maxHz: (json['maxHz'] as num? ?? 260).toDouble() * 2,
  );

  PitchRange toEntity() =>
      PitchRange(baseHz: baseHz, minHz: minHz, maxHz: maxHz);
}

class SegmentDto {
  const SegmentDto({
    required this.id,
    required this.text,
    required this.startMs,
    required this.endMs,
    required this.emphasis,
    required this.pauseAfterMs,
    required this.words,
  });

  final int id;
  final String text;
  final int startMs;
  final int endMs;
  final String emphasis;
  final int pauseAfterMs;
  final List<WordDto> words;

  factory SegmentDto.fromJson(Map<String, dynamic> json) => SegmentDto(
    id: (json['id'] as num? ?? 0).toInt(),
    text: json['text'] as String? ?? '',
    startMs: (json['startMs'] as num? ?? 0).toInt(),
    endMs: (json['endMs'] as num? ?? 0).toInt(),
    emphasis: json['emphasis'] as String? ?? 'low',
    pauseAfterMs: (json['pauseAfterMs'] as num? ?? 0).toInt(),
    words: (json['words'] as List<dynamic>? ?? const [])
        .map((e) => WordDto.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  Segment toEntity() => Segment(
    id: id,
    text: text,
    startMs: startMs,
    endMs: endMs,
    emphasis: Emphasis.fromWire(emphasis),
    pauseAfterMs: pauseAfterMs,
    words: words.map((w) => w.toEntity()).toList(),
  );
}

class WordDto {
  const WordDto({
    required this.text,
    required this.startMs,
    required this.endMs,
    required this.hz,
  });

  final String text;
  final int startMs;
  final int endMs;
  final double hz;

  factory WordDto.fromJson(Map<String, dynamic> json) => WordDto(
    text: json['text'] as String? ?? '',
    startMs: (json['startMs'] as num? ?? 0).toInt(),
    endMs: (json['endMs'] as num? ?? 0).toInt(),
    hz: (json['hz'] as num? ?? 0).toDouble(),
  );

  Word toEntity() => Word(text: text, startMs: startMs, endMs: endMs, hz: hz);
}
