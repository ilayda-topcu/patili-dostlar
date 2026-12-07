import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patili_dostlar/main.dart';
import 'package:patili_dostlar/home_dashboard_widgets.dart';
import 'package:patili_dostlar/models/health/health_measurement.dart';
import 'package:patili_dostlar/models/health/vaccine_record.dart';
import 'package:patili_dostlar/services/health_storage_service.dart';
import 'package:patili_dostlar/reminder_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

Pet _greetingPet() => Pet(
  id: 'greeting-pet',
  name: 'Misket',
  type: 'Kedi',
  breed: 'Tekir',
  furColor: null,
  age: 3,
);

YemekKaydi _meal(String id, DateTime date) => YemekKaydi(
  id: id,
  tarih: date,
  ogun: 'Sabah',
  mamaAdi: 'Mama',
  miktarGram: 50,
);

AsiKaydi _vaccine(
  String id,
  DateTime date, {
  DateTime? completed,
  String name = 'Karma aşı',
}) => AsiKaydi(
  id: id,
  asiAdi: name,
  planlananTarih: date,
  yapilanTarih: completed,
);

void main() {
  test('home greeting follows hour boundaries and stable daily prefixes', () {
    expect(
      buildHomeGreetingTitle(DateTime(2026, 12, 1, 5), ''),
      'Hoş geldin! Günaydın ☀️',
    );
    expect(
      buildHomeGreetingTitle(DateTime(2026, 12, 1, 10), ''),
      'Hoş geldin! Günaydın ☀️',
    );
    expect(
      buildHomeGreetingTitle(DateTime(2026, 12, 4, 11), ''),
      'Miyav! Merhaba 👋',
    );
    expect(
      buildHomeGreetingTitle(DateTime(2026, 12, 4, 17), ''),
      'Miyav! İyi akşamlar 🌙',
    );
    expect(
      buildHomeGreetingTitle(DateTime(2026, 12, 4, 22), ''),
      'Miyav! İyi geceler 😴',
    );
    expect(
      buildHomeGreetingTitle(DateTime(2026, 12, 4, 8), '  İlayda  '),
      'Günaydın, İlayda ☀️',
    );
  });

  test('home care message prioritizes overdue and upcoming vaccines', () {
    final now = DateTime(2026, 6, 15, 23);
    final pet = _greetingPet();

    expect(
      buildHomeCareMessage(
        pet,
        PetCareData(
          asilar: [_vaccine('late', DateTime(2026, 6, 14, 23))],
          yemekler: [_meal('today', now)],
          kilolar: const [],
        ),
        HealthData.empty(),
        now,
      ),
      'Misket için geciken bir aşı var, veterinerine danışabilirsin.',
    );
    expect(
      buildHomeCareMessage(
        pet,
        PetCareData(
          asilar: [_vaccine('upcoming', DateTime(2026, 6, 22, 1))],
          yemekler: [_meal('today', now)],
          kilolar: const [],
        ),
        HealthData.empty(),
        now,
      ),
      'Misket için Karma aşı 7 gün kaldı.',
    );
    expect(
      buildHomeCareMessage(
        pet,
        PetCareData(
          asilar: [_vaccine('today', DateTime(2026, 6, 15, 1))],
          yemekler: [_meal('today', now)],
          kilolar: const [],
        ),
        HealthData.empty(),
        now,
      ),
      'Misket için Karma aşı bugün.',
    );

    final healthVaccine = VaccineRecord(
      id: 'health-vaccine',
      petId: pet.id,
      vaccineName: 'Kuduz aşısı',
      vaccineDate: DateTime(2026, 6, 15),
      nextDueDate: DateTime(2026, 6, 22),
      status: VaccineStatus.scheduled,
      createdAt: now,
      updatedAt: now,
    );
    final health = HealthData(
      vaccines: [healthVaccine],
      medicines: const [],
      diseases: const [],
      examinations: const [],
      measurements: const [],
    );
    expect(
      buildHomeCareMessage(
        pet,
        PetCareData.empty(),
        health,
        now,
      ),
      'Misket için Kuduz aşısı 7 gün kaldı.',
    );
  });

  test('home care message checks today meals and consecutive meal days', () {
    final now = DateTime(2026, 6, 15, 23);
    final pet = _greetingPet();
    final noVaccineCare = (List<YemekKaydi> meals) => PetCareData(
      asilar: const [],
      yemekler: meals,
      kilolar: const [],
    );

    expect(
      buildHomeCareMessage(
        pet,
        noVaccineCare([_meal('yesterday', DateTime(2026, 6, 14, 23))]),
        HealthData.empty(),
        now,
      ),
      'Bugün Misket için ilk öğünü kaydedelim mi?',
    );
    final threeDayMeals = [
      _meal('today', DateTime(2026, 6, 15, 1)),
      _meal('yesterday', DateTime(2026, 6, 14, 23)),
      _meal('two-days-ago', DateTime(2026, 6, 13, 12)),
    ];
    expect(consecutiveMealDayStreak(threeDayMeals, now), 3);
    expect(
      buildHomeCareMessage(
        pet,
        noVaccineCare(threeDayMeals),
        HealthData.empty(),
        now,
      ),
      '3 gündür düzenli bakım yapıyorsun, Misket mutlu 🐾',
    );
    expect(
      buildHomeCareMessage(
        null,
        noVaccineCare(threeDayMeals),
        HealthData.empty(),
        now,
      ),
      'Bugün dostlarının bakımını birlikte takip edelim.',
    );
  });

  testWidgets('dashboard grids keep only their intended section spacing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeDashboardWidgets(
            pets: const [
              DashboardPetProfile(
                id: 'layout-pet',
                name: 'Misket',
                type: 'Kedi',
                breed: 'Tekir',
                age: 3,
                emoji: '🐱',
                status: 'İyi',
                lastWeight: '4 kg',
                selected: true,
                primary: Colors.teal,
                light: Color(0xFFE0F2F1),
                dark: Color(0xFF004D40),
                textOnPrimary: Colors.white,
              ),
            ],
            reminders: const [],
            reminderBadgeCount: 0,
            accent: Colors.teal,
            lightAccent: Color(0xFFE0F2F1),
            welcomeTitle: 'Günaydın ☀️',
            welcomeMessage: 'Bugün dostlarının bakımını birlikte takip edelim.',
            foodValue: '0 g',
            foodCaption: 'Kayıt yok',
            waterValue: '0 ml',
            waterCaption: 'Kayıt yok',
            healthValue: 'İyi',
            healthCaption: 'Kayıt yok',
            healthNeedsAttention: false,
            weightValue: '4 kg',
            weightCaption: 'Son ölçüm',
            weightChange: '—',
            recentHealthCount: 0,
            completedCareCount: 0,
            loading: false,
            onRefresh: () async {},
            onOpenReminders: () {},
            onSelectPet: (_) {},
            onOpenPet: (_) {},
            onAddPet: () {},
            onAddFood: () {},
            onAddWater: () {},
            onAddWeight: () {},
            onAddHealth: () {},
            onOpenStreetFriends: () {},
            onOpenStatistics: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final careGridBottom = tester
        .getRect(find.byKey(const ValueKey('dashboard-care-grid')))
        .bottom;
    final remindersHeadingTop = tester
        .getRect(find.text('Yaklaşan Hatırlatıcılar'))
        .top;
    expect(remindersHeadingTop - careGridBottom, closeTo(16, 1));

    final quickActionsBottom = tester
        .getRect(find.byKey(const ValueKey('dashboard-quick-actions-grid')))
        .bottom;
    final streetBannerTop = tester
        .getRect(find.byKey(const ValueKey('dashboard-street-friends-card')))
        .top;
    expect(streetBannerTop - quickActionsBottom, closeTo(12, 1));
    expect(tester.takeException(), isNull);
  });

  test('legacy care JSON loads without water records', () {
    final data = PetCareData.fromJson({
      'asilar': [],
      'yemekler': [],
      'kilolar': [],
    });

    expect(data.sular, isEmpty);
  });

  test('water records round-trip through care JSON', () {
    final record = SuKaydi(
      id: 'water-1',
      tarih: DateTime(2026, 3, 12, 9, 30),
      miktarMl: 250,
      not: 'Sabah suyu yenilendi',
    );
    final original = PetCareData(
      asilar: const [],
      yemekler: const [],
      sular: [record],
      kilolar: const [],
    );

    final restored = PetCareData.fromJson(original.toJson());

    expect(restored.sular, hasLength(1));
    expect(restored.sular.single.id, record.id);
    expect(restored.sular.single.tarih, record.tarih);
    expect(restored.sular.single.miktarMl, record.miktarMl);
    expect(restored.sular.single.not, record.not);
  });

  test('statistics respect 7/30 day windows and exclude future values', () {
    final now = DateTime(2026, 6, 15, 12);
    final care = PetCareData(
      asilar: const [],
      yemekler: [
        YemekKaydi(
          id: 'meal-today',
          tarih: now.subtract(const Duration(hours: 1)),
          ogun: 'Sabah',
          mamaAdi: 'Mama',
          miktarGram: 100,
        ),
        YemekKaydi(
          id: 'meal-this-week',
          tarih: DateTime(2026, 6, 12, 9),
          ogun: 'Akşam',
          mamaAdi: 'Mama',
          miktarGram: 50,
        ),
        YemekKaydi(
          id: 'meal-previous',
          tarih: DateTime(2026, 6, 7, 9),
          ogun: 'Akşam',
          mamaAdi: 'Mama',
          miktarGram: 200,
        ),
        YemekKaydi(
          id: 'meal-older',
          tarih: DateTime(2026, 5, 20, 9),
          ogun: 'Akşam',
          mamaAdi: 'Mama',
          miktarGram: 300,
        ),
        YemekKaydi(
          id: 'meal-future',
          tarih: DateTime(2026, 6, 16, 9),
          ogun: 'Akşam',
          mamaAdi: 'Mama',
          miktarGram: 900,
        ),
      ],
      sular: [
        SuKaydi(id: 'water-current', tarih: now, miktarMl: 300),
        SuKaydi(id: 'water-unknown', tarih: now, miktarMl: null),
        SuKaydi(
          id: 'water-previous',
          tarih: DateTime(2026, 6, 7, 9),
          miktarMl: 100,
        ),
      ],
      kilolar: [
        KiloKaydi(id: 'weight-a', tarih: DateTime(2026, 6, 10), kiloKg: 4.2),
        KiloKaydi(id: 'weight-b', tarih: DateTime(2026, 6, 14), kiloKg: 4.4),
        KiloKaydi(id: 'weight-zero', tarih: DateTime(2026, 6, 14), kiloKg: 0),
        KiloKaydi(
          id: 'weight-negative',
          tarih: DateTime(2026, 6, 14),
          kiloKg: -1,
        ),
        KiloKaydi(id: 'weight-future', tarih: DateTime(2026, 6, 16), kiloKg: 5),
      ],
    );
    final health = HealthData.empty();

    final week = StatisticsCalculator.calculate(
      petId: 'pet',
      careData: care,
      healthData: health,
      period: StatisticsPeriod.sevenDays,
      now: now,
    );
    final month = StatisticsCalculator.calculate(
      petId: 'pet',
      careData: care,
      healthData: health,
      period: StatisticsPeriod.thirtyDays,
      now: now,
    );

    expect(week.mealTotal, 150);
    expect(week.mealRecordedDays, 2);
    expect(week.mealDailyAverage, 75);
    expect(week.mealChangePercent, -62.5);
    expect(week.meals, hasLength(2));
    expect(week.waterTotal, 300);
    expect(week.waterRecordedDays, 1);
    expect(week.waterChangePercent, 200);
    expect(week.weightAnalysis.siraliKayitlar, hasLength(2));
    expect(month.mealTotal, 650);
    expect(month.mealRecordedDays, 4);
  });

  test(
    'statistics isolate health measurements by pet and handle empty averages',
    () {
      final now = DateTime(2026, 6, 15, 12);
      final health = HealthData(
        vaccines: const [],
        medicines: const [],
        diseases: const [],
        examinations: const [],
        measurements: [
          HealthMeasurement(
            id: 'other-pet-weight',
            petId: 'other-pet',
            measurementDate: DateTime(2026, 6, 14),
            weight: 20,
            createdAt: now,
            updatedAt: now,
          ),
        ],
      );
      final summary = StatisticsCalculator.calculate(
        petId: 'selected-pet',
        careData: PetCareData.empty(),
        healthData: health,
        period: StatisticsPeriod.sevenDays,
        now: now,
      );

      expect(summary.weights, isEmpty);
      expect(summary.mealDailyAverage, isNull);
      expect(summary.waterDailyAverage, isNull);
      expect(summary.waterChangePercent, isNull);
    },
  );

  test('weight analysis discards non-positive and non-finite measurements', () {
    final result = Istatistik.kiloAnalizi([
      KiloKaydi(id: 'valid', tarih: DateTime(2026, 6, 1), kiloKg: 4),
      KiloKaydi(id: 'zero', tarih: DateTime(2026, 6, 2), kiloKg: 0),
      KiloKaydi(id: 'negative', tarih: DateTime(2026, 6, 3), kiloKg: -2),
      KiloKaydi(
        id: 'infinite',
        tarih: DateTime(2026, 6, 4),
        kiloKg: double.infinity,
      ),
    ]);

    expect(result.siraliKayitlar.map((entry) => entry.id), ['valid']);
    expect(result.ortalama, 4);
    expect(result.guvenAlt, isNull);
  });

  test(
    'vaccine analysis separates completed, upcoming, and overdue records',
    () {
      final now = DateTime(2026, 6, 15, 12);
      final care = PetCareData(
        asilar: [
          AsiKaydi(
            id: 'overdue',
            asiAdi: 'Gecikmiş',
            planlananTarih: DateTime(2026, 6, 10),
          ),
          AsiKaydi(
            id: 'soon',
            asiAdi: 'Yaklaşan',
            planlananTarih: DateTime(2026, 6, 18),
          ),
          AsiKaydi(
            id: 'later',
            asiAdi: 'Daha sonra',
            planlananTarih: DateTime(2026, 6, 25),
          ),
          AsiKaydi(
            id: 'completed',
            asiAdi: 'Tamamlandı',
            planlananTarih: DateTime(2026, 6, 12),
            yapilanTarih: DateTime(2026, 6, 12),
          ),
        ],
        yemekler: const [],
        kilolar: const [],
      );

      final week = StatisticsCalculator.calculate(
        petId: 'pet',
        careData: care,
        healthData: HealthData.empty(),
        period: StatisticsPeriod.sevenDays,
        now: now,
      );
      final month = StatisticsCalculator.calculate(
        petId: 'pet',
        careData: care,
        healthData: HealthData.empty(),
        period: StatisticsPeriod.thirtyDays,
        now: now,
      );

      expect(week.completedVaccines, 1);
      expect(week.vaccineAnalysis.yaklasanAsiSayisi, 1);
      expect(week.vaccineAnalysis.gecikenAsiSayisi, 1);
      expect(month.vaccineAnalysis.yaklasanAsiSayisi, 2);
    },
  );

  testWidgets('pet selector updates the selected summary on narrow screens', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final pet = Pet(
      id: 'dashboard-pet',
      name: 'Misket',
      type: 'Kedi',
      breed: 'Tekir',
      furColor: 'Gri',
      age: 3,
    );
    final otherPet = Pet(
      id: 'dashboard-pet-2',
      name: 'Boncuk',
      type: 'Köpek',
      breed: 'Melez',
      furColor: 'Siyah',
      age: 5,
    );
    final pets = [pet, otherPet];
    var activePetIndex = 0;
    var addPetTapped = false;
    int? openedPetIndex;
    final now = DateTime.now();
    Reminder createReminder(String id, String petId, String title) => Reminder(
      id: id,
      petId: petId,
      category: ReminderCategory.feeding,
      title: title,
      description: '',
      scheduledAt: now.subtract(const Duration(days: 1)),
      repeat: ReminderRepeat.once,
      leadMinutes: 0,
      customIntervalDays: 7,
      status: ReminderStatus.active,
      notificationsEnabled: false,
      createdAt: now,
    );
    await ReminderStorage.save([
      createReminder('misket-reminder-1', pet.id, 'Mama takibi'),
      createReminder('misket-reminder-2', pet.id, 'Su takibi'),
      createReminder('boncuk-reminder', otherPet.id, 'Veteriner ziyareti'),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: HomeDashboardScreen(
              pets: pets,
              activePetIndex: activePetIndex,
              selectedPet: pets[activePetIndex],
              onSelectPet: (index) async {
                setState(() => activePetIndex = index);
              },
              onAddPetTap: () => addPetTapped = true,
              onOpenPetDetail: (index) async {
                openedPetIndex = index;
              },
              onOpenReminders: () {},
              onOpenStreetFriends: () {},
              onOpenStatistics: () {},
              onAddFood: () async {},
              onAddWater: () async {},
              onAddWeight: () async {},
              onAddHealth: () async {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bugünün Bakımı'), findsOneWidget);
    expect(find.text('Su takibi'), findsOneWidget);
    expect(find.text('2 hayvan'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('dashboard-selected-pet-summary')),
        matching: find.text('Misket'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('2 gecikmiş hatırlatıcı'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('dashboard-pet-avatar-dashboard-pet-2')),
    );
    await tester.pumpAndSettle();

    expect(activePetIndex, 1);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('dashboard-selected-pet-summary')),
        matching: find.text('Boncuk'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('1 gecikmiş hatırlatıcı'), findsOneWidget);
    final summaryCard = find.byKey(
      const ValueKey('dashboard-selected-pet-summary'),
    );
    expect(
      find.descendant(of: summaryCard, matching: find.text('Son kilo')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: summaryCard, matching: find.text('Sağlık durumu')),
      findsOneWidget,
    );
    expect(find.text('Profil detayına git'), findsOneWidget);
    expect(find.text('Profil detayları'), findsNothing);
    final profileButton = find.byKey(
      const ValueKey('dashboard-selected-pet-open'),
    );
    expect(
      tester.getSize(profileButton).width,
      greaterThan(tester.getSize(summaryCard).width - 32),
    );
    await tester.ensureVisible(profileButton);
    await tester.tap(profileButton);
    await tester.pumpAndSettle();
    expect(openedPetIndex, 1);
    await tester.drag(
      find.byKey(const ValueKey('dashboard-main-scroll')),
      const Offset(0, 1000),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const ValueKey('dashboard-pet-selector')),
      const Offset(-180, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('dashboard-add-pet')));
    expect(addPetTapped, isTrue);
    await tester.scrollUntilVisible(
      find.text('Yaklaşan Hatırlatıcılar'),
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('dashboard-main-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Boncuk · Veteriner ziyareti'), findsOneWidget);
    expect(find.text('Misket · Mama takibi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('statistics show values from persisted care records', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final pet = Pet(
      id: 'statistics-pet',
      name: 'Boncuk',
      type: 'Kedi',
      breed: 'Tekir',
      furColor: 'Gri',
      age: 2,
    );
    await PetCareStorage.saveForPet(
      pet.id,
      PetCareData(
        asilar: const [],
        yemekler: [
          YemekKaydi(
            id: 'meal-1',
            tarih: DateTime.now(),
            ogun: 'Sabah',
            mamaAdi: 'Mama',
            miktarGram: 50,
          ),
        ],
        sular: [SuKaydi(id: 'water-1', tarih: DateTime.now(), miktarMl: 250)],
        kilolar: const [],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatisticsScreen(pet: pet, primaryColor: Colors.teal),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 kayıt'), findsOneWidget);
    expect(find.text('250 ml'), findsOneWidget);
    expect(find.text('620 ml'), findsNothing);
  });

  testWidgets(
    'statistics period selector works without narrow-screen overflow',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final pet = Pet(
        id: 'narrow-statistics-pet',
        name: 'Boncuk',
        type: 'Kedi',
        breed: 'Tekir',
        furColor: 'Gri',
        age: 2,
      );
      final now = DateTime.now();
      await PetCareStorage.saveForPet(
        pet.id,
        PetCareData(
          asilar: const [],
          yemekler: [
            YemekKaydi(
              id: 'narrow-meal',
              tarih: now,
              ogun: 'Sabah',
              mamaAdi: 'Mama',
              miktarGram: 50,
            ),
          ],
          sular: [SuKaydi(id: 'narrow-water', tarih: now, miktarMl: 200)],
          kilolar: [
            KiloKaydi(
              id: 'narrow-weight-1',
              tarih: now.subtract(const Duration(days: 5)),
              kiloKg: 4.1,
            ),
            KiloKaydi(
              id: 'narrow-weight-2',
              tarih: now.subtract(const Duration(days: 3)),
              kiloKg: 4.2,
            ),
            KiloKaydi(id: 'narrow-weight-3', tarih: now, kiloKg: 4.3),
          ],
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatisticsScreen(pet: pet, primaryColor: Colors.teal),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Son 7 Gün'), findsOneWidget);

      await tester.tap(find.text('Son 30 Gün'));
      await tester.pumpAndSettle();
      expect(find.text('Son 30 Gün'), findsOneWidget);
      await tester.drag(
        find.byKey(const ValueKey('statistics-scroll-view')),
        const Offset(0, -1800),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kilo grafiği ve değişimi'), findsOneWidget);
      final weightChart = find.descendant(
        of: find.byType(KiloGrafikKarti),
        matching: find.byType(CustomPaint),
      );
      final chartTopLeft = tester.getTopLeft(weightChart.first);
      await tester.tapAt(chartTopLeft + const Offset(40, 70));
      await tester.pumpAndSettle();
      expect(find.textContaining('4.1 kg'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
