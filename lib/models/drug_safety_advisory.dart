import 'package:flutter/material.dart';

import 'health_record.dart';

/// Type of FDA safety notice or warning.
enum DrugSafetyAdvisoryType {
  /// Formal drug product recall coordinated with the FDA.
  fdaRecall(
    'FDA Recall',
    'FDA Drug Recall Notice',
    Icons.announcement_outlined,
  ),

  /// FDA Boxed Warning (Black Box Warning) highlighting major clinical risks.
  boxedWarning(
    'FDA Boxed Warning',
    'FDA Boxed Warning (Black Box Alert)',
    Icons.warning_amber_rounded,
  ),

  /// FDA Drug Safety Communication or advisory alert.
  safetyAlert('Safety Alert', 'FDA Drug Safety Alert', Icons.shield_outlined);

  const DrugSafetyAdvisoryType(this.label, this.description, this.icon);

  final String label;
  final String description;
  final IconData icon;
}

/// Official FDA recall classification reflecting potential health hazard severity.
enum DrugRecallClass {
  /// Dangerous or defective product that could cause serious health consequences or death.
  classI(
    'Class I Recall',
    'Defective or contaminated product that could cause serious adverse health consequences or death.',
  ),

  /// Product that might cause a temporary or medically reversible adverse health consequence.
  classII(
    'Class II Recall',
    'Product that might cause temporary or medically reversible adverse health consequences.',
  ),

  /// Product that is unlikely to cause adverse health consequences.
  classIII(
    'Class III Recall',
    'Product unlikely to cause adverse health consequences, but violates FDA labeling or manufacturing standards.',
  ),

  /// Not applicable (e.g. for Boxed Warnings or non-recall safety advisories).
  notApplicable('Not Applicable', '');

  const DrugRecallClass(this.label, this.description);

  final String label;
  final String description;
}

/// A structured offline FDA drug recall, safety alert, or Boxed Warning advisory entry.
class DrugSafetyAdvisory {
  const DrugSafetyAdvisory({
    required this.id,
    required this.type,
    this.recallClass = DrugRecallClass.notApplicable,
    required this.substance,
    required this.aliases,
    required this.title,
    required this.alertDate,
    required this.summary,
    required this.advisoryInstructions,
    this.sourceNotice = 'FDA MedWatch / CDER',
  });

  /// Unique identifier (e.g., 'fda-recall-valsartan-ndma').
  final String id;

  /// Notice category: recall, boxed warning, or safety communication.
  final DrugSafetyAdvisoryType type;

  /// Hazard classification for product recalls.
  final DrugRecallClass recallClass;

  /// Canonical active generic ingredient or drug class (e.g., 'Valsartan', 'Fluoroquinolones').
  final String substance;

  /// Normalized aliases, brand names, and RxNorm codes for deterministic matching.
  final List<String> aliases;

  /// Short, descriptive title of the advisory notice.
  final String title;

  /// Date when the notice or alert was issued.
  final DateTime alertDate;

  /// Clinical context and rationale for the recall or safety warning.
  final String summary;

  /// Actionable, non-alarmist patient advisory instructions.
  final String advisoryInstructions;

  /// Publishing regulatory authority or agency division.
  final String sourceNotice;

  /// Returns UI display colors (foreground, background) based on advisory severity.
  (Color foreground, Color background) getColors(ColorScheme colors) =>
      switch (type) {
        DrugSafetyAdvisoryType.fdaRecall => (
          Colors.deepOrange.shade800,
          Colors.deepOrange.shade50,
        ),
        DrugSafetyAdvisoryType.boxedWarning => (
          Colors.amber.shade900,
          Colors.amber.shade50,
        ),
        DrugSafetyAdvisoryType.safetyAlert => (
          Colors.indigo.shade800,
          Colors.indigo.shade50,
        ),
      };
}

/// Represents a detected safety alert linking an active or past patient medication
/// record with a matched FDA advisory or recall notice.
class DetectedDrugSafetyAlert {
  const DetectedDrugSafetyAlert({required this.record, required this.advisory});

  /// The patient's medication record that triggered the advisory match.
  final HealthRecord record;

  /// The matched FDA recall, alert, or Boxed Warning.
  final DrugSafetyAdvisory advisory;
}
