/// How much a segment should "look at me" when rendered as karaoke text.
/// Drives lyric styling on the recording screen (see DESIGN.md → Emphasis).
enum Emphasis {
  low,
  medium,
  high;

  static Emphasis fromWire(String value) {
    switch (value) {
      case 'high':
        return Emphasis.high;
      case 'medium':
        return Emphasis.medium;
      default:
        return Emphasis.low;
    }
  }

  String get wire => name;
}
