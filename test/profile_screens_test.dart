import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patili_dostlar/main.dart';
import 'package:patili_dostlar/screens/profile/profile_screens.dart';
import 'package:patili_dostlar/services/app_settings_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

Pet _pet({required String id, required String name, String? photo}) => Pet(
  id: id,
  name: name,
  type: 'Kedi',
  breed: 'Tekir',
  furColor: 'Gri',
  age: 3,
  galleryImagePath: photo,
);

void main() {
  test('app settings and reminder categories persist locally', () async {
    SharedPreferences.setMockInitialValues({});
    const settings = AppSettings(
      darkMode: true,
      notificationsEnabled: false,
      vaccineRemindersEnabled: false,
      medicineRemindersEnabled: true,
      veterinarianRemindersEnabled: false,
      otherRemindersEnabled: true,
    );

    await AppSettingsStorage.save(settings);
    final loaded = await AppSettingsStorage.load();

    expect(loaded.darkMode, isTrue);
    expect(loaded.notificationsEnabled, isFalse);
    expect(loaded.vaccineRemindersEnabled, isFalse);
    expect(loaded.medicineRemindersEnabled, isTrue);
    expect(loaded.veterinarianRemindersEnabled, isFalse);
    expect(loaded.allowsReminder(ReminderPreferenceCategory.vaccine), isFalse);
    expect(
      loaded.allowsReminder(ReminderPreferenceCategory.other),
      isFalse,
      reason: 'Master notification setting disables every category.',
    );
  });

  testWidgets('profile routes Settings and Support and fits a small screen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final pet = _pet(id: 'profile-route-pet', name: 'Luna');

    await tester.pumpWidget(
      MaterialApp(
        home: MainScreen(
          pets: [pet],
          reminderPets: const [],
          activePetIndex: 0,
          selectedPet: pet,
          furTheme: pet.colorTheme,
          primaryColor: pet.colorTheme.accentForSurface,
          secondaryColor: pet.colorTheme.light,
          selectedIndex: 4,
          isDarkMode: false,
          onThemeModeChanged: (_) async {},
          onIndexChanged: (_) {},
          onSelectPet: (_) async {},
          onAddPet: (_) async {},
          onUpdatePet: (_) async {},
          onDeletePet: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final profileScrollable = find.descendant(
      of: find.byKey(const ValueKey('profile-screen-list')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Ayarlar'),
      240,
      scrollable: profileScrollable.first,
    );
    await tester.drag(profileScrollable.first, const Offset(0, -240));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();
    expect(find.text('Görünüm'), findsOneWidget);

    Navigator.of(tester.element(find.text('Görünüm'))).pop();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Destek'));
    await tester.tap(find.text('Destek'));
    await tester.pumpAndSettle();
    expect(find.text('Sık sorulan sorular'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile name field can be cleared', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final controller = TextEditingController(text: 'İlayda');
    final fieldKey = GlobalKey<FormFieldState<String>>();
    final changedNames = <String>[];
    addTearDown(controller.dispose);
    final pet = _pet(id: 'profile-name-pet', name: 'Misket');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileScreen(
            pets: [pet],
            activePetIndex: 0,
            pet: pet,
            primaryColor: Colors.teal,
            userName: 'İlayda',
            userNameController: controller,
            userNameFieldKey: fieldKey,
            onUserNameChanged: changedNames.add,
            onOpenReminders: () {},
            onSelectPet: (_) async {},
            onUpdatePet: (_) async {},
            onAddPetTap: () {},
            onOpenPetDetail: (_) async {},
            onOpenSettings: () {},
            onOpenSupport: () {},
            onOpenPrivacy: () {},
            onOpenAbout: () {},
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Adı temizle'));
    await tester.pump();

    expect(controller.text, isEmpty);
    expect(changedNames, ['']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('editing an active pet saves changes without changing its id', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final pet = _pet(id: 'edit-pet-id', name: 'Misket');
    Pet? savedPet;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileScreen(
            pets: [pet],
            activePetIndex: 0,
            pet: pet,
            primaryColor: Colors.teal,
            onOpenReminders: () {},
            onSelectPet: (_) async {},
            onUpdatePet: (updated) async {
              savedPet = updated;
            },
            onAddPetTap: () {},
            onOpenPetDetail: (_) async {},
            onOpenSettings: () {},
            onOpenSupport: () {},
            onOpenPrivacy: () {},
            onOpenAbout: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profili düzenle'));
    await tester.pumpAndSettle();
    expect(find.text('Profili Düzenle'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('pet-name-field')),
      'Misket Yeni',
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('pet-save-button')),
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('add-pet-form-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('pet-save-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pet-save-button')));
    await tester.pumpAndSettle();

    expect(savedPet?.id, pet.id);
    expect(savedPet?.name, 'Misket Yeni');
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing animals refreshes active status and street details', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final pets = [
      _pet(id: 'owned-pet', name: 'Misket'),
      Pet(
        id: 'street-pet',
        name: 'Boncuk',
        type: 'Köpek',
        breed: 'Melez',
        furColor: null,
        age: 5,
        isStreetPet: true,
        location: 'Eskişehir',
      ),
    ];
    var activeIndex = 0;
    var openedDetail = false;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: ProfileScreen(
              pets: pets,
              activePetIndex: activeIndex,
              pet: pets[activeIndex],
              primaryColor: Colors.teal,
              onOpenReminders: () {},
              onSelectPet: (index) async {
                setState(() => activeIndex = index);
              },
              onUpdatePet: (_) async {},
              onAddPetTap: () {},
              onOpenPetDetail: (_) async {
                openedDetail = true;
              },
              onOpenSettings: () {},
              onOpenSupport: () {},
              onOpenPrivacy: () {},
              onOpenAbout: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hayvanlarım (2)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Boncuk'));
    await tester.pumpAndSettle();

    expect(find.text('Sokak Dostu'), findsOneWidget);
    expect(find.text('Eskişehir'), findsOneWidget);
    expect(find.text('Aktif hayvan'), findsOneWidget);
    await tester.ensureVisible(find.text('Detaylar'));
    await tester.tap(find.text('Detaylar'));
    expect(openedDetail, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile removes the active pet photo from its profile record', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    const pathProviderChannel = MethodChannel(
      'plugins.flutter.io/path_provider',
    );
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      pathProviderChannel,
      (call) async => Directory.systemTemp.path,
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(pathProviderChannel, null),
    );

    final original = _pet(
      id: 'photo-pet',
      name: 'Luna',
      photo:
          '${Directory.systemTemp.path}${Platform.pathSeparator}external-photo.jpg',
    );
    var currentPet = original;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: ProfileScreen(
              pets: [currentPet],
              activePetIndex: 0,
              pet: currentPet,
              primaryColor: Colors.teal,
              onOpenReminders: () {},
              onSelectPet: (_) async {},
              onUpdatePet: (updated) async {
                setState(() => currentPet = updated);
              },
              onAddPetTap: () {},
              onOpenPetDetail: (_) async {},
              onOpenSettings: () {},
              onOpenSupport: () {},
              onOpenPrivacy: () {},
              onOpenAbout: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Fotoğrafı kaldır'));
    await tester.pumpAndSettle();
    expect(currentPet.galleryImagePath, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('support feedback validates empty subject and message', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: SupportScreen(theme: FurColorTheme.defaultTheme)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Geri bildirim gönder'),
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('support-scroll-view')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text('Geri bildirim gönder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Geri bildirim gönder'));
    await tester.pumpAndSettle();

    expect(find.text('Lütfen bir konu girin.'), findsOneWidget);
    expect(find.text('Lütfen mesajınızı yazın.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings dark theme switch persists and updates the app theme', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var darkMode = false;
    final pet = _pet(id: 'settings-pet', name: 'Luna');

    await tester.pumpWidget(
      MaterialApp(
        home: SettingsScreen(
          pet: pet,
          isDarkMode: darkMode,
          onThemeModeChanged: (value) async {
            darkMode = value;
          },
          onUpdatePet: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    expect(darkMode, isTrue);
    expect((await AppSettingsStorage.load()).darkMode, isTrue);
    expect(tester.takeException(), isNull);
  });
}
