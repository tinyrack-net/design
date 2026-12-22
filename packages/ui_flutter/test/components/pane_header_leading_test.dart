import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

/// Real fonts: the title's line box depends on the font's metrics.
Future<void> _loadFonts() async {
  final sans = FontLoader('packages/tinyrack_ui/PretendardJPVariable')
    ..addFont(rootBundle.load('assets/fonts/PretendardJPVariable.ttf'));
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

  testWidgets(
    'an inline action does not shift the title below the leading control',
    (tester) async {
      await tester.pumpWidget(
        _app(
          TRPaneHeader(
            leading: TRIconButton(
              label: 'Menu',
              icon: const Icon(LucideIcons.menu),
              onPressed: () {},
            ),
            title: Row(
              children: [
                const Expanded(child: Text('New chat')),
                TRIconButton(
                  label: 'Jump',
                  uiSize: TRUiSize.md,
                  icon: const Icon(LucideIcons.arrowDown),
                  onPressed: () {},
                ),
              ],
            ),
          ),
          controlSize: TRUiSize.lg,
        ),
      );
      final center = tester.getCenter(find.byType(TRIconButton).first).dy;
      expect(
        tester.getCenter(find.text('New chat')).dy,
        moreOrLessEquals(center, epsilon: 0.5),
      );
      expect(tester.getCenter(find.byType(TRIconButton).last).dy, center);
    },
  );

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

  for (final size in [null, TRUiSize.lg, TRUiSize.xl]) {
    testWidgets('headers with and without a leading control stand the same '
        'height and hold the control (controlSize $size)', (tester) async {
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              const TRPaneHeader(key: ValueKey('bare'), title: Text('Chat')),
              TRPaneHeader(
                key: const ValueKey('lead'),
                leading: TRIconButton(
                  appearance: TRAppearance.ghost,
                  label: 'Back',
                  icon: const Icon(LucideIcons.arrowLeft),
                  onPressed: () {},
                ),
                title: const Text('Devices'),
              ),
            ],
          ),
          controlSize: size,
        ),
      );
      final bare = tester.getRect(find.byKey(const ValueKey('bare')));
      final lead = tester.getRect(find.byKey(const ValueKey('lead')));
      expect(lead.height, bare.height);
      final button = tester.getRect(find.byType(TRIconButton));
      final body = lead.height - TRGeneratedBordersProbe.width;
      expect(button.top - lead.top, greaterThanOrEqualTo(TRSpacing.small));
      expect(
        button.center.dy - lead.top,
        moreOrLessEquals(body / 2, epsilon: 0.5),
      );
      // Title without a control sits on the same centre line.
      final title = tester.getRect(find.text('Chat'));
      expect(
        title.center.dy - bare.top,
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
