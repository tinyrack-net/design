import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

/// Real fonts: the title's line box depends on the font's metrics.
Future<void> _loadFonts() async {
  final sans = FontLoader('packages/tinyrack_ui/IBMPlexSans')
    ..addFont(rootBundle.load('assets/fonts/IBMPlexSans-Bold.otf'))
    ..addFont(rootBundle.load('assets/fonts/IBMPlexSans-SemiBold.otf'))
    ..addFont(rootBundle.load('assets/fonts/IBMPlexSans-Regular.otf'));
  await sans.load();
}

Widget _app(Widget child, {TRUiSize? controlSize}) => MaterialApp(
  theme: TinyrackTheme.dark(),
  home: TRUiDensityScope(
    controlSize: controlSize,
    child: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 390, child: child),
      ),
    ),
  ),
);

void main() {
  setUpAll(_loadFonts);

  for (final size in [null, TRUiSize.lg]) {
    testWidgets('a leading control and a one-line title share a centre line '
        '(controlSize $size)', (tester) async {
      await tester.pumpWidget(
        _app(
          TRPaneHeader(
            leading: TRIconButton(
              appearance: TRAppearance.ghost,
              label: 'Back',
              icon: const Icon(LucideIcons.arrowLeft),
              onPressed: () {},
            ),
            title: const Text('Devices'),
          ),
          controlSize: size,
        ),
      );
      final button = tester.getRect(find.byType(TRIconButton));
      final title = tester.getRect(find.text('Devices'));
      expect(title.center.dy, moreOrLessEquals(button.center.dy, epsilon: 0.5));
      // The header body (above the divider) is centred on the same line.
      final header = tester.getRect(find.byType(TRPaneHeader));
      final body = header.height - TRGeneratedBordersProbe.width;
      expect(
        button.center.dy - header.top,
        moreOrLessEquals(body / 2, epsilon: 0.5),
      );
    });
  }

  testWidgets('with a description the leading control aligns to the title '
      'line, not the block', (tester) async {
    await tester.pumpWidget(
      _app(
        TRPaneHeader(
          leading: TRIconButton(
            appearance: TRAppearance.ghost,
            label: 'Back',
            icon: const Icon(LucideIcons.arrowLeft),
            onPressed: () {},
          ),
          title: const Text('Devices'),
          description: const Text('Apps and browsers'),
        ),
      ),
    );
    final button = tester.getRect(find.byType(TRIconButton));
    final title = tester.getRect(find.text('Devices'));
    expect(title.center.dy, moreOrLessEquals(button.center.dy, epsilon: 0.5));
  });
}

/// The divider width, kept local so the test reads as geometry.
abstract final class TRGeneratedBordersProbe {
  static const width = 1.0;
}
