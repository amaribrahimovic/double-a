import '../../../domain/delivery/entities/delivery_intent.dart';
import '../../../domain/delivery/entities/gender.dart';
import 'intent_dto.dart';

/// Request body for `POST /intent`.
class IntentRequest {
  const IntentRequest({required this.script, required this.shouldModify});

  final String script;
  final bool shouldModify;

  Map<String, dynamic> toJson() => {
        'script': script,
        'shouldModify': shouldModify,
      };
}

/// Request body for `POST /analyze`.
class AnalyzeRequest {
  const AnalyzeRequest({
    required this.script,
    required this.intent,
    required this.gender,
    this.language = 'en',
    this.targetWpm,
  });

  final String script;
  final DeliveryIntent intent;
  final Gender gender;
  final String language;
  final int? targetWpm;

  Map<String, dynamic> toJson() => {
        'script': script,
        'intent': IntentDto.fromEntity(intent).toJson(),
        'gender': gender.wire,
        'language': language,
        if (targetWpm != null) 'targetWpm': targetWpm,
      };
}
