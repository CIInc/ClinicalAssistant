import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clinical_assistant/controllers/health_data_controller.dart';
import 'package:clinical_assistant/data/encrypted_record_store.dart';
import 'package:clinical_assistant/models/health_record.dart';
import 'package:clinical_assistant/models/manual_medication_details.dart';
import 'package:clinical_assistant/sync/foreground_sync_state.dart';
import 'package:clinical_assistant/sync/import_progress.dart';
import 'package:clinical_assistant/ui/medications/medications_page.dart';

class _FakeRecordStore implements EncryptedRecordStore {
  _FakeRecordStore(this.records);
  final List<HealthRecord> records;

  @override
  Directory? get directory => null;

  @override
  Future<List<HealthRecord>> load() async => List.of(records);

  @override
  Future<void> save(
    List<HealthRecord> records, {
    ImportProgressCallback? onProgress,
  }) async {
    this.records
      ..clear()
      ..addAll(records);
  }

  @override
  Future<bool> verifyIntegrity() async => true;

  @override
  Future<void> clear() async => records.clear();
}

class _MemorySyncValueStore implements SyncValueStore {
  final _values = <String, String>{};
  @override
  Future<String?> read(String key) async => _values[key];
  @override
  Future<void> write(String key, String value) async => _values[key] = value;
  @override
  Future<void> delete(String key) async => _values.remove(key);
}

void main() {
  testWidgets(
    'MedicationsPage displays safety badge and opens advisory dialog on tap',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final valsartan = HealthRecord(
        id: 'med-val',
        name: 'Valsartan 80 mg',
        value: '80 mg',
        unit: 'mg',
        recordedAt: DateTime(2026, 1, 1),
        source: 'Manual',
        category: RecordCategory.medication,
        sourceData: const ManualMedicationDetails(
          frequency: 'Daily',
          route: 'Oral',
        ).withSourceData(null),
      );

      final store = _FakeRecordStore([valsartan]);
      final controller = HealthDataController(
        store: store,
        syncValueStore: _MemorySyncValueStore(),
      );
      await controller.load();

      await tester.pumpWidget(
        MaterialApp(home: MedicationsPage(controller: controller)),
      );
      await tester.pumpAndSettle();

      // Verify FDA recall badge is rendered on the medication card
      final badgeFinder = find.byKey(
        const ValueKey(
          'medication-safety-badge-Valsartan 80 mg-fda-recall-valsartan-ndma',
        ),
      );
      expect(badgeFinder, findsOneWidget);
      expect(find.text('Class II Recall'), findsWidgets);

      // Verify safety advisories overview banner is also displayed
      expect(
        find.byKey(const ValueKey('medication-safety-advisories-section')),
        findsOneWidget,
      );

      // Tap the badge chip
      await tester.tap(badgeFinder);
      await tester.pumpAndSettle();

      // Verify modal dialog opened
      expect(
        find.byKey(const ValueKey('drug-safety-advisory-dialog')),
        findsOneWidget,
      );
      expect(
        find.textContaining('Nitrosamine / NDMA Impurity'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Contact your dispensing pharmacy'),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          'FDA safety advisories, recalls, and boxed warnings',
        ),
        findsOneWidget,
      );

      // Tap Close
      final closeBtn = find.widgetWithText(FilledButton, 'Close');
      expect(closeBtn, findsOneWidget);
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();

      // Dialog dismissed
      expect(
        find.byKey(const ValueKey('drug-safety-advisory-dialog')),
        findsNothing,
      );
    },
  );
}
