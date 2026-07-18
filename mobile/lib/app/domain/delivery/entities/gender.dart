/// The reader's gender, chosen on the Script screen (step 1) and sent to
/// `/analyze` as the `gender` request parameter so the plan targets an
/// appropriate pitch range. Purely a plan input — never part of `/intent`.
enum Gender {
  male,
  female;

  /// Human-facing chip label.
  String get label {
    switch (this) {
      case Gender.male:
        return 'Male';
      case Gender.female:
        return 'Female';
    }
  }

  /// Value sent to the backend `gender` parameter.
  String get wire => name;
}
