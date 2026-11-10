import 'package:clinical_assistant/models/demographic_profile.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/notifications/result_notification_manager.dart';
import 'package:clinical_assistant/notifications/result_notification_preferences.dart';
import 'package:clinical_assistant/sync/foreground_sync_state.dart';
import 'package:clinical_assistant/ui/connections/connections_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeNotificationManager implements ResultNotificationManager {
  ResultNotificationPreferences _prefs = const ResultNotificationPreferences();

  @override
  Future<ResultNotificationPreferences> loadPreferences() async => _prefs;

  @override
  Future<void> savePreferences(
    ResultNotificationPreferences preferences,
  ) async {
    _prefs = preferences;
  }

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> notifyForImport({
    required List<HealthRecord> newlyImported,
    required List<HealthRecord> allRecords,
  }) async {}
}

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
  testWidgets(
    'ConnectionsPage renders Demographic Baseline Profile card and updates profile',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      DemographicProfile currentProfile = const DemographicProfile(
        birthYear: 1985,
        biologicalSex: BiologicalSex.male,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return ConnectionsPage(
                  busy: false,
                  healthRecordCount: 0,
                  fhirRecordCount: 0,
                  syncState: null,
                  syncSettingsLoading: false,
                  syncing: false,
                  syncStatus: null,
                  onHealthImport: () {},
                  onFhirImport:
                      ({
                        required baseUrl,
                        required clientId,
                        required rememberPortalForAutoSync,
                        required onProgress,
                      }) async => null,
                  onHealthAutoSyncChanged: (_) {},
                  onFhirAutoSyncDisabled: () async {},
                  onSyncNow: () {},
                  onDeleteRecords: () async {},
                  notificationManager: _FakeNotificationManager(),
                  syncValueStore: _MemorySyncValueStore(),
                  onProgress: (_) {},
                  onOpenGuidelines: () {},
                  demographicProfile: currentProfile,
                  onDemographicProfileChanged: (updated) {
                    setState(() {
                      currentProfile = updated;
                    });
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cardFinder = find.byKey(const ValueKey('demographic-profile-card'));
      await tester.scrollUntilVisible(
        cardFinder,
        300,
        scrollable: find.byType(Scrollable).first,
      );

      // Card is displayed
      expect(cardFinder, findsOneWidget);
      expect(find.text('Demographic Baseline Profile'), findsOneWidget);
      expect(find.textContaining('1985'), findsWidgets);

      // Change biological sex to Female
      final femaleOption = find.text('Female');
      await tester.ensureVisible(femaleOption);
      await tester.pumpAndSettle();
      await tester.tap(femaleOption);
      await tester.pumpAndSettle();

      expect(currentProfile.biologicalSex, BiologicalSex.female);

      // Open birth year edit dialog
      final editButton = find.byKey(const ValueKey('edit-birth-year-button'));
      await tester.ensureVisible(editButton);
      await tester.pumpAndSettle();
      await tester.tap(editButton);
      await tester.pumpAndSettle();

      expect(find.text('Set Birth Year'), findsOneWidget);

      // Enter a new year
      await tester.enterText(
        find.byKey(const ValueKey('birth-year-input')),
        '1992',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('save-birth-year-button')));
      await tester.pumpAndSettle();

      expect(currentProfile.birthYear, 1992);
      expect(find.textContaining('1992'), findsWidgets);
    },
  );
}
