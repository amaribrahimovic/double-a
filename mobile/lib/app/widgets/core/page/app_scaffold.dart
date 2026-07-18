import 'package:flutter/material.dart';

import '../../../core/styles/colors.dart';
import '../../../core/styles/style_constants.dart';

/// Cream-background scaffold shared by every screen. Pins an optional
/// [topBar] at the top and a [bottomBar] (CTA area) at the bottom, with the
/// [body] between. When [scrollable] is true the body scrolls under a fixed
/// bottom bar. See DESIGN.md → AppScaffold.
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.topBar,
    this.bottomBar,
    this.scrollable = true,
    this.bodyPadding = const EdgeInsets.symmetric(
      horizontal: StyleConstants.screenPadding,
    ),
    this.backgroundColor,
  });

  final Widget body;
  final Widget? topBar;
  final Widget? bottomBar;
  final bool scrollable;
  final EdgeInsets bodyPadding;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: bodyPadding, child: body);
    return Scaffold(
      backgroundColor: backgroundColor ?? AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            ?topBar,
            Expanded(
              child: scrollable
                  ? SingleChildScrollView(child: content)
                  : content,
            ),
            if (bottomBar != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  StyleConstants.screenPadding,
                  StyleConstants.spaceMd,
                  StyleConstants.screenPadding,
                  StyleConstants.spaceLg,
                ),
                child: bottomBar!,
              ),
          ],
        ),
      ),
    );
  }
}
