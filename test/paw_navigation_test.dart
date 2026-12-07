import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patili_dostlar/main.dart';

void main() {
  testWidgets('fixed paw navigation presses every selected tab', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.viewPadding = const FakeViewPadding(bottom: 24);

    var selectedIndex = 0;
    var selectionCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: const SizedBox.expand(),
            bottomNavigationBar: AnimatedPawNavigation(
              selectedIndex: selectedIndex,
              activeColor: Colors.teal,
              onIndexChanged: (index) {
                selectionCount++;
                setState(() => selectedIndex = index);
              },
            ),
          ),
        ),
      ),
    );

    for (final iconKey in [
      'home-navigation-logo',
      'street-friends-navigation-logo',
    ]) {
      final logo = find.byKey(ValueKey(iconKey));
      expect(logo, findsOneWidget);
      expect(
        find.descendant(of: logo, matching: find.byType(Image)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: logo, matching: find.byType(ColorFiltered)),
        findsOneWidget,
      );
    }

    final tabRects = List.generate(
      5,
      (index) => tester.getRect(find.byKey(ValueKey('paw-navigation-$index'))),
    );
    for (var index = 0; index < tabRects.length; index++) {
      expect(tabRects[index].width, closeTo(72, 0.1));
      expect(tabRects[index].center.dx, closeTo(36 + index * 72, 0.1));
    }

    for (var index = 0; index < 5; index++) {
      final previousIndex = selectedIndex;
      await tester.tap(find.byKey(ValueKey('paw-navigation-$index')));
      await tester.pump();
      final paw = find.byKey(const ValueKey('animated-paw-image'));
      expect(paw, findsOneWidget);
      final initialPawCenter = tester.getCenter(paw);
      final tabCenter = tester.getCenter(
        find.byKey(ValueKey('paw-navigation-$index')),
      );
      expect((initialPawCenter.dx - tabCenter.dx).abs(), lessThan(0.1));

      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(paw, findsOneWidget);
      final pawCenter = tester.getCenter(paw);
      expect((pawCenter.dx - tabCenter.dx).abs(), lessThan(0.1));
      final pawRect = tester.getRect(paw);
      expect(pawRect.left, greaterThanOrEqualTo(0));
      expect(pawRect.right, lessThanOrEqualTo(360));
      expect(pawRect.top, greaterThanOrEqualTo(0));
      expect(pawRect.bottom, lessThanOrEqualTo(800));

      await tester.pumpAndSettle();
      expect(selectedIndex, index);
      if (previousIndex != index) {
        expect(selectionCount, greaterThan(0));
      }
    }

    final changeCountBeforeReselect = selectionCount;
    await tester.tap(find.byKey(const ValueKey('paw-navigation-4')));
    await tester.pumpAndSettle();
    expect(selectionCount, changeCountBeforeReselect);
    expect(find.byType(Drawer), findsNothing);

    await tester.tap(find.byKey(const ValueKey('paw-navigation-1')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('paw-navigation-3')));
    await tester.pumpAndSettle();
    expect(selectedIndex, 3);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.view.resetViewPadding();
  });
}
