import 'package:get/get.dart';

import '../../../domain/delivery/entities/delivery_result.dart';
import '../../../domain/delivery/entities/segment_breakdown.dart';
import '../../../services/delivery_session_service.dart';

/// Controller for the full-breakdown screen (Step 4a). Reads the already-scored
/// [DeliveryResult] held on the session (from `/analyze-delivery`) and exposes
/// its per-segment `fullBreakdown` list. No network call of its own — the
/// Results screen has already fetched and stored the result.
class BreakdownController extends GetxController {
  BreakdownController(this._session);

  final DeliverySessionService _session;

  DeliveryResult? get _result => _session.result;

  /// The per-segment breakdown lines, in plan order.
  List<SegmentBreakdown> get segments => _result?.fullBreakdown ?? const [];

  /// Overall match score, echoed in the header for context.
  int get score => _result?.score ?? 0;

  /// How many segments had at least one mistake.
  int get segmentsWithMistakes => _result?.segmentsWithMistakes ?? 0;
}
