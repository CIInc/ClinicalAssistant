/// Represents the user's biological sex for demographic clinical reference range matching.
enum BiologicalSex {
  unspecified('Unspecified'),
  female('Female'),
  male('Male'),
  other('Other');

  const BiologicalSex(this.displayName);
  final String displayName;
}

/// Optional patient demographic profile stored strictly on-device in the encrypted vault.
///
/// Used solely for evaluating age- and sex-stratified demographic reference ranges
/// and preventive clinical schedules. Zero data is ever transmitted off-device.
class DemographicProfile {
  const DemographicProfile({
    this.birthYear,
    this.biologicalSex = BiologicalSex.unspecified,
  });

  /// The user's birth year (e.g. 1985). Kept minimal to avoid exact date-of-birth leakage.
  final int? birthYear;

  /// The user's biological sex at birth (used for sex-stratified clinical lab reference intervals).
  final BiologicalSex biologicalSex;

  /// Whether any demographic fields are populated.
  bool get isConfigured =>
      birthYear != null || biologicalSex != BiologicalSex.unspecified;

  /// Calculates the user's approximate age based on [birthYear] and [currentYear].
  int? calculateAge({int? currentYear}) {
    if (birthYear == null) return null;
    final year = currentYear ?? DateTime.now().year;
    final age = year - birthYear!;
    return age >= 0 ? age : null;
  }

  DemographicProfile copyWith({
    int? birthYear,
    BiologicalSex? biologicalSex,
    bool clearBirthYear = false,
  }) {
    return DemographicProfile(
      birthYear: clearBirthYear ? null : (birthYear ?? this.birthYear),
      biologicalSex: biologicalSex ?? this.biologicalSex,
    );
  }

  Map<String, Object?> toJson() => {
    if (birthYear != null) 'birthYear': birthYear,
    'biologicalSex': biologicalSex.name,
  };

  factory DemographicProfile.fromJson(Map<String, Object?> json) {
    final rawYear = json['birthYear'];
    final year = rawYear is int
        ? rawYear
        : (rawYear is num
              ? rawYear.toInt()
              : int.tryParse(rawYear?.toString() ?? ''));

    final rawSex = json['biologicalSex']?.toString();
    final sex =
        BiologicalSex.values.cast<BiologicalSex?>().firstWhere(
          (s) => s?.name == rawSex,
          orElse: () => BiologicalSex.unspecified,
        ) ??
        BiologicalSex.unspecified;

    return DemographicProfile(birthYear: year, biologicalSex: sex);
  }
}
