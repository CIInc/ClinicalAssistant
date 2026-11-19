import '../models/drug_safety_advisory.dart';
import '../models/health_record.dart';

export '../models/drug_safety_advisory.dart';

/// Bundled offline openFDA drug recall, safety alert, and Boxed Warning catalog.
///
/// Curated from consensus openFDA enforcement reports, CDER safety communications,
/// and official FDA Boxed Warning prescribing labels.
///
/// All evaluations are performed purely on-device without external telemetry.
/// Alerts remain strictly educational and non-alarmist, instructing patients to
/// confirm lots and discuss therapy with their dispensing pharmacy or physician.
class DrugSafetyAdvisoryDatabase {
  const DrugSafetyAdvisoryDatabase._();

  /// Standard clinical neutrality disclaimer displayed alongside all FDA safety notices.
  static const String clinicalDisclaimer =
      'FDA safety advisories, recalls, and boxed warnings are provided for patient awareness '
      'and educational reference only. A safety notice does not necessarily mean your specific '
      'prescription, manufacturer, or lot is affected. Do not discontinue or alter prescription '
      'medications without consulting your prescribing physician or dispensing pharmacist.';

  /// Complete bundled index of openFDA recalls and Boxed Warnings.
  static final List<DrugSafetyAdvisory> catalog = [
    // --- 1. openFDA Product Recalls ---
    DrugSafetyAdvisory(
      id: 'fda-recall-valsartan-ndma',
      type: DrugSafetyAdvisoryType.fdaRecall,
      recallClass: DrugRecallClass.classII,
      substance: 'Valsartan',
      aliases: const [
        'valsartan',
        'diovan',
        'entresto',
        'exforge',
        'valsartan-hctz',
        '34282', // RxNorm
      ],
      title: 'Class II Recall: Nitrosamine / NDMA Impurity in Select Batches',
      alertDate: DateTime(2018, 7, 13),
      summary:
          'Multiple manufacturers voluntarily recalled select lots of valsartan due to trace levels of N-nitrosodimethylamine (NDMA) exceeding acceptable FDA limits.',
      advisoryInstructions:
          'Do not stop taking valsartan without consulting your prescriber. Contact your dispensing pharmacy to verify whether your specific prescription bottle or manufacturer lot was subject to recall.',
    ),

    DrugSafetyAdvisory(
      id: 'fda-recall-losartan-ndma',
      type: DrugSafetyAdvisoryType.fdaRecall,
      recallClass: DrugRecallClass.classII,
      substance: 'Losartan',
      aliases: const [
        'losartan',
        'cozaar',
        'hyzaar',
        'losartan potassium',
        '5224', // RxNorm
      ],
      title: 'Class II Recall: Potential NMBA / NDMA Impurity in Select Lots',
      alertDate: DateTime(2019, 3, 1),
      summary:
          'Select lots of losartan potassium were recalled due to the detection of trace nitrosamine impurities above acceptable daily intake thresholds.',
      advisoryInstructions:
          'Continue taking your prescribed medication until a healthcare professional provides an alternative. Inquire with your pharmacy about the specific manufacturer of your dispensed supply.',
    ),

    DrugSafetyAdvisory(
      id: 'fda-recall-metformin-er-ndma',
      type: DrugSafetyAdvisoryType.fdaRecall,
      recallClass: DrugRecallClass.classII,
      substance: 'Metformin Extended-Release',
      aliases: const [
        'metformin',
        'metformin er',
        'metformin xr',
        'glucophage',
        'glucophage xr',
        'fortamet',
        'glumetza',
        '6809', // RxNorm
      ],
      title: 'Class II Recall: NDMA Impurity in Extended-Release Formulations',
      alertDate: DateTime(2020, 5, 28),
      summary:
          'The FDA recommended recalls of select extended-release (ER/XR) metformin formulations from certain manufacturers due to NDMA levels above acceptable limits. Immediate-release metformin was not affected.',
      advisoryInstructions:
          'Patients with type 2 diabetes should continue their medication as directed until consulting a doctor, as stopping metformin abruptly carries dangerous glycemic risks. Ask your pharmacist to check your prescription lot.',
    ),

    DrugSafetyAdvisory(
      id: 'fda-recall-ranitidine-withdrawal',
      type: DrugSafetyAdvisoryType.fdaRecall,
      recallClass: DrugRecallClass.classI,
      substance: 'Ranitidine',
      aliases: const [
        'ranitidine',
        'zantac',
        '9143', // RxNorm
      ],
      title:
          'Class I Notice: Complete Market Withdrawal of Ranitidine Products',
      alertDate: DateTime(2020, 4, 1),
      summary:
          'The FDA requested manufacturers withdraw all prescription and OTC ranitidine medications from the US market due to NDMA impurities that increase over time and when stored at higher temperatures.',
      advisoryInstructions:
          'If you still possess ranitidine, safely dispose of the medicine and discuss alternative FDA-approved acid-reducing therapies (e.g. famotidine, omeprazole) with your physician or pharmacist.',
    ),

    DrugSafetyAdvisory(
      id: 'fda-recall-quinapril-nitrosamine',
      type: DrugSafetyAdvisoryType.fdaRecall,
      recallClass: DrugRecallClass.classII,
      substance: 'Quinapril',
      aliases: const [
        'quinapril',
        'accupril',
        'accuretic',
        '35208', // RxNorm
      ],
      title: 'Class II Recall: Nitrosamine Impurity in Quinapril / HCTZ Lots',
      alertDate: DateTime(2022, 10, 25),
      summary:
          'Pfizer and subsidiary distributors voluntarily recalled select lots of quinapril and quinapril/HCTZ tablets due to nitrosamine levels exceeding FDA daily acceptable limits.',
      advisoryInstructions:
          'Do not discontinue treatment without medical advice. Contact your pharmacy to verify whether your medication was sourced from a recalled lot.',
    ),

    // --- 2. FDA Boxed Warnings (Black Box Warnings) ---
    DrugSafetyAdvisory(
      id: 'fda-boxed-fluoroquinolones-tendon',
      type: DrugSafetyAdvisoryType.boxedWarning,
      substance: 'Fluoroquinolones',
      aliases: const [
        'ciprofloxacin',
        'cipro',
        'levofloxacin',
        'levaquin',
        'moxifloxacin',
        'avelox',
        'ofloxacin',
        '2551', // Ciprofloxacin RxNorm
        '82122', // Levofloxacin RxNorm
      ],
      title:
          'Boxed Warning: Tendinitis, Tendon Rupture, Peripheral Neuropathy & CNS Effects',
      alertDate: DateTime(2016, 7, 26),
      summary:
          'Fluoroquinolones are associated with disabling and potentially permanent serious adverse reactions involving tendons, muscles, joints, nerves, and the central nervous system. Reserve for conditions with no alternative treatment.',
      advisoryInstructions:
          'Contact your doctor immediately if you experience joint pain, tendon swelling or snapping, numbness, tingling, burning pain, confusion, or severe dizziness while taking this medication.',
    ),

    DrugSafetyAdvisory(
      id: 'fda-boxed-nsaids-cv-gi',
      type: DrugSafetyAdvisoryType.boxedWarning,
      substance: 'NSAIDs',
      aliases: const [
        'ibuprofen',
        'motrin',
        'advil',
        'naproxen',
        'aleve',
        'naprosyn',
        'meloxicam',
        'mobic',
        'celecoxib',
        'celebrex',
        'diclofenac',
        'voltaren',
        'indomethacin',
        'ketorolac',
        'toradol',
        '5640', // Ibuprofen RxNorm
        '7258', // Naproxen RxNorm
        '214199', // Celecoxib RxNorm
      ],
      title:
          'Boxed Warning: Cardiovascular Thrombotic Events & Serious GI Bleeding',
      alertDate: DateTime(2015, 7, 9),
      summary:
          'Nonsteroidal anti-inflammatory drugs (NSAIDs) increase the risk of serious cardiovascular thrombotic events (myocardial infarction and stroke) and severe, potentially fatal gastrointestinal bleeding, ulceration, and perforation.',
      advisoryInstructions:
          'Use the lowest effective dose for the shortest possible duration. Seek immediate medical attention if you notice chest pain, shortness of breath, weakness on one side, black/tarry stools, or persistent abdominal pain.',
    ),

    DrugSafetyAdvisory(
      id: 'fda-boxed-warfarin-bleeding',
      type: DrugSafetyAdvisoryType.boxedWarning,
      substance: 'Warfarin',
      aliases: const [
        'warfarin',
        'coumadin',
        'jantoven',
        '11289', // RxNorm
      ],
      title:
          'Boxed Warning: Major or Fatal Bleeding Risk; Strict INR Monitoring',
      alertDate: DateTime(2011, 8, 1),
      summary:
          'Warfarin can cause major and fatal hemorrhage. Regular monitoring of international normalized ratio (INR) is required. Numerous drugs, dietary changes, and herbal supplements alter bleeding risk.',
      advisoryInstructions:
          'Keep all scheduled INR blood test appointments. Report any unusual bleeding, bruising, dark urine, or blood in stools immediately to your healthcare provider.',
    ),

    DrugSafetyAdvisory(
      id: 'fda-boxed-doac-discontinuation',
      type: DrugSafetyAdvisoryType.boxedWarning,
      substance: 'Direct Oral Anticoagulants (DOACs)',
      aliases: const [
        'apixaban',
        'eliquis',
        'rivaroxaban',
        'xarelto',
        'dabigatran',
        'pradaxa',
        'edoxaban',
        'savaysa',
        '1364430', // Apixaban RxNorm
        '1114195', // Rivaroxaban RxNorm
      ],
      title:
          'Boxed Warning: Premature Discontinuation Thrombosis & Epidural Hematoma Risk',
      alertDate: DateTime(2019, 11, 1),
      summary:
          'Premature discontinuation of any oral anticoagulant increases the risk of stroke and systemic thrombotic events. Epidural or spinal hematomas may occur in patients undergoing neuraxial anesthesia.',
      advisoryInstructions:
          'Never stop taking an anticoagulant without your physician instructing you to do so. If you need surgery or dental work, consult your doctor regarding planned temporary hold protocols.',
    ),

    DrugSafetyAdvisory(
      id: 'fda-boxed-opioid-benzo-interaction',
      type: DrugSafetyAdvisoryType.boxedWarning,
      substance: 'Opioids & Benzodiazepines',
      aliases: const [
        'oxycodone',
        'oxycontin',
        'percocet',
        'hydrocodone',
        'vicodin',
        'norco',
        'tramadol',
        'ultram',
        'morphine',
        'fentanyl',
        'diazepam',
        'valium',
        'lorazepam',
        'ativan',
        'alprazolam',
        'xanax',
        'clonazepam',
        'klonopin',
        '7804', // Oxycodone RxNorm
        '5489', // Hydrocodone RxNorm
        '3322', // Diazepam RxNorm
        '6470', // Lorazepam RxNorm
        '596', // Alprazolam RxNorm
      ],
      title:
          'Boxed Warning: Profound Sedation, Respiratory Depression, Coma & Addiction',
      alertDate: DateTime(2016, 8, 31),
      summary:
          'Concomitant use of opioids with benzodiazepines or other central nervous system (CNS) depressants may result in profound sedation, respiratory depression, coma, and death. Opioids carry substantial addiction and misuse risks.',
      advisoryInstructions:
          'Avoid alcohol and ensure household members are aware of overdose signs. Discuss having naloxone (Narcan) accessible with your doctor or pharmacist.',
    ),

    DrugSafetyAdvisory(
      id: 'fda-boxed-ace-arb-pregnancy',
      type: DrugSafetyAdvisoryType.boxedWarning,
      substance: 'ACE Inhibitors & ARBs',
      aliases: const [
        'lisinopril',
        'prinivil',
        'zestril',
        'enalapril',
        'vasotec',
        'ramipril',
        'altace',
        'benazepril',
        'lotensin',
        'candesartan',
        'atacand',
        'olmesartan',
        'benicar',
        '29046', // Lisinopril RxNorm
        '3827', // Enalapril RxNorm
      ],
      title: 'Boxed Warning: Fetal Toxicity & Morbidity in Pregnancy',
      alertDate: DateTime(2012, 1, 1),
      summary:
          'Drugs that act directly on the renin-angiotensin system can cause injury and death to the developing fetus when used in pregnancy (second and third trimesters).',
      advisoryInstructions:
          'If you plan to become pregnant or become pregnant, contact your physician immediately to transition safely to an alternative blood pressure medication.',
    ),

    DrugSafetyAdvisory(
      id: 'fda-boxed-methotrexate-toxicity',
      type: DrugSafetyAdvisoryType.boxedWarning,
      substance: 'Methotrexate',
      aliases: const [
        'methotrexate',
        'trexall',
        'rasuvo',
        'otrexup',
        '6851', // RxNorm
      ],
      title:
          'Boxed Warning: Severe Toxic Reactions; Strict Once-Weekly Dosing Schedule',
      alertDate: DateTime(2014, 5, 1),
      summary:
          'Methotrexate can cause serious, potentially fatal toxicities including bone marrow suppression, hepatotoxicity, pulmonary toxicity, and GI perforation. Fatal errors occur when taken daily instead of weekly for non-oncologic conditions.',
      advisoryInstructions:
          'For conditions like rheumatoid arthritis or psoriasis, methotrexate is taken ONCE PER WEEK, NOT DAILY. Double-check your prescribed dosing frequency with your doctor or pharmacist.',
    ),
  ];

  /// Resolves all matching [DrugSafetyAdvisory] entries for a specific medication [HealthRecord].
  static List<DrugSafetyAdvisory> matchAdvisories(HealthRecord record) {
    if (record.category != RecordCategory.medication) return const [];

    final nameLower = record.name.trim().toLowerCase();
    final codeLower = (record.code ?? '').trim().toLowerCase();
    final matched = <DrugSafetyAdvisory>[];

    for (final advisory in catalog) {
      final matchesName = advisory.aliases.any(
        (alias) =>
            nameLower.contains(alias) ||
            alias.contains(nameLower) ||
            nameLower.startsWith(alias),
      );
      final matchesCode =
          codeLower.isNotEmpty && advisory.aliases.contains(codeLower);

      if (matchesName || matchesCode) {
        matched.add(advisory);
      }
    }

    return matched;
  }

  /// Evaluates an entire collection of medication records and returns detected safety alerts.
  static List<DetectedDrugSafetyAlert> evaluate(List<HealthRecord> records) {
    final alerts = <DetectedDrugSafetyAlert>[];
    final seen = <String>{};

    for (final record in records) {
      if (record.category != RecordCategory.medication) continue;

      final matched = matchAdvisories(record);
      for (final advisory in matched) {
        final key = '${record.id}_${advisory.id}';
        if (seen.add(key)) {
          alerts.add(
            DetectedDrugSafetyAlert(record: record, advisory: advisory),
          );
        }
      }
    }

    return alerts;
  }
}
