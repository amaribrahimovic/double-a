import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'colors.dart';

/// Named text styles — the Overtone type system (see DESIGN.md).
///
/// Three families, each with a job:
/// - **Bricolage Grotesque** → display, titles, buttons, big numbers.
/// - **Space Grotesk** → body, chips, karaoke lyric text.
/// - **Space Mono** → uppercase labels, timers, meta captions.
///
/// Compose screens from these rather than building `TextStyle(...)` inline.
/// Colour defaults to [AppColors.ink]; pass `.copyWith(color: ...)` to override.
class AppTextStyle {
  const AppTextStyle._();

  static TextStyle _bricolage(double size, FontWeight w, {double ls = 0}) =>
      GoogleFonts.bricolageGrotesque(
        fontSize: size,
        fontWeight: w,
        letterSpacing: ls,
        color: AppColors.ink,
      );

  static TextStyle _grotesk(double size, FontWeight w,
          {double ls = 0, double? height}) =>
      GoogleFonts.spaceGrotesk(
        fontSize: size,
        fontWeight: w,
        letterSpacing: ls,
        height: height,
        color: AppColors.ink,
      );

  static TextStyle _mono(double size, FontWeight w, {double ls = 0}) =>
      GoogleFonts.spaceMono(
        fontSize: size,
        fontWeight: w,
        letterSpacing: ls,
        color: AppColors.ink,
      );

  // Display / headings ---------------------------------------------------------
  static TextStyle get display => _bricolage(25, FontWeight.w800, ls: -0.4);
  static TextStyle get heading => _bricolage(27, FontWeight.w800, ls: -0.5);
  static TextStyle get appBarTitle => _bricolage(15, FontWeight.w800);
  static TextStyle get title => _bricolage(20, FontWeight.w700);
  static TextStyle get numeric => _bricolage(23, FontWeight.w800);
  static TextStyle get button => _bricolage(15, FontWeight.w800);

  // Body / grotesk -------------------------------------------------------------
  static TextStyle get body => _grotesk(16, FontWeight.w500, height: 1.5);
  static TextStyle get lyric =>
      _grotesk(26, FontWeight.w700, ls: -0.5, height: 1.42);
  static TextStyle get chip => _grotesk(13, FontWeight.w600);
  static TextStyle get chipSelected => _grotesk(13, FontWeight.w700);

  // Mono labels / meta ---------------------------------------------------------
  static TextStyle get label =>
      _mono(9, FontWeight.w700, ls: 2).copyWith(color: AppColors.inkFaint);
  static TextStyle get meta =>
      _mono(10, FontWeight.w700).copyWith(color: AppColors.inkFaint);
  static TextStyle get mono => _mono(13, FontWeight.w700);

  static TextStyle get caption =>
      _grotesk(13, FontWeight.w400).copyWith(color: AppColors.inkMuted);
}
