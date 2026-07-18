/// The delivery intent — how the creator wants the take to land. Each of the
/// three dimensions carries ranked options (index 0 = top AI recommendation);
/// the UI preselects the first and lets the user pick more or add custom values.
///
/// Immutable: use [copyWith] to derive a modified intent.
class DeliveryIntent {
  const DeliveryIntent({
    required this.deliveryEmotion,
    required this.evokedEmotion,
    required this.audience,
    required this.energy,
  });

  /// How you sound (playful, confident…).
  final List<String> deliveryEmotion;

  /// How they feel (curious, amused…).
  final List<String> evokedEmotion;

  /// Who it's for (gen-z, general…).
  final List<String> audience;

  /// Overall energy, 0 (calm) → 1 (intense).
  final double energy;

  DeliveryIntent copyWith({
    List<String>? deliveryEmotion,
    List<String>? evokedEmotion,
    List<String>? audience,
    double? energy,
  }) {
    return DeliveryIntent(
      deliveryEmotion: deliveryEmotion ?? this.deliveryEmotion,
      evokedEmotion: evokedEmotion ?? this.evokedEmotion,
      audience: audience ?? this.audience,
      energy: energy ?? this.energy,
    );
  }
}

/// The response of `POST /intent`: the (optionally grammar-corrected) script
/// plus the AI-suggested [DeliveryIntent].
class IntentSuggestion {
  const IntentSuggestion({required this.script, required this.intent});

  final String script;
  final DeliveryIntent intent;
}
