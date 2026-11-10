import 'package:clinical_assistant/models/demographic_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DemographicProfile', () {
    test('defaults to unconfigured profile', () {
      const profile = DemographicProfile();
      expect(profile.birthYear, isNull);
      expect(profile.biologicalSex, BiologicalSex.unspecified);
      expect(profile.isConfigured, isFalse);
      expect(profile.calculateAge(currentYear: 2026), isNull);
    });

    test('calculates approximate age correctly', () {
      const profile = DemographicProfile(
        birthYear: 1990,
        biologicalSex: BiologicalSex.female,
      );
      expect(profile.isConfigured, isTrue);
      expect(profile.calculateAge(currentYear: 2026), 36);
    });

    test('handles negative/future birth year safely', () {
      const profile = DemographicProfile(birthYear: 2050);
      expect(profile.calculateAge(currentYear: 2026), isNull);
    });

    test('copyWith updates fields and clears birth year when requested', () {
      const initial = DemographicProfile(
        birthYear: 1980,
        biologicalSex: BiologicalSex.male,
      );
      final updated = initial.copyWith(biologicalSex: BiologicalSex.other);
      expect(updated.birthYear, 1980);
      expect(updated.biologicalSex, BiologicalSex.other);

      final cleared = updated.copyWith(clearBirthYear: true);
      expect(cleared.birthYear, isNull);
      expect(cleared.biologicalSex, BiologicalSex.other);
    });

    test('serializes to and from JSON', () {
      const profile = DemographicProfile(
        birthYear: 1975,
        biologicalSex: BiologicalSex.female,
      );
      final json = profile.toJson();
      expect(json, {'birthYear': 1975, 'biologicalSex': 'female'});

      final restored = DemographicProfile.fromJson(json);
      expect(restored.birthYear, 1975);
      expect(restored.biologicalSex, BiologicalSex.female);
    });

    test('deserializes gracefully with missing or malformed fields', () {
      final restored = DemographicProfile.fromJson({});
      expect(restored.birthYear, isNull);
      expect(restored.biologicalSex, BiologicalSex.unspecified);

      final fromStringYear = DemographicProfile.fromJson({
        'birthYear': '1985',
        'biologicalSex': 'invalid_sex',
      });
      expect(fromStringYear.birthYear, 1985);
      expect(fromStringYear.biologicalSex, BiologicalSex.unspecified);
    });
  });
}
