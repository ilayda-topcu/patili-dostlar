import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patili_dostlar/main.dart';
import 'package:patili_dostlar/models/health/medicine_record.dart';
import 'package:patili_dostlar/models/health/vaccine_record.dart';
import 'package:patili_dostlar/screens/health/health_module_screens.dart';
import 'package:patili_dostlar/services/health_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Pet _pet() => Pet(
  id: 'health-feature-pet',
  name: 'Misket',
  type: 'Kedi',
  breed: 'Tekir',
  furColor: null,
  age: 3,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('legacy care events retain reminder and completion fields', () {
    final control = KontrolKaydi.fromJson({
      'id': 'control-1',
      'baslik': 'Veteriner',
      'planlananTarih': '2027-05-10T00:00:00.000',
      'reminderLeadDays': 1,
      'completed': true,
      'hasTime': true,
      'repeatIntervalMonths': 3,
      'completedOccurrenceDates': ['2027-08-10'],
    });
    final vaccine = AsiKaydi.fromJson({
      'id': 'vaccine-1',
      'asiAdi': 'Karma',
      'planlananTarih': '2027-05-10T00:00:00.000',
      'reminderLeadDays': 0,
    });

    expect(control.reminderLeadDays, 1);
    expect(control.completed, isTrue);
    expect(control.hasTime, isTrue);
    expect(control.repeatIntervalMonths, 3);
    expect(
      KontrolKaydi.fromJson(control.toJson()).completedOccurrenceDates,
      ['2027-08-10'],
    );
    expect(vaccine.reminderLeadDays, 0);
    expect(AsiKaydi.fromJson(vaccine.toJson()).reminderLeadDays, 0);
  });

  testWidgets('scheduled vaccine can be edited in its calendar list', (
    tester,
  ) async {
    final pet = _pet();
    final now = DateTime.now();
    await HealthStorageService.addVaccine(
      pet.id,
      VaccineRecord(
        id: '',
        petId: pet.id,
        vaccineName: 'Karma',
        vaccineDate: now,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HealthModuleScreen(
          pet: pet,
          module: HealthModule.vaccines,
          theme: pet.colorTheme,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Düzenle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Kuduz');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    final data = await HealthStorageService.loadForPet(pet.id);
    expect(data.vaccines.single.vaccineName, 'Kuduz');
    expect(tester.takeException(), isNull);
  });

  testWidgets('health calendar edits the existing vaccine record', (
    tester,
  ) async {
    final pet = _pet();
    final now = DateTime.now();
    await HealthStorageService.addVaccine(
      pet.id,
      VaccineRecord(
        id: '',
        petId: pet.id,
        vaccineName: 'Karma',
        vaccineDate: now,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HealthScreen(pet: pet, primaryColor: pet.colorTheme.primary),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sağlık Takvimi'), findsOneWidget);
    expect(find.text('Pzt'), findsOneWidget);
    expect(find.text('Karma'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Karma'));
    await tester.pumpAndSettle();
    expect(find.text('Aşı kaydını düzenle'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Kuduz');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    final saved = await HealthStorageService.loadForPet(pet.id);
    expect(saved.vaccines.single.vaccineName, 'Kuduz');
    expect(tester.takeException(), isNull);
  });

  testWidgets('medicine dose actions persist adherence history', (
    tester,
  ) async {
    final pet = _pet();
    final now = DateTime.now();
    await HealthStorageService.addMedicine(
      pet.id,
      MedicineRecord(
        id: '',
        petId: pet.id,
        medicineName: 'İlaç',
        startDate: now,
        createdAt: now,
        updatedAt: now,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HealthModuleScreen(
          pet: pet,
          module: HealthModule.medicines,
          theme: pet.colorTheme,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Doz alındı'));
    await tester.pumpAndSettle();

    final data = await HealthStorageService.loadForPet(pet.id);
    expect(data.medicines.single.doseLogs, hasLength(1));
    expect(
      data.medicines.single.doseLogs.single.status,
      MedicineDoseStatus.taken,
    );
    expect(tester.takeException(), isNull);
  });
}
