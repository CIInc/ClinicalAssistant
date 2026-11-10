import 'dart:convert';

import '../models/demographic_profile.dart';
import '../sync/foreground_sync_state.dart';

/// Persists the user's optional demographic profile (birth year, biological sex)
/// strictly on-device in encrypted storage via [SyncValueStore].
class DemographicProfilePreferences {
  DemographicProfilePreferences({required SyncValueStore storage})
    : _storage = storage;

  static const _keyName = 'clinical_assistant_demographic_profile_v1';
  final SyncValueStore _storage;

  /// Retrieves the saved demographic profile, defaulting to an unconfigured profile.
  Future<DemographicProfile> getProfile() async {
    final raw = await _storage.read(_keyName);
    if (raw == null || raw.trim().isEmpty) {
      return const DemographicProfile();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, Object?>) {
        return DemographicProfile.fromJson(decoded);
      }
      if (decoded is Map) {
        return DemographicProfile.fromJson(decoded.cast<String, Object?>());
      }
    } catch (_) {}
    return const DemographicProfile();
  }

  /// Saves the demographic profile locally.
  Future<void> saveProfile(DemographicProfile profile) async {
    final raw = jsonEncode(profile.toJson());
    await _storage.write(_keyName, raw);
  }

  /// Clears the demographic profile from local storage.
  Future<void> clear() async {
    await _storage.delete(_keyName);
  }
}
