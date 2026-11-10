import 'package:clinical_assistant/controllers/health_data_controller.dart';
import 'package:clinical_assistant/data/demographic_profile_preferences.dart';
import 'package:clinical_assistant/models/demographic_profile.dart';
import 'package:clinical_assistant/sync/foreground_sync_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemorySyncValueStore implements SyncValueStore {
  final _map = <String, String>{};

  @override
  Future<void> delete(String key) async => _map.remove(key);

  @override
  Future<String?> read(String key) async => _map[key];

  @override
  Future<void> write(String key, String value) async => _map[key] = value;
}

void main() {
  group('DemographicProfilePreferences & HealthDataController Integration', () {
    test('defaults to unconfigured profile when empty', () async {
      final store = _MemorySyncValueStore();
      final prefs = DemographicProfilePreferences(storage: store);

      final profile = await prefs.getProfile();
      expect(profile.isConfigured, isFalse);
      expect(profile.birthYear, isNull);
      expect(profile.biologicalSex, BiologicalSex.unspecified);
    });

    test('saves and restores demographic profile', () async {
      final store = _MemorySyncValueStore();
      final prefs = DemographicProfilePreferences(storage: store);

      const target = DemographicProfile(
        birthYear: 1988,
        biologicalSex: BiologicalSex.female,
      );
      await prefs.saveProfile(target);

      final loaded = await prefs.getProfile();
      expect(loaded.birthYear, 1988);
      expect(loaded.biologicalSex, BiologicalSex.female);

      await prefs.clear();
      final afterClear = await prefs.getProfile();
      expect(afterClear.isConfigured, isFalse);
    });

    test(
      'HealthDataController updates demographic profile and notifies listeners',
      () async {
        final store = _MemorySyncValueStore();
        final prefs = DemographicProfilePreferences(storage: store);
        final controller = HealthDataController(
          syncValueStore: store,
          demographicPreferences: prefs,
        );

        var notified = 0;
        controller.addListener(() => notified++);

        expect(controller.demographicProfile.isConfigured, isFalse);

        const newProfile = DemographicProfile(
          birthYear: 1972,
          biologicalSex: BiologicalSex.male,
        );
        await controller.setDemographicProfile(newProfile);

        expect(controller.demographicProfile.birthYear, 1972);
        expect(controller.demographicProfile.biologicalSex, BiologicalSex.male);
        expect(notified, greaterThan(0));

        // Create new controller with same store to verify persistence
        final controller2 = HealthDataController(
          syncValueStore: store,
          demographicPreferences: prefs,
        );
        await controller2.loadDemographicPreferences();
        expect(controller2.demographicProfile.birthYear, 1972);
        expect(
          controller2.demographicProfile.biologicalSex,
          BiologicalSex.male,
        );
      },
    );
  });
}
