import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/health/disease_record.dart';
import '../models/health/examination_record.dart';
import '../models/health/health_expense_record.dart';
import '../models/health/health_measurement.dart';
import '../models/health/medicine_record.dart';
import '../models/health/parasite_record.dart';
import '../models/health/symptom_log_record.dart';
import '../models/health/veterinarian_card.dart';
import '../models/health/vaccine_record.dart';

class HealthData {
  final List<VaccineRecord> vaccines;
  final List<MedicineRecord> medicines;
  final List<DiseaseRecord> diseases;
  final List<ExaminationRecord> examinations;
  final List<HealthMeasurement> measurements;
  final List<ParasiteRecord> parasites;
  final List<HealthExpenseRecord> expenses;
  final List<SymptomLogRecord> symptomLogs;
  final VeterinarianCard? veterinarianCard;
  final Set<String> deletedLegacyIds;

  const HealthData({
    required this.vaccines,
    required this.medicines,
    required this.diseases,
    required this.examinations,
    required this.measurements,
    this.parasites = const [],
    this.expenses = const [],
    this.symptomLogs = const [],
    this.veterinarianCard,
    this.deletedLegacyIds = const {},
  });

  factory HealthData.empty() => const HealthData(
    vaccines: [],
    medicines: [],
    diseases: [],
    examinations: [],
    measurements: [],
    parasites: [],
    expenses: [],
    symptomLogs: [],
  );

  factory HealthData.fromJson(Map<String, dynamic> json) {
    List<T> parseList<T>(
      dynamic raw,
      T Function(Map<String, dynamic> item) parser,
    ) {
      if (raw is! List) return [];
      return raw
          .whereType<Map>()
          .map((item) => parser(Map<String, dynamic>.from(item)))
          .toList();
    }

    return HealthData(
      vaccines: parseList(json['vaccines'], VaccineRecord.fromJson),
      medicines: parseList(json['medicines'], MedicineRecord.fromJson),
      diseases: parseList(json['diseases'], DiseaseRecord.fromJson),
      examinations: parseList(json['examinations'], ExaminationRecord.fromJson),
      measurements: parseList(json['measurements'], HealthMeasurement.fromJson),
      parasites: parseList(json['parasites'], ParasiteRecord.fromJson),
      expenses: parseList(json['expenses'], HealthExpenseRecord.fromJson),
      symptomLogs: parseList(json['symptomLogs'], SymptomLogRecord.fromJson),
      veterinarianCard: json['veterinarianCard'] is Map
          ? VeterinarianCard.fromJson(
              Map<String, dynamic>.from(json['veterinarianCard'] as Map),
            )
          : null,
      deletedLegacyIds: (json['deletedLegacyIds'] is List)
          ? (json['deletedLegacyIds'] as List)
                .map((id) => id.toString())
                .toSet()
          : <String>{},
    );
  }

  Map<String, dynamic> toJson() => {
    'version': 2,
    'vaccines': vaccines.map((item) => item.toJson()).toList(),
    'medicines': medicines.map((item) => item.toJson()).toList(),
    'diseases': diseases.map((item) => item.toJson()).toList(),
    'examinations': examinations.map((item) => item.toJson()).toList(),
    'measurements': measurements.map((item) => item.toJson()).toList(),
    'parasites': parasites.map((item) => item.toJson()).toList(),
    'expenses': expenses.map((item) => item.toJson()).toList(),
    'symptomLogs': symptomLogs.map((item) => item.toJson()).toList(),
    'veterinarianCard': veterinarianCard?.toJson(),
    'deletedLegacyIds': deletedLegacyIds.toList(),
  };

  HealthData copyWith({
    List<VaccineRecord>? vaccines,
    List<MedicineRecord>? medicines,
    List<DiseaseRecord>? diseases,
    List<ExaminationRecord>? examinations,
    List<HealthMeasurement>? measurements,
    List<ParasiteRecord>? parasites,
    List<HealthExpenseRecord>? expenses,
    List<SymptomLogRecord>? symptomLogs,
    VeterinarianCard? veterinarianCard,
    bool clearVeterinarianCard = false,
    Set<String>? deletedLegacyIds,
  }) {
    return HealthData(
      vaccines: vaccines ?? this.vaccines,
      medicines: medicines ?? this.medicines,
      diseases: diseases ?? this.diseases,
      examinations: examinations ?? this.examinations,
      measurements: measurements ?? this.measurements,
      parasites: parasites ?? this.parasites,
      expenses: expenses ?? this.expenses,
      symptomLogs: symptomLogs ?? this.symptomLogs,
      veterinarianCard: clearVeterinarianCard
          ? null
          : veterinarianCard ?? this.veterinarianCard,
      deletedLegacyIds: deletedLegacyIds ?? this.deletedLegacyIds,
    );
  }
}

class HealthStorageService {
  static const String _healthPrefix = 'patili_dostlar_health_v1_';
  static const String _legacyCarePrefix = 'patili_dostlar_care_v1_';

  static Future<HealthData> loadForPet(String petId) async {
    final prefs = await SharedPreferences.getInstance();
    HealthData stored = HealthData.empty();

    final raw = prefs.getString('$_healthPrefix$petId');
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          stored = HealthData.fromJson(Map<String, dynamic>.from(decoded));
        }
      } catch (_) {
        stored = HealthData.empty();
      }
    }

    final legacy = prefs.getString('$_legacyCarePrefix$petId');
    if (legacy != null && legacy.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(legacy);
        if (decoded is Map) {
          return _mergeLegacyCare(
            petId,
            stored,
            Map<String, dynamic>.from(decoded),
          );
        }
      } catch (_) {
        return stored;
      }
    }
    return stored;
  }

  static Future<void> saveForPet(String petId, HealthData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_healthPrefix$petId', jsonEncode(data.toJson()));
  }

  static Future<void> addVaccine(String petId, VaccineRecord record) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(
      id: record.id.isEmpty
          ? 'vaccine_${DateTime.now().microsecondsSinceEpoch}'
          : record.id,
      petId: petId,
    );
    await saveForPet(
      petId,
      data.copyWith(
        vaccines: [
          ...data.vaccines.where((item) => item.petId == petId),
          normalized,
        ],
      ),
    );
  }

  static Future<void> updateVaccine(String petId, VaccineRecord record) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(petId: petId);
    final updated = data.vaccines
        .where((item) => item.petId == petId && item.id != normalized.id)
        .toList();
    await saveForPet(petId, data.copyWith(vaccines: [...updated, normalized]));
  }

  static Future<void> deleteVaccine(String petId, String id) async {
    final data = await loadForPet(petId);
    await saveForPet(
      petId,
      data.copyWith(
        vaccines: data.vaccines
            .where((item) => item.petId == petId && item.id != id)
            .toList(),
        deletedLegacyIds: {...data.deletedLegacyIds, id},
      ),
    );
  }

  static Future<void> addMedicine(String petId, MedicineRecord record) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(
      id: record.id.isEmpty
          ? 'medicine_${DateTime.now().microsecondsSinceEpoch}'
          : record.id,
      petId: petId,
    );
    await saveForPet(
      petId,
      data.copyWith(
        medicines: [
          ...data.medicines.where((item) => item.petId == petId),
          normalized,
        ],
      ),
    );
  }

  static Future<void> updateMedicine(
    String petId,
    MedicineRecord record,
  ) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(petId: petId);
    final updated = data.medicines
        .where((item) => item.petId == petId && item.id != normalized.id)
        .toList();
    await saveForPet(petId, data.copyWith(medicines: [...updated, normalized]));
  }

  static Future<void> deleteMedicine(String petId, String id) async {
    final data = await loadForPet(petId);
    await saveForPet(
      petId,
      data.copyWith(
        medicines: data.medicines
            .where((item) => item.petId == petId && item.id != id)
            .toList(),
      ),
    );
  }

  static Future<void> addDisease(String petId, DiseaseRecord record) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(
      id: record.id.isEmpty
          ? 'disease_${DateTime.now().microsecondsSinceEpoch}'
          : record.id,
      petId: petId,
    );
    await saveForPet(
      petId,
      data.copyWith(
        diseases: [
          ...data.diseases.where((item) => item.petId == petId),
          normalized,
        ],
      ),
    );
  }

  static Future<void> updateDisease(String petId, DiseaseRecord record) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(petId: petId);
    final updated = data.diseases
        .where((item) => item.petId == petId && item.id != normalized.id)
        .toList();
    await saveForPet(petId, data.copyWith(diseases: [...updated, normalized]));
  }

  static Future<void> deleteDisease(String petId, String id) async {
    final data = await loadForPet(petId);
    await saveForPet(
      petId,
      data.copyWith(
        diseases: data.diseases
            .where((item) => item.petId == petId && item.id != id)
            .toList(),
      ),
    );
  }

  static Future<void> addExamination(
    String petId,
    ExaminationRecord record,
  ) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(
      id: record.id.isEmpty
          ? 'examination_${DateTime.now().microsecondsSinceEpoch}'
          : record.id,
      petId: petId,
    );
    await saveForPet(
      petId,
      data.copyWith(
        examinations: [
          ...data.examinations.where((item) => item.petId == petId),
          normalized,
        ],
      ),
    );
  }

  static Future<void> updateExamination(
    String petId,
    ExaminationRecord record,
  ) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(petId: petId);
    final updated = data.examinations
        .where((item) => item.petId == petId && item.id != normalized.id)
        .toList();
    await saveForPet(
      petId,
      data.copyWith(examinations: [...updated, normalized]),
    );
  }

  static Future<void> deleteExamination(String petId, String id) async {
    final data = await loadForPet(petId);
    await saveForPet(
      petId,
      data.copyWith(
        examinations: data.examinations
            .where((item) => item.petId == petId && item.id != id)
            .toList(),
        deletedLegacyIds: {...data.deletedLegacyIds, id},
      ),
    );
  }

  static Future<void> addMeasurement(
    String petId,
    HealthMeasurement record,
  ) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(
      id: record.id.isEmpty
          ? 'measurement_${DateTime.now().microsecondsSinceEpoch}'
          : record.id,
      petId: petId,
    );
    await saveForPet(
      petId,
      data.copyWith(
        measurements: [
          ...data.measurements.where((item) => item.petId == petId),
          normalized,
        ],
      ),
    );
  }

  static Future<void> updateMeasurement(
    String petId,
    HealthMeasurement record,
  ) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(petId: petId);
    final updated = data.measurements
        .where((item) => item.petId == petId && item.id != normalized.id)
        .toList();
    await saveForPet(
      petId,
      data.copyWith(measurements: [...updated, normalized]),
    );
  }

  static Future<void> deleteMeasurement(String petId, String id) async {
    final data = await loadForPet(petId);
    await saveForPet(
      petId,
      data.copyWith(
        measurements: data.measurements
            .where((item) => item.petId == petId && item.id != id)
            .toList(),
        deletedLegacyIds: {...data.deletedLegacyIds, id},
      ),
    );
  }

  static Future<void> saveVeterinarianCard(
    String petId,
    VeterinarianCard? card,
  ) async {
    final data = await loadForPet(petId);
    await saveForPet(
      petId,
      data.copyWith(
        veterinarianCard: card,
        clearVeterinarianCard: card == null,
      ),
    );
  }

  static Future<void> addParasite(String petId, ParasiteRecord record) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(
      id: record.id.isEmpty
          ? 'parasite_${DateTime.now().microsecondsSinceEpoch}'
          : record.id,
      petId: petId,
    );
    await saveForPet(
      petId,
      data.copyWith(
        parasites: [
          ...data.parasites.where((item) => item.petId == petId),
          normalized,
        ],
      ),
    );
  }

  static Future<void> updateParasite(
    String petId,
    ParasiteRecord record,
  ) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(petId: petId);
    final updated = data.parasites
        .where((item) => item.petId == petId && item.id != normalized.id)
        .toList();
    await saveForPet(petId, data.copyWith(parasites: [...updated, normalized]));
  }

  static Future<void> deleteParasite(String petId, String id) async {
    final data = await loadForPet(petId);
    await saveForPet(
      petId,
      data.copyWith(
        parasites: data.parasites
            .where((item) => item.petId == petId && item.id != id)
            .toList(),
      ),
    );
  }

  static Future<void> addExpense(
    String petId,
    HealthExpenseRecord record,
  ) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(
      id: record.id.isEmpty
          ? 'expense_${DateTime.now().microsecondsSinceEpoch}'
          : record.id,
      petId: petId,
    );
    await saveForPet(
      petId,
      data.copyWith(
        expenses: [
          ...data.expenses.where((item) => item.petId == petId),
          normalized,
        ],
      ),
    );
  }

  static Future<void> updateExpense(
    String petId,
    HealthExpenseRecord record,
  ) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(petId: petId);
    final updated = data.expenses
        .where((item) => item.petId == petId && item.id != normalized.id)
        .toList();
    await saveForPet(petId, data.copyWith(expenses: [...updated, normalized]));
  }

  static Future<void> deleteExpense(String petId, String id) async {
    final data = await loadForPet(petId);
    await saveForPet(
      petId,
      data.copyWith(
        expenses: data.expenses
            .where((item) => item.petId == petId && item.id != id)
            .toList(),
      ),
    );
  }

  static Future<void> addSymptomLog(
    String petId,
    SymptomLogRecord record,
  ) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(
      id: record.id.isEmpty
          ? 'symptom_${DateTime.now().microsecondsSinceEpoch}'
          : record.id,
      petId: petId,
    );
    await saveForPet(
      petId,
      data.copyWith(
        symptomLogs: [
          ...data.symptomLogs.where((item) => item.petId == petId),
          normalized,
        ],
      ),
    );
  }

  static Future<void> updateSymptomLog(
    String petId,
    SymptomLogRecord record,
  ) async {
    final data = await loadForPet(petId);
    final normalized = record.copyWith(petId: petId);
    final updated = data.symptomLogs
        .where((item) => item.petId == petId && item.id != normalized.id)
        .toList();
    await saveForPet(
      petId,
      data.copyWith(symptomLogs: [...updated, normalized]),
    );
  }

  static Future<void> deleteSymptomLog(String petId, String id) async {
    final data = await loadForPet(petId);
    await saveForPet(
      petId,
      data.copyWith(
        symptomLogs: data.symptomLogs
            .where((item) => item.petId == petId && item.id != id)
            .toList(),
      ),
    );
  }

  static HealthData _mergeLegacyCare(
    String petId,
    HealthData stored,
    Map<String, dynamic> careJson,
  ) {
    final deleted = stored.deletedLegacyIds;
    final now = DateTime.now();

    final legacyVaccines = <VaccineRecord>[];
    final rawVaccines = careJson['asilar'];
    if (rawVaccines is List) {
      for (final raw in rawVaccines.whereType<Map>()) {
        final json = Map<String, dynamic>.from(raw);
        final id = (json['id'] ?? '').toString();
        if (id.isEmpty || deleted.contains(id)) continue;
        if (stored.vaccines.any((item) => item.id == id)) continue;
        final vaccineDate =
            DateTime.tryParse((json['planlananTarih'] ?? '').toString()) ?? now;
        final completedDate = DateTime.tryParse(
          (json['yapilanTarih'] ?? '').toString(),
        );
        legacyVaccines.add(
          VaccineRecord(
            id: id,
            petId: petId,
            vaccineName: (json['asiAdi'] ?? '').toString(),
            vaccineDate: completedDate ?? vaccineDate,
            nextDueDate: completedDate == null ? vaccineDate : null,
            notes: (json['not'] ?? '').toString(),
            status: completedDate != null
                ? VaccineStatus.completed
                : (vaccineDate.isBefore(DateTime(now.year, now.month, now.day))
                      ? VaccineStatus.overdue
                      : VaccineStatus.scheduled),
            reminderLeadDays:
                json['reminderLeadDays'] is int &&
                    (json['reminderLeadDays'] as int) >= 0 &&
                    (json['reminderLeadDays'] as int) <= 1
                ? json['reminderLeadDays'] as int
                : null,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    }

    final legacyExaminations = <ExaminationRecord>[];
    final rawControls = careJson['kontroller'];
    if (rawControls is List) {
      for (final raw in rawControls.whereType<Map>()) {
        final json = Map<String, dynamic>.from(raw);
        final id = (json['id'] ?? '').toString();
        if (id.isEmpty || deleted.contains(id)) continue;
        if (stored.examinations.any((item) => item.id == id)) continue;
        final examinationDate =
            DateTime.tryParse((json['planlananTarih'] ?? '').toString()) ?? now;
        legacyExaminations.add(
          ExaminationRecord(
            id: id,
            petId: petId,
            examinationDate: examinationDate,
            examinationReason: (json['baslik'] ?? json['title'] ?? '')
                .toString(),
            notes: (json['not'] ?? '').toString(),
            reminderLeadDays:
                json['reminderLeadDays'] is int &&
                    (json['reminderLeadDays'] as int) >= 0 &&
                    (json['reminderLeadDays'] as int) <= 1
                ? json['reminderLeadDays'] as int
                : null,
            appointmentCompleted: json['completed'] == true,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    }

    final legacyMeasurements = <HealthMeasurement>[];
    final rawWeights = careJson['kilolar'];
    if (rawWeights is List) {
      for (final raw in rawWeights.whereType<Map>()) {
        final json = Map<String, dynamic>.from(raw);
        final id = (json['id'] ?? '').toString();
        if (id.isEmpty || deleted.contains(id)) continue;
        if (stored.measurements.any((item) => item.id == id)) continue;
        final weight = json['kiloKg'] is num
            ? (json['kiloKg'] as num).toDouble()
            : double.tryParse(json['kiloKg']?.toString() ?? '') ?? 0;
        legacyMeasurements.add(
          HealthMeasurement(
            id: id,
            petId: petId,
            measurementDate:
                DateTime.tryParse((json['tarih'] ?? '').toString()) ?? now,
            weight: weight,
            createdAt: now,
            updatedAt: now,
          ),
        );
      }
    }

    final ownVaccines = stored.vaccines
        .where((item) => item.petId == petId)
        .toList();
    final ownMedicines = stored.medicines
        .where((item) => item.petId == petId)
        .toList();
    final ownDiseases = stored.diseases
        .where((item) => item.petId == petId)
        .toList();
    final ownExaminations = stored.examinations
        .where((item) => item.petId == petId)
        .toList();
    final ownMeasurements = stored.measurements
        .where((item) => item.petId == petId)
        .toList();

    return HealthData(
      vaccines: [...ownVaccines, ...legacyVaccines],
      medicines: ownMedicines,
      diseases: ownDiseases,
      examinations: [...ownExaminations, ...legacyExaminations],
      measurements: [...ownMeasurements, ...legacyMeasurements],
      parasites: stored.parasites.where((item) => item.petId == petId).toList(),
      expenses: stored.expenses.where((item) => item.petId == petId).toList(),
      symptomLogs: stored.symptomLogs
          .where((item) => item.petId == petId)
          .toList(),
      veterinarianCard: stored.veterinarianCard,
      deletedLegacyIds: deleted,
    );
  }
}
