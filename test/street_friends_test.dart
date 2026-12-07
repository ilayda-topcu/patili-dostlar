import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:patili_dostlar/main.dart';
import 'package:patili_dostlar/reminder_system.dart';
import 'package:patili_dostlar/models/street_feeding_point.dart';
import 'package:patili_dostlar/storage/street_feeding_storage.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('feeding point and volunteer care history round-trip through JSON', () {
    final occurredAt = DateTime(2026, 12, 6, 10, 15);
    final point = StreetFeedingPoint(
      id: 'feeding-1',
      name: 'Park köşesi',
      latitude: 39.92,
      longitude: 32.85,
      address: 'Park girişi',
      animalType: 'Kedi ve köpek',
      lastFoodAt: occurredAt,
      lastWaterAt: occurredAt,
      needsWater: true,
      volunteerNote: 'Akşam saatlerinde yoğun.',
      photoPath: 'photo.jpg',
      history: [
        StreetCareLog(
          id: 'care-1',
          type: StreetCareType.veterinarySupport,
          occurredAt: occurredAt,
          note: 'Kontrol edilmeli.',
        ),
      ],
    );

    final restored = StreetFeedingPoint.fromJson(point.toJson());

    expect(restored.id, point.id);
    expect(restored.latitude, point.latitude);
    expect(restored.longitude, point.longitude);
    expect(restored.lastFoodAt, occurredAt);
    expect(restored.lastWaterAt, occurredAt);
    expect(restored.needsWater, isTrue);
    expect(restored.history.single.type, StreetCareType.veterinarySupport);
    expect(restored.history.single.note, 'Kontrol edilmeli.');
  });

  test('storage persists points independently of existing pet data', () async {
    final point = StreetFeedingPoint(
      id: 'feeding-2',
      name: 'Mahalle parkı',
      latitude: 40.1,
      longitude: 29.0,
      address: '',
      animalType: 'Köpek',
    );
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('patili_dostlar_pets_v1', '[{"name":"Luna"}]');

    await StreetFeedingStorage.save([point]);
    final restored = await StreetFeedingStorage.load();

    expect(restored.single.name, 'Mahalle parkı');
    expect(
      preferences.getString('patili_dostlar_pets_v1'),
      '[{"name":"Luna"}]',
    );
  });

  test(
    'malformed storage reports an error without replacing saved data',
    () async {
      final preferences = await SharedPreferences.getInstance();
      const malformed = '{not valid json';
      await preferences.setString(
        'patili_dostlar_street_feeding_points_v1',
        malformed,
      );

      await expectLater(StreetFeedingStorage.load(), throwsFormatException);

      expect(
        preferences.getString('patili_dostlar_street_feeding_points_v1'),
        malformed,
      );
    },
  );

  testWidgets('main navigation opens the Street Friends module', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pet = Pet(
      id: 'test-pet',
      name: 'Luna',
      type: 'Kedi',
      breed: 'Tekir',
      furColor: null,
      age: 2,
    );
    var selectedIndex = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => MainScreen(
            pets: [pet],
            reminderPets: const [
              ReminderPet(
                id: 'test-pet',
                name: 'Luna',
                type: 'Kedi',
                emoji: '🐱',
              ),
            ],
            activePetIndex: 0,
            selectedPet: pet,
            furTheme: FurColorTheme.defaultTheme,
            primaryColor: Colors.teal,
            secondaryColor: Colors.teal.shade50,
            selectedIndex: selectedIndex,
            isDarkMode: false,
            onThemeModeChanged: (_) async {},
            onIndexChanged: (index) => setState(() => selectedIndex = index),
            onSelectPet: (_) async {},
            onAddPet: (_) async {},
            onUpdatePet: (_) async {},
            onDeletePet: (_) async {},
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const ValueKey('paw-navigation-3')));
    await tester.pumpAndSettle();

    expect(find.text('Sokak Dostları'), findsWidgets);
    expect(find.text('Yakındaki besleme noktaları'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('paw-navigation-1')));
    await tester.pumpAndSettle();
    expect(find.text('Aşı Takvimi'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('paw-navigation-4')));
    await tester.pumpAndSettle();
    final remindersItem = find.text('Hatırlatıcılarım');
    await tester.ensureVisible(remindersItem);
    await tester.tap(remindersItem);
    await tester.pumpAndSettle();
    expect(find.text('Hatırlatıcı ekle'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
