import 'package:flutter/material.dart';

import '../../../../core/styles/app_text_style.dart';
import '../../../../core/styles/colors.dart';
import '../../../../domain/delivery/entities/emphasis.dart';
import '../../../../domain/delivery/entities/delivery_plan.dart';

/// The whole script, shown at once as one continuously-styled block that scrolls
/// down as the take flows (see DESIGN.md → Recording · Viewfinder). Every word
/// is laid out immediately — no per-segment reveal — and each is styled by its
/// segment's [Emphasis] and its position in the flow: the active word is coral,
/// already-sung words fade, upcoming words sit muted. As the active word
/// advances the view auto-scrolls so it stays comfortably in the upper third.
///
/// Pass `activeSegment = -1` to preview the full script dimmed (e.g. during the
/// countdown).
class LyricScroll extends StatefulWidget {
  const LyricScroll({
    super.key,
    required this.segments,
    required this.activeSegment,
    required this.activeWord,
  });

  final List<Segment> segments;
  final int activeSegment;
  final int activeWord;

  @override
  State<LyricScroll> createState() => _LyricScrollState();
}

class _LyricScrollState extends State<LyricScroll> {
  final ScrollController _scroll = ScrollController();
  GlobalKey _activeKey = GlobalKey();

  @override
  void didUpdateWidget(covariant LyricScroll old) {
    super.didUpdateWidget(old);
    // Only chase the word when the active position actually changes.
    if (old.activeSegment != widget.activeSegment ||
        old.activeWord != widget.activeWord) {
      _activeKey = GlobalKey();
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealActive());
    }
  }

  void _revealActive() {
    final ctx = _activeKey.currentContext;
    if (ctx == null || !_scroll.hasClients) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.32, // keep the active word ~⅓ down the viewport
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var s = 0; s < widget.segments.length; s++) {
      final seg = widget.segments[s];
      for (var w = 0; w < seg.words.length; w++) {
        final state = _stateFor(s, w);
        children.add(Text(
          seg.words[w].text,
          key: state == _WordState.active ? _activeKey : null,
          style: _styleFor(seg.emphasis, state),
        ));
      }
      // Break the line between segments so the script reads as paragraphs.
      if (s != widget.segments.length - 1) {
        children.add(const SizedBox(width: double.infinity, height: 0));
      }
    }

    return SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 7,
        runSpacing: 10,
        children: children,
      ),
    );
  }

  _WordState _stateFor(int segment, int word) {
    if (widget.activeSegment < 0) return _WordState.preview;
    if (segment < widget.activeSegment ||
        (segment == widget.activeSegment && word < widget.activeWord)) {
      return _WordState.sung;
    }
    if (segment == widget.activeSegment && word == widget.activeWord) {
      return _WordState.active;
    }
    return _WordState.upcoming;
  }

  TextStyle _styleFor(Emphasis emphasis, _WordState state) {
    final base = AppTextStyle.lyric;
    final Color color;
    switch (state) {
      case _WordState.active:
        color = AppColors.primary;
      case _WordState.sung:
        color = AppColors.ink.withValues(alpha: 0.50);
      case _WordState.upcoming:
      case _WordState.preview:
        color = AppColors.ink.withValues(alpha: 0.28);
    }
    final active = state == _WordState.active;

    // Emphasis → "look at me": only the weight scales (font size stays fixed so
    // the line never reflows), and an underline is reserved for high emphasis.
    final FontWeight weight;
    switch (emphasis) {
      case Emphasis.low:
        weight = active ? FontWeight.w700 : FontWeight.w500;
      case Emphasis.medium:
        weight = active ? FontWeight.w800 : FontWeight.w700;
      case Emphasis.high:
        weight = FontWeight.w800;
    }
    final highlighted = emphasis == Emphasis.high;

    return base.copyWith(
      color: color,
      fontWeight: weight,
      decoration: highlighted ? TextDecoration.underline : null,
      decorationColor:
          highlighted ? AppColors.primary.withValues(alpha: 0.55) : null,
      decorationThickness: highlighted ? 3 : null,
    );
  }
}

enum _WordState { sung, active, upcoming, preview }
