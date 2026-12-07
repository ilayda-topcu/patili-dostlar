import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patili_dostlar/main.dart';
import 'package:patili_dostlar/screens/onboarding/aypati_launch_screens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'a fresh install has no generated pet and does not write preferences',
    () async {
      SharedPreferences.setMockInitialValues({});

      expect(await PetStorage.loadPets(), isEmpty);
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    },
  );

  test(
    'existing pet JSON remains available without migration or rewrite',
    () async {
      const storedPets =
          '[{"id":"legacy-pet","name":"Misket","type":"Kedi",'
          '"breed":"Tekir","furColor":"Gri","age":4}]';
      SharedPreferences.setMockInitialValues({
        'patili_dostlar_pets_v1': storedPets,
        'patili_dostlar_selected_pet_v1': 0,
      });

      final pets = await PetStorage.loadPets();
      final preferences = await SharedPreferences.getInstance();

      expect(pets, hasLength(1));
      expect(pets.single.id, 'legacy-pet');
      expect(pets.single.name, 'Misket');
      expect(preferences.getString('patili_dostlar_pets_v1'), storedPets);
    },
  );

  testWidgets('welcome callbacks are available without fake account actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var started = false;
    var continued = false;
    await tester.pumpWidget(
      MaterialApp(
        home: AyPatiWelcomeScreen(
          onStart: () async {
            started = true;
          },
          onContinue: () async {
            continued = true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Minik dostunun sağlığı, hep yanında.'), findsOneWidget);
    expect(find.text('Hesapsız, yerel olarak devam et'), findsOneWidget);
    expect(find.text('Hesap oluştur'), findsNothing);
    expect(find.text('Giriş yap'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Hemen Başla'));
    await tester.tap(find.text('Hemen Başla'));
    await tester.pump();
    expect(started, isTrue);

    await tester.ensureVisible(find.text('Devam Et'));
    await tester.tap(find.text('Devam Et'));
    await tester.pump();
    expect(continued, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('launch gate shows the main screen when startup completes', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AyPatiLaunchGate(
          loading: false,
          mainScreen: const Scaffold(body: Text('Main Screen')),
          minimumSplashDuration: Duration(milliseconds: 10),
        ),
      ),
    );
    expect(find.byType(AyPatiSplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Main Screen'), findsOneWidget);
    expect(find.byType(AyPatiSplashScreen), findsNothing);
    expect(find.byType(AyPatiWelcomeScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('launch gate opens the home screen with no stored pets', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AyPatiLaunchGate(
          loading: false,
          mainScreen: const Scaffold(body: Text('Empty home')),
          minimumSplashDuration: Duration(milliseconds: 10),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Empty home'), findsOneWidget);
    expect(find.byType(AyPatiWelcomeScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('launch gate keeps splash visible for the minimum duration', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AyPatiLaunchGate(
          loading: false,
          mainScreen: const Scaffold(body: Text('Main Screen')),
        ),
      ),
    );

    expect(find.byType(AyPatiSplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1599));
    expect(find.byType(AyPatiSplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Main Screen'), findsOneWidget);
    expect(find.byType(AyPatiSplashScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('splash displays Patİzi identity while startup is pending', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: AyPatiSplashScreen()));

    expect(
      find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.label == 'Patİzi',
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Patİzi logosu',
      ),
      findsOneWidget,
    );
    expect(find.text('Her pati için sevgiyle, sağlıkla.'), findsOneWidget);
    expect(find.byIcon(Icons.pets_rounded), findsNWidgets(4));
    expect(find.text('Yükleniyor...'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
