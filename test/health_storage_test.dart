import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:patili_dostlar/models/health/disease_record.dart';
import 'package:patili_dostlar/models/health/examination_record.dart';
import 'package:patili_dostlar/models/health/health_expense_record.dart';
import 'package:patili_dostlar/models/health/health_measurement.dart';
import 'package:patili_dostlar/models/health/medicine_record.dart';
import 'package:patili_dostlar/models/health/parasite_record.dart';
import 'package:patili_dostlar/models/health/symptom_log_record.dart';
import 'package:patili_dostlar/models/health/veterinarian_card.dart';
import 'package:patili_dostlar/models/health/vaccine_record.dart';
import 'package:patili_dostlar/services/health_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('health JSON parsers tolerate missing and null fields', () {
    final vaccine = VaccineRecord.fromJson({
      'id': 'legacy-vaccine',
      'vaccineName': 'Kuduz',
      'asiAdi': null,
    });
    final medicine = MedicineRecord.fromJson({
      'id': 'medicine-1',
      'medicineName': null,
      'startDate': null,
    });
    final disease = DiseaseRecord.fromJson({
      'id': 'disease-1',
      'diseaseName': null,
    });
    final examination = ExaminationRecord.fromJson({'id': 'exam-1'});
    final measurement = HealthMeasurement.fromJson({
      'id': 'weight-1',
      'kiloKg': 4.25,
      'height': null,
    });

    expect(vaccine.id, 'legacy-vaccine');
    expect(vaccine.vaccineName, 'Kuduz');
    expect(vaccine.nextDueDate, isNull);
    expect(medicine.petId, isEmpty);
    expect(medicine.startDate, isA<DateTime>());
    expect(disease.diseaseName, isEmpty);
    expect(examination.examinationDate, isA<DateTime>());
    expect(examination.reminderLeadDays, isNull);
    expect(examination.appointmentCompleted, isFalse);
    expect(measurement.weight, 4.25);
    expect(measurement.measurementDate, isA<DateTime>());
    expect(measurement.createdAt, isA<DateTime>());
    final oldData = HealthData.fromJson({
      'version': 1,
      'vaccines': [],
      'medicines': [],
      'diseases': [],
      'examinations': [],
      'measurements': [],
    });

    expect(oldData.parasites, isEmpty);
    expect(oldData.expenses, isEmpty);
    expect(oldData.symptomLogs, isEmpty);
    expect(oldData.veterinarianCard, isNull);
  });

  test('calendar reminder choices survive health record JSON round-trip', () {
    final date = DateTime(2027, 5, 10);
    final vaccine = VaccineRecord(
      id: 'vaccine-1',
      petId: 'pet-a',
      vaccineName: 'Karma',
      vaccineDate: date,
      nextDueDate: date,
      reminderLeadDays: 1,
      calendarEventCompleted: true,
      createdAt: date,
      updatedAt: date,
    );
    final examination = ExaminationRecord(
      id: 'exam-1',
      petId: 'pet-a',
      examinationDate: date,
      nextAppointment: date,
      reminderLeadDays: 0,
      appointmentCompleted: true,
      createdAt: date,
      updatedAt: date,
    );
    final parasite = ParasiteRecord(
      id: 'parasite-1',
      petId: 'pet-a',
      type: ParasiteType.external,
      productName: 'Uygulama',
      appliedDate: date,
      nextDueDate: date,
      reminderLeadDays: 1,
      nextDueCompleted: true,
      createdAt: date,
      updatedAt: date,
    );

    final restoredVaccine = VaccineRecord.fromJson(vaccine.toJson());
    final restoredExamination = ExaminationRecord.fromJson(
      examination.toJson(),
    );
    final restoredParasite = ParasiteRecord.fromJson(parasite.toJson());

    expect(restoredVaccine.reminderLeadDays, 1);
    expect(restoredVaccine.calendarEventCompleted, isTrue);
    expect(restoredExamination.reminderLeadDays, 0);
    expect(restoredExamination.appointmentCompleted, isTrue);
    expect(restoredParasite.reminderLeadDays, 1);
    expect(restoredParasite.nextDueCompleted, isTrue);
  });

  test('new health records persist, update and delete', () async {
    final now = DateTime.now();
    final medicine = MedicineRecord(
      id: 'medicine-1',
      petId: 'wrong-pet',
      medicineName: 'Antibiyotik',
      dosage: 'Veteriner talimatı',
      frequency: 'Günde 1',
      startDate: now,
      endDate: now.add(const Duration(days: 7)),
      status: MedicineStatus.active,
      createdAt: now,
      updatedAt: now,
    );

    await HealthStorageService.addMedicine('pet-a', medicine);
    var data = await HealthStorageService.loadForPet('pet-a');
    expect(data.medicines, hasLength(1));
    expect(data.medicines.single.petId, 'pet-a');

    final updated = data.medicines.single.copyWith(
      medicineName: 'Güncel ilaç',
      status: MedicineStatus.completed,
      updatedAt: now.add(const Duration(minutes: 1)),
    );
    await HealthStorageService.updateMedicine('pet-a', updated);
    data = await HealthStorageService.loadForPet('pet-a');
    expect(data.medicines.single.medicineName, 'Güncel ilaç');
    expect(data.medicines.single.status, MedicineStatus.completed);

    await HealthStorageService.deleteMedicine('pet-a', updated.id);
    data = await HealthStorageService.loadForPet('pet-a');
    expect(data.medicines, isEmpty);
  });

  test('records are isolated by petId', () async {
    final now = DateTime.now();
    await HealthStorageService.addDisease(
      'pet-a',
      DiseaseRecord(
        id: 'disease-a',
        petId: 'pet-a',
        diseaseName: 'Kulak enfeksiyonu',
        diagnosisDate: now,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await HealthStorageService.addDisease(
      'pet-b',
      DiseaseRecord(
        id: 'disease-b',
        petId: 'pet-b',
        diseaseName: 'Cilt hassasiyeti',
        diagnosisDate: now,
        createdAt: now,
        updatedAt: now,
      ),
    );

    final petA = await HealthStorageService.loadForPet('pet-a');
    final petB = await HealthStorageService.loadForPet('pet-b');
    expect(petA.diseases.map((item) => item.id), ['disease-a']);
    expect(petB.diseases.map((item) => item.id), ['disease-b']);
  });

  test(
    'legacy care vaccine, exam and weight records remain readable',
    () async {
      final now = DateTime.now();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'patili_dostlar_care_v1_pet-a',
        jsonEncode({
          'asilar': [
            {
              'id': 'legacy-vaccine',
              'asiAdi': 'Karma Aşı',
              'planlananTarih': now
                  .add(const Duration(days: 7))
                  .toIso8601String(),
              'yapilanTarih': null,
              'not': 'Hatırlatma',
            },
          ],
          'kontroller': [
            {
              'id': 'legacy-exam',
              'baslik': 'Genel muayene',
              'planlananTarih': now.toIso8601String(),
              'tur': 'Veteriner',
              'not': 'Kontrol',
            },
          ],
          'kilolar': [
            {
              'id': 'legacy-weight',
              'tarih': now.toIso8601String(),
              'kiloKg': 4.7,
            },
          ],
        }),
      );

      final data = await HealthStorageService.loadForPet('pet-a');
      expect(data.vaccines.single.id, 'legacy-vaccine');
      expect(data.vaccines.single.petId, 'pet-a');
      expect(data.vaccines.single.status, VaccineStatus.scheduled);
      expect(data.examinations.single.id, 'legacy-exam');
      expect(data.measurements.single.weight, 4.7);
    },
  );

  test('aggregate JSON round-trip preserves all health collections', () {
    final now = DateTime.now();
    final original = HealthData(
      vaccines: [
        VaccineRecord(
          id: 'vaccine-1',
          petId: 'pet-a',
          vaccineName: 'Kuduz',
          vaccineDate: now,
          status: VaccineStatus.completed,
          createdAt: now,
          updatedAt: now,
        ),
      ],
      medicines: [
        MedicineRecord(
          id: 'medicine-1',
          petId: 'pet-a',
          medicineName: 'İlaç',
          startDate: now,
          createdAt: now,
          updatedAt: now,
        ),
      ],
      diseases: [
        DiseaseRecord(
          id: 'disease-1',
          petId: 'pet-a',
          diseaseName: 'Hastalık',
          diagnosisDate: now,
          createdAt: now,
          updatedAt: now,
        ),
      ],
      examinations: [
        ExaminationRecord(
          id: 'exam-1',
          petId: 'pet-a',
          examinationDate: now,
          createdAt: now,
          updatedAt: now,
        ),
      ],
      measurements: [
        HealthMeasurement(
          id: 'weight-1',
          petId: 'pet-a',
          measurementDate: now,
          weight: 5,
          createdAt: now,
          updatedAt: now,
        ),
      ],
    );

    final restored = HealthData.fromJson(original.toJson());

    expect(restored.vaccines.single.vaccineName, 'Kuduz');
    expect(restored.medicines.single.medicineName, 'İlaç');
    expect(restored.diseases.single.diseaseName, 'Hastalık');
    expect(restored.examinations.single.id, 'exam-1');
    expect(restored.measurements.single.weight, 5);
  });

  test(
    'new health records persist per pet and monthly total uses the date',
    () async {
      final now = DateTime(2026, 12, 7);
      await HealthStorageService.addParasite(
        'pet-a',
        ParasiteRecord(
          id: '',
          petId: 'other-pet',
          type: ParasiteType.external,
          productName: 'Uygulama',
          appliedDate: now,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await HealthStorageService.addExpense(
        'pet-a',
        HealthExpenseRecord(
          id: '',
          petId: 'other-pet',
          amount: 125.5,
          date: now,
          category: 'Muayene',
        ),
      );
      await HealthStorageService.addSymptomLog(
        'pet-a',
        SymptomLogRecord(
          id: '',
          petId: 'other-pet',
          recordedAt: now,
          symptom: 'İştah gözlemi',
          severity: 2,
        ),
      );
      await HealthStorageService.saveVeterinarianCard(
        'pet-a',
        const VeterinarianCard(veterinarianName: 'Hekim'),
      );

      final saved = await HealthStorageService.loadForPet('pet-a');
      final otherPet = await HealthStorageService.loadForPet('pet-b');
      expect(saved.parasites.single.petId, 'pet-a');
      expect(saved.expenses.single.petId, 'pet-a');
      expect(saved.symptomLogs.single.petId, 'pet-a');
      expect(saved.veterinarianCard?.veterinarianName, 'Hekim');
      expect(otherPet.parasites, isEmpty);
      expect(otherPet.expenses, isEmpty);
      expect(otherPet.symptomLogs, isEmpty);
      expect(
        monthlyHealthExpenseTotal([
          ...saved.expenses,
          HealthExpenseRecord(
            id: 'old',
            petId: 'pet-a',
            amount: 50,
            date: DateTime(2026, 11, 30),
            category: 'Muayene',
          ),
        ], now),
        125.5,
      );
    },
  );

  test('medicine dose history survives JSON serialization', () {
    final recordedAt = DateTime(2026, 12, 7, 9);
    final medicine = MedicineRecord(
      id: 'med',
      petId: 'pet-a',
      medicineName: 'İlaç',
      startDate: recordedAt,
      doseLogs: [
        MedicineDoseLog(
          id: 'dose-1',
          recordedAt: recordedAt,
          status: MedicineDoseStatus.skipped,
          notes: 'Unutuldu',
        ),
      ],
      createdAt: recordedAt,
      updatedAt: recordedAt,
    );

    final restored = MedicineRecord.fromJson(medicine.toJson());
    expect(restored.doseLogs.single.status, MedicineDoseStatus.skipped);
    expect(restored.doseLogs.single.notes, 'Unutuldu');
  });
}
