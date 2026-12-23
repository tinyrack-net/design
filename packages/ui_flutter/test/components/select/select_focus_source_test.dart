import "dart:ui" as ui;
import "package:flutter/rendering.dart" show RenderRepaintBoundary;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/src/generated/tokens.g.dart';
import 'package:tinyrack_ui/src/internal/focus_source.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

TinyrackThemeData get _colors =>
    TinyrackTheme.light().extension<TinyrackThemeData>()!;

/// Turns animations off without discarding the rest of the media data.
///
/// Keeps the host media data while disabling motion.
Widget _app(Widget child) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(
    body: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: Align(alignment: Alignment.topLeft, child: child),
      ),
    ),
  ),
);

Widget _select({
  TRFieldAppearance appearance = TRFieldAppearance.solid,
  String? defaultValue,
  String? errorText,
  TRSelectPresentation presentation = const TRSelectPresentation.layer(),
}) => TRSelect<String>(
  appearance: appearance,
  defaultValue: defaultValue,
  errorText: errorText,
  presentation: presentation,
  items: const [
    TRSelectItem<String>(value: 'a', label: 'Alpha'),
    TRSelectItem<String>(value: 'b', label: 'Beta'),
  ],
);

/// The border the trigger actually paints right now, resolved from the states
/// the button is really in rather than from a hypothetical state set.
BorderSide _paintedSide(WidgetTester tester) {
  final button = tester.widget<TextButton>(find.byType(TextButton).first);
  final focused = button.focusNode?.hasFocus ?? false;
  return button.style!.side!.resolve(<WidgetState>{
    if (focused) WidgetState.focused,
  })!;
}

Color _paintedFill(WidgetTester tester) {
  final button = tester.widget<TextButton>(find.byType(TextButton).first);
  final focused = button.focusNode?.hasFocus ?? false;
  return button.style!.backgroundColor!.resolve(<WidgetState>{
    if (focused) WidgetState.focused,
  })!;
}

BorderSide _optionSide(WidgetTester tester, String label) {
  final button = tester.widget<MenuItemButton>(
    find.widgetWithText(MenuItemButton, label),
  );
  return button.style!.side!.resolve(<WidgetState>{
    if (button.focusNode?.hasFocus ?? false) WidgetState.focused,
  })!;
}

Color _optionFill(WidgetTester tester, String label) {
  final finder = find.widgetWithText(MenuItemButton, label);
  final button = tester.widget<MenuItemButton>(finder);
  final states = <WidgetState>{
    if (button.focusNode?.hasFocus ?? false) WidgetState.focused,
  };
  final background = button.style!.backgroundBuilder!(
    tester.element(finder),
    states,
    null,
  );
  final frame = background as DecoratedBox;
  expect((frame.decoration as BoxDecoration).border, isNull);
  return ((frame.child as AnimatedContainer).decoration! as BoxDecoration)
      .color!;
}

/// Opens the popup and dismisses it again, touching nothing but the mouse.
///
/// Dismissing by tapping away rather than by choosing a row keeps the flow off
/// the menu's own hit testing, and it lands on the same `onClose` path that
/// restores focus to the trigger, which is where the defect lives.
Future<void> _openAndDismissWithMouse(WidgetTester tester) async {
  // `kind` is load-bearing: the default for `tap` is touch, which flips
  // FocusManager.highlightMode and would let a broken build pass.
  await tester.tap(find.byType(TextButton), kind: PointerDeviceKind.mouse);
  await tester.pumpAndSettle();
  expect(
    find.widgetWithText(MenuItemButton, 'Beta'),
    findsOneWidget,
    reason: 'the popup has to be open for the close path to be exercised',
  );

  await tester.tapAt(const Offset(600, 500), kind: PointerDeviceKind.mouse);
  await tester.pumpAndSettle();
  expect(find.widgetWithText(MenuItemButton, 'Beta'), findsNothing);
}

void main() {
  for (final presentation in [
    const TRSelectPresentation.layer(),
    const TRSelectPresentation.sheet(),
  ]) {
    testWidgets(
      'no corner flare on semantic open; arrows paint an unbroken ring $presentation',
      (t) async {
        final key = GlobalKey();
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: MaterialApp(
              theme: TinyrackTheme.dark(),
              home: Scaffold(
                body: Align(
                  alignment: Alignment.topLeft,
                  child: _select(defaultValue: 'a', presentation: presentation),
                ),
              ),
            ),
          ),
        );
        final trigger = t.getSemantics(find.byType(TextButton));
        trigger.owner!.performAction(trigger.id, ui.SemanticsAction.tap);
        await t.pumpAndSettle();
        Future<void> verify(String name, bool ring) async {
          final box = t.getRect(find.widgetWithText(MenuItemButton, name));
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final data = (await t.runAsync(() async {
            final image = await boundary.toImage();
            try {
              return await image.toByteData(format: ui.ImageByteFormat.rawRgba);
            } finally {
              image.dispose();
            }
          }))!;
          int red(int x, int y) =>
              data.getUint8((y * boundary.size.width.round() + x) * 4);
          final x = box.left.round(),
              y = box.top.round(),
              right = box.right.round(),
              bottom = box.bottom.round();
          final fill = red(x + 12, y + 6);
          if (ring) {
            for (final edge in [
              red(x + 12, y + 1),
              red(x + 12, bottom - 2),
              red(x + 1, y + 12),
              red(right - 2, y + 12),
            ]) {
              expect(edge, greaterThan(fill + 80));
            }
          } else {
            for (final dx in [x, right - 7]) {
              for (final dy in [y, bottom - 7]) {
                for (var i = 0; i < 7; i++) {
                  for (var j = 0; j < 7; j++) {
                    expect(
                      red(dx + i, dy + j),
                      lessThanOrEqualTo(fill + 1),
                      reason: 'Unexpected bright corner at ${dx + i},${dy + j}',
                    );
                  }
                }
              }
            }
          }
        }

        await verify('Alpha', false);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await t.pumpAndSettle();
        await verify('Beta', true);
      },
    );
  }
  setUp(TRFocusSource.instance.debugReset);
  tearDown(TRFocusSource.instance.debugReset);

  testWidgets(
    'a pointer-open ghost select uses selection without a focus border',
    (tester) async {
      await tester.pumpWidget(
        _app(_select(appearance: TRFieldAppearance.ghost)),
      );

      await tester.tap(find.byType(TextButton), kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();

      expect(find.widgetWithText(MenuItemButton, 'Beta'), findsOneWidget);
      expect(_paintedFill(tester), _colors.surfaceSelected);
      expect(_paintedSide(tester).color, Colors.transparent);
      expect(_paintedSide(tester).width, TRGeneratedBorders.defaultWidth);
    },
  );

  for (final presentation in <TRSelectPresentation>[
    const TRSelectPresentation.layer(),
    const TRSelectPresentation.sheet(),
  ]) {
    testWidgets(
      'a pointer-open $presentation selected option uses fill without a focus border',
      (tester) async {
        await tester.pumpWidget(
          _app(_select(defaultValue: 'b', presentation: presentation)),
        );

        await tester.tap(
          find.byType(TextButton),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();

        expect(_optionFill(tester, 'Beta'), isNot(Colors.transparent));
        final side = _optionSide(tester, 'Beta');
        expect(side, BorderSide.none);
      },
    );
  }

  for (final appearance in TRFieldAppearance.values) {
    testWidgets(
      'a mouse-driven ${appearance.name} select round trip leaves no focus border',
      (tester) async {
        await tester.pumpWidget(_app(_select(appearance: appearance)));

        await _openAndDismissWithMouse(tester);

        final side = _paintedSide(tester);
        expect(
          side.color,
          isNot(_colors.focus),
          reason:
              'closing the popup restores focus to the trigger, but the '
              'interaction was a mouse click, so nothing should be emphasised',
        );
        expect(side.width, TRGeneratedBorders.defaultWidth);
      },
    );
  }

  /// Gives the trigger keyboard focus.
  ///
  /// Tab is not enough on its own here: the harness wraps the select in a
  /// scope that takes the first stop, so the trigger's own node is focused
  /// directly and the modality is pinned, because the singleton would
  /// otherwise carry the mouse presses of the cases above into this one.
  Future<void> focusWithKeyboard(WidgetTester tester) async {
    TRFocusSource.instance.debugSetKeyboardModality(true);
    tester
        .widget<TextButton>(find.byType(TextButton).first)
        .focusNode!
        .requestFocus();
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a keyboard-focused solid trigger paints the input focus border',
    (tester) async {
      await tester.pumpWidget(_app(_select()));

      await focusWithKeyboard(tester);

      expect(_paintedFill(tester), _colors.surface);
      final side = _paintedSide(tester);
      expect(side.color, _colors.focus);
      expect(side.width, TRGeneratedBorders.focusWidth);
    },
  );

  testWidgets('keyboard focus outranks hover on the trigger', (tester) async {
    await tester.pumpWidget(_app(_select()));

    await focusWithKeyboard(tester);
    final button = tester.widget<TextButton>(find.byType(TextButton).first);

    expect(
      button.style!.backgroundColor!.resolve({
        WidgetState.focused,
        WidgetState.hovered,
      }),
      _colors.surface,
    );
    expect(
      button.style!.side!.resolve({
        WidgetState.focused,
        WidgetState.hovered,
      })!.color,
      _colors.focus,
    );
  });

  testWidgets(
    'a keyboard-focused ghost trigger paints the input focus border',
    (tester) async {
      await tester.pumpWidget(
        _app(_select(appearance: TRFieldAppearance.ghost)),
      );

      await focusWithKeyboard(tester);

      expect(_paintedFill(tester), _colors.surface);
      final side = _paintedSide(tester);
      expect(side.color, _colors.focus);
      expect(side.width, TRGeneratedBorders.focusWidth);
    },
  );

  testWidgets('a keyboard-driven select round trip keeps the focus border', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_select()));

    await focusWithKeyboard(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(_paintedFill(tester), _colors.surface);
    expect(_paintedSide(tester).color, _colors.focus);
  });

  testWidgets('an invalid trigger keeps its danger emphasis while focused', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_select(errorText: 'Pick one')));

    await focusWithKeyboard(tester);

    final side = _paintedSide(tester);
    expect(
      side.color,
      _colors.danger,
      reason: 'invalid emphasis is not what this change removes',
    );
    expect(side.width, TRGeneratedBorders.focusWidth);
  });
}
