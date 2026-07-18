import '../../../domain/delivery/entities/delivery_intent.dart';

/// Wire representation of the delivery-intent object shared by the `/intent`
/// and `/analyze` payloads. Hand-mapped (no codegen) so the app compiles
/// without running build_runner.
class IntentDto {
  const IntentDto({
    required this.deliveryEmotion,
    required this.evokedEmotion,
    required this.audience,
    required this.energy,
  });

  final List<String> deliveryEmotion;
  final List<String> evokedEmotion;
  final List<String> audience;
  final double energy;

  factory IntentDto.fromJson(Map<String, dynamic> json) {
    List<String> list(String key) =>
        (json[key] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList();
    return IntentDto(
      deliveryEmotion: list('deliveryEmotion'),
      evokedEmotion: list('evokedEmotion'),
      audience: list('audience'),
      energy: (json['energy'] as num? ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
        'deliveryEmotion': deliveryEmotion,
        'evokedEmotion': evokedEmotion,
        'audience': audience,
        'energy': energy,
      };

  DeliveryIntent toEntity() => DeliveryIntent(
        deliveryEmotion: deliveryEmotion,
        evokedEmotion: evokedEmotion,
        audience: audience,
        energy: energy,
      );

  static IntentDto fromEntity(DeliveryIntent e) => IntentDto(
        deliveryEmotion: e.deliveryEmotion,
        evokedEmotion: e.evokedEmotion,
        audience: e.audience,
        energy: e.energy,
      );
}

/// Response envelope for `POST /intent`.
class IntentResponseDto {
  const IntentResponseDto({required this.script, required this.intent});

  final String script;
  final IntentDto intent;

  factory IntentResponseDto.fromJson(Map<String, dynamic> json) =>
      IntentResponseDto(
        script: json['script'] as String? ?? '',
        intent:
            IntentDto.fromJson(json['intent'] as Map<String, dynamic>? ?? {}),
      );

  IntentSuggestion toEntity() =>
      IntentSuggestion(script: script, intent: intent.toEntity());
}
