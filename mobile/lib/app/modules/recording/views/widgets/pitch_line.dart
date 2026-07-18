import 'package:flutter/material.dart';

import '../../../../core/styles/colors.dart';

/// The pitch line meter (see DESIGN.md → Recording · Viewfinder). A karaoke
/// scroller drawn as two *lines* rather than note blocks: the intended pitch is
/// a dashed "FLOW" curve that scrolls past a pinned playhead, and the singer's
/// live pitch is traced over it as a solid coral "YOU" line up to now. A coral
/// dot sits on the playhead and flags whether the voice is ON / SHARP / FLAT.
///
/// The track stays visible in every phase; [dim] only softens it (idle /
/// countdown) and suppresses the live line + dot until the take is sweeping.
class PitchLine extends StatelessWidget {
  const PitchLine({
    super.key,
    required this.targetContour,
    required this.liveTrace,
    required this.progress,
    required this.windowFrac,
    required this.dim,
  });

  /// Intended pitch as evenly-spaced lane values (0..1) across the whole take.
  final List<double> targetContour;

  /// Captured live pitch points — `(progressFrac, lane)`, both 0..1.
  final List<Offset> liveTrace;

  /// Playhead position over the whole take, 0..1.
  final double progress;

  /// Fraction of the whole take visible across the track width (scroll window).
  final double windowFrac;

  final bool dim;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PitchLinePainter(
        targetContour: targetContour,
        liveTrace: liveTrace,
        progress: progress,
        windowFrac: windowFrac,
        dim: dim,
      ),
      size: Size.infinite,
    );
  }
}

class _PitchLinePainter extends CustomPainter {
  _PitchLinePainter({
    required this.targetContour,
    required this.liveTrace,
    required this.progress,
    required this.windowFrac,
    required this.dim,
  });

  final List<double> targetContour;
  final List<Offset> liveTrace;
  final double progress;
  final double windowFrac;
  final bool dim;

  static const double _padX = 16;
  static const double _padT = 30;
  static const double _padB = 18;

  // Playhead sits 34% from the left; the flow scrolls in from the right.
  static const double _nowFrac = 0.34;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final plotH = h - _padT - _padB;
    final nowX = _padX + _nowFrac * (w - 2 * _padX);
    final pxPerFrac = (w - 2 * _padX) / windowFrac;

    double x(double frac) => nowX + (frac - progress) * pxPerFrac;
    double y(double lane) => _padT + (1 - lane.clamp(0.0, 1.0)) * plotH;

    // Horizontal guide lines.
    final guide = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..strokeWidth = 1;
    for (var k = 1; k <= 3; k++) {
      final ly = _padT + (k / 4) * plotH;
      canvas.drawLine(Offset(_padX, ly), Offset(w - _padX, ly), guide);
    }

    // Dashed "FLOW" target line across the whole take.
    _drawTargetLine(canvas, x, y, w);

    // Playhead line.
    canvas.drawLine(
      Offset(nowX, _padT - 6),
      Offset(nowX, h - _padB + 4),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..strokeWidth = 1,
    );

    if (dim) return;

    // Solid coral "YOU" line up to the playhead + the live dot.
    _drawLiveLine(canvas, x, y, nowX);
  }

  void _drawTargetLine(
    Canvas canvas,
    double Function(double) x,
    double Function(double) y,
    double w,
  ) {
    if (targetContour.length < 2) return;
    final n = targetContour.length;
    final pts = <Offset>[];
    for (var i = 0; i < n; i++) {
      final frac = i / (n - 1);
      final px = x(frac);
      // Skip points well outside the visible window to keep the line tight.
      if (px < _padX - 60 || px > w - _padX + 60) {
        if (pts.length >= 2) {
          _dashPolyline(canvas, pts, _targetPaint());
        }
        pts.clear();
        continue;
      }
      pts.add(Offset(px, y(targetContour[i])));
    }
    if (pts.length >= 2) _dashPolyline(canvas, pts, _targetPaint());
  }

  Paint _targetPaint() => Paint()
    ..color = Colors.white.withValues(alpha: dim ? 0.22 : 0.42)
    ..strokeWidth = 2
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round;

  void _drawLiveLine(
    Canvas canvas,
    double Function(double) x,
    double Function(double) y,
    double nowX,
  ) {
    // Where the voice is now: the last captured point, else rest on target.
    final visible =
        liveTrace.where((p) => p.dx <= progress).toList(growable: false);
    final double liveLane =
        visible.isNotEmpty ? visible.last.dy : _targetAt(progress);

    if (visible.length >= 2) {
      final path = Path()..moveTo(x(visible.first.dx), y(visible.first.dy));
      for (final p in visible.skip(1)) {
        path.lineTo(x(p.dx), y(p.dy));
      }
      path.lineTo(nowX, y(liveLane));
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.primary
          ..strokeWidth = 2.8
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }

    final py = y(liveLane);
    canvas.drawCircle(
      Offset(nowX, py),
      6,
      Paint()
        ..color = AppColors.primaryLight
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(
      Offset(nowX, py),
      6,
      Paint()..color = AppColors.primaryLight,
    );

    // ON / SHARP / FLAT flag against the target under the playhead.
    final diff = liveLane - _targetAt(progress);
    final String tag;
    if (diff.abs() < 0.05) {
      tag = '● ON';
    } else if (diff > 0) {
      tag = '▲ SHARP';
    } else {
      tag = '▼ FLAT';
    }
    final tp = TextPainter(
      text: TextSpan(
        text: tag,
        style: TextStyle(
          color: AppColors.primaryLight,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          fontFamily: 'monospace',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(nowX + 10, py - tp.height / 2));
  }

  double _targetAt(double frac) {
    if (targetContour.isEmpty) return 0.5;
    final n = targetContour.length;
    final fi = (frac.clamp(0.0, 1.0)) * (n - 1);
    final i0 = fi.floor();
    final i1 = (i0 + 1).clamp(0, n - 1);
    final t = fi - i0;
    return targetContour[i0] + (targetContour[i1] - targetContour[i0]) * t;
  }

  /// Stroke [pts] as a dashed polyline (dash 5, gap 6) — Flutter has no native
  /// dash for paths, so walk the segments and emit dash-length runs.
  void _dashPolyline(Canvas canvas, List<Offset> pts, Paint paint) {
    const dash = 5.0;
    const gap = 6.0;
    var draw = true;
    var remaining = dash;
    for (var i = 0; i < pts.length - 1; i++) {
      var a = pts[i];
      final b = pts[i + 1];
      var segLen = (b - a).distance;
      if (segLen == 0) continue;
      final dir = (b - a) / segLen;
      while (segLen > 0) {
        final step = remaining < segLen ? remaining : segLen;
        final next = a + dir * step;
        if (draw) canvas.drawLine(a, next, paint);
        a = next;
        segLen -= step;
        remaining -= step;
        if (remaining <= 0) {
          draw = !draw;
          remaining = draw ? dash : gap;
        }
      }
    }
  }

  @override
  bool shouldRepaint(_PitchLinePainter old) =>
      old.progress != progress ||
      old.liveTrace.length != liveTrace.length ||
      old.windowFrac != windowFrac ||
      old.dim != dim;
}
