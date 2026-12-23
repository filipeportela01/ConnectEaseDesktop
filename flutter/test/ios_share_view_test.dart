import 'package:flutter/material.dart';
import 'package:flutter_hbb/mobile/widgets/ios_share_view.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(WidgetTester tester, Future<String> Function() onStart,
    {Size size = const Size(390, 700), double textScale = 1}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
          size: size, textScaler: TextScaler.linear(textScale)),
      child:
          Scaffold(body: IosShareView(tr: (key) => key, onStart: onStart)),
    ),
  ));
}

void main() {
  testWidgets('shows what is shared and how to start and stop',
      (tester) async {
    await _pump(tester, () async => kIosShareStarted);
    expect(find.text('ios-share-desc'), findsOneWidget);
    expect(find.text('ios-share-steps'), findsOneWidget);
    expect(find.text('ios-share-stop'), findsOneWidget);
    expect(find.text('ios-share-start'), findsOneWidget);
  });

  testWidgets('shows no warning when the system picker opens',
      (tester) async {
    var calls = 0;
    await _pump(tester, () async {
      calls++;
      return kIosShareStarted;
    });
    await tester.tap(find.text('ios-share-start'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.byKey(kIosShareWarningKey), findsNothing);
  });

  for (final entry in {
    'simulator': 'ios-share-simulator',
    'notifications-denied': 'ios-share-notifications-denied',
    'unavailable': 'ios-share-unavailable',
    'anything else': 'ios-share-unavailable',
  }.entries) {
    testWidgets('"${entry.key}" warns with ${entry.value}', (tester) async {
      await _pump(tester, () async => entry.key);
      await tester.tap(find.text('ios-share-start'));
      await tester.pumpAndSettle();
      expect(find.text(entry.value), findsOneWidget);
    });
  }

  testWidgets('a failing call warns instead of throwing', (tester) async {
    await _pump(tester, () async => throw Exception('no channel'));
    await tester.tap(find.text('ios-share-start'));
    await tester.pumpAndSettle();
    expect(find.text('ios-share-unavailable'), findsOneWidget);
  });

  testWidgets('scrolls on a small phone with large text', (tester) async {
    await _pump(tester, () async => 'simulator',
        size: const Size(320, 400), textScale: 2);
    await tester.ensureVisible(find.text('ios-share-start'));
    await tester.tap(find.text('ios-share-start'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
