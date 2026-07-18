import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../../core/config/config.dart';
import '../../core/constants/endpoints.dart';
import '../../domain/delivery/entities/delivery_intent.dart';
import '../../domain/delivery/entities/delivery_plan.dart';
import '../../domain/delivery/entities/delivery_result.dart';
import '../../utils/failures/failure.dart';
import '../../utils/result/either.dart';
import 'models/delivery_plan_dto.dart';
import 'models/delivery_requests.dart';
import 'models/delivery_result_dto.dart';
import 'models/intent_dto.dart';

/// Data access for the delivery-coaching API (`/intent`, `/analyze`). One API
/// surface, no session state — pure I/O. Maps wire DTOs to domain entities and
/// raw exceptions to [Failure] so upper layers never see `dio`.
///
/// Hand-rolled on [Dio] (rather than Retrofit codegen) so the app compiles and
/// runs without a build_runner pass.
class DeliveryRepository {
  const DeliveryRepository(this._dio);

  final Dio _dio;

  /// `POST /intent` — grammar-check (optional) + suggest a delivery intent.
  Future<Either<Failure, IntentSuggestion>> suggestIntent(
    IntentRequest request,
  ) {
    return _guard(() async {
      final res = await _dio.post<Map<String, dynamic>>(
        Endpoints.intent,
        data: request.toJson(),
      );
      return IntentResponseDto.fromJson(res.data ?? {}).toEntity();
    });
  }

  /// `POST /analyze` — turn the confirmed script + intent into a delivery plan.
  ///
  /// When [Config.useMockAnalyze] is set, returns the bundled sample plan
  /// instead of calling the (expensive) AI endpoint — see [_mockAnalyze].
  Future<Either<Failure, DeliveryPlan>> analyze(AnalyzeRequest request) {
    if (Config.useMockAnalyze) return _mockAnalyze();
    return _guard(() async {
      final res = await _dio.post<Map<String, dynamic>>(
        Endpoints.analyze,
        data: request.toJson(),
      );
      return DeliveryPlanDto.fromJson(res.data ?? {}).toEntity();
    });
  }

  /// Load the bundled sample delivery plan (for local/offline testing without
  /// hitting the AI endpoint). A short delay keeps the loading UI realistic.
  Future<Either<Failure, DeliveryPlan>> _mockAnalyze() {
    return _guard(() async {
      final raw = await rootBundle.loadString(Config.mockAnalyzeAsset);
      await Future<void>.delayed(Config.mockLatency);
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return DeliveryPlanDto.fromJson(json).toEntity();
    });
  }

  /// `POST /analyze-delivery` (multipart) — score the recorded take against the
  /// plan. Uploads the WAV recording plus JSON-encoded `segments` and `intent`.
  ///
  /// When [Config.useMockAnalyzeDelivery] is set, returns a bundled sample
  /// result instead of uploading — see [_mockAnalyzeDelivery].
  Future<Either<Failure, DeliveryResult>> analyzeDelivery({
    required String? audioPath,
    required List<Segment> segments,
    required DeliveryIntent intent,
  }) {
    if (Config.useMockAnalyzeDelivery) return _mockAnalyzeDelivery();
    if (audioPath == null) {
      return Future.value(
        const Left(UnknownFailure('No recording to analyze.')),
      );
    }
    return _guard(() async {
      final formData = FormData.fromMap({
        'segments': jsonEncode(segments.map(_segmentToWire).toList()),
        'intent': jsonEncode(IntentDto.fromEntity(intent).toJson()),
        'audio': await MultipartFile.fromFile(
          audioPath,
          filename: 'take.wav',
          contentType: DioMediaType('audio', 'wav'),
        ),
      });
      final res = await _dio.post<Map<String, dynamic>>(
        Endpoints.analyzeDelivery,
        data: formData,
      );
      return DeliveryResultDto.fromJson(res.data ?? {}).toEntity();
    });
  }

  Future<Either<Failure, DeliveryResult>> _mockAnalyzeDelivery() {
    return _guard(() async {
      final raw = await rootBundle.loadString(Config.mockAnalyzeDeliveryAsset);
      await Future<void>.delayed(Config.mockLatency);
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return DeliveryResultDto.fromJson(json).toEntity();
    });
  }

  /// Serialize a domain [Segment] back to the plan wire shape the server wants.
  Map<String, dynamic> _segmentToWire(Segment s) => {
        'id': s.id,
        'text': s.text,
        'startMs': s.startMs,
        'endMs': s.endMs,
        'emphasis': s.emphasis.wire,
        'pauseAfterMs': s.pauseAfterMs,
        'words': [
          for (final w in s.words)
            {
              'text': w.text,
              'startMs': w.startMs,
              'endMs': w.endMs,
              'hz': w.hz,
            },
        ],
      };

  /// Wrap a network call, translating exceptions into [Failure]s.
  Future<Either<Failure, T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Right(await call());
    } on DioException catch (e) {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.connectionError:
          return const Left(NetworkFailure());
        case DioExceptionType.badResponse:
          final code = e.response?.statusCode;
          return Left(ServerFailure(
            'Server error (${code ?? '?'}). Please try again.',
            statusCode: code,
          ));
        default:
          return const Left(UnknownFailure());
      }
    } on TypeError {
      return const Left(ParseFailure());
    } catch (_) {
      return const Left(UnknownFailure());
    }
  }
}
