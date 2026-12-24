import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_hbb/mobile/widgets/about_tiles.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:settings_ui/settings_ui.dart';

// The test font is about twice as wide as the real one, so this is shorter
// than the text on screen.
const _version = 'v: 1.5.0';
const _translations = {'Version': 'v'};
const _source = 'github.com/filipeportela01/ConnectEaseDesktop';

Future<void> _pump(WidgetTester tester,
    {required DevicePlatform platform,
    double width = 390,
    double textScale = 1,
    VoidCallback? onOpenSource}) async {
  final size = Size(width, 700);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data:
          MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        body: SettingsList(platform: platform, sections: [
          SettingsSection(
            title: const Text('About'),
            tiles: aboutVersionTiles(
              tr: (key) => _translations[key] ?? key,
              version: '1.5.0',
              sourceLabel: _source,
              onOpenSource: onOpenSource ?? () {},
            ),
          ),
        ]),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

int _lineCount(WidgetTester tester, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(text), matching: find.byType(RichText)));
  return paragraph
      .getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: text.length))
      .map((box) => box.top.round())
      .toSet()
      .length;
}

void main() {
  for (final platform in [DevicePlatform.iOS, DevicePlatform.android]) {
    for (final width in [320.0, 390.0]) {
      testWidgets('${platform.name} $width: the version fits on one line',
          (tester) async {
        await _pump(tester, platform: platform, width: width);
        expect(tester.takeException(), isNull);
        expect(_lineCount(tester, _version), 1);
      });

      testWidgets('${platform.name} $width: large text does not overflow',
          (tester) async {
        await _pump(tester, platform: platform, width: width, textScale: 2);
        expect(tester.takeException(), isNull);
        expect(
            tester.getRect(find.text(_source)).right, lessThanOrEqualTo(width));
      });
    }

    testWidgets('${platform.name}: tapping the link opens the source code',
        (tester) async {
      var calls = 0;
      await _pump(tester, platform: platform, onOpenSource: () => calls++);
      await tester.tap(find.text(_source));
      await tester.pumpAndSettle();
      expect(calls, 1);
    });

    testWidgets('${platform.name}: tapping the version opens nothing',
        (tester) async {
      var calls = 0;
      await _pump(tester, platform: platform, onOpenSource: () => calls++);
      await tester.tap(find.text(_version));
      await tester.pumpAndSettle();
      expect(calls, 0);
    });
  }
}
