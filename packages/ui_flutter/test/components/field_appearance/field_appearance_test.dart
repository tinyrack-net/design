import 'package:flutter/services.dart';
import 'package:tinyrack_ui/src/internal/focus_source.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/src/generated/tokens.g.dart';
import 'package:tinyrack_ui/src/internal/field_chrome.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

TinyrackThemeData get _colors =>
    TinyrackTheme.light().extension<TinyrackThemeData>()!;

Widget _app(Widget child) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(
    body: MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: Align(alignment: Alignment.topLeft, child: child),
    ),
  ),
);

void main() {
  for (final dark in [true, false]) {
    testWidgets(
      'quiet autofocus and taps, visible Tab and Shift+Tab (dark: $dark)',
      (tester) async {
        TRFocusSource.instance.debugReset();
        addTearDown(TRFocusSource.instance.debugReset);
        final theme = dark ? TinyrackTheme.dark() : TinyrackTheme.light();
        final colors = theme.extension<TinyrackThemeData>()!;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(
              body: Column(
                children: [
                  TRTextField(
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                  ),
                  TRTextField(),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final fields = find.byType(TRTextField);
        final first = tester.getRect(fields.first);
        BorderSide side(int i) => tester
            .widgetList<AnimatedContainer>(
              find.descendant(
                of: fields.at(i),
                matching: find.byType(AnimatedContainer),
              ),
            )
            .map((c) => c.foregroundDecoration)
            .whereType<BoxDecoration>()
            .single
            .border!
            .top;
        final quiet = BorderSide(
          color: (dark ? TRGeneratedColors.dark : TRGeneratedColors.light)
              .controlBorder,
          width: TRGeneratedBorders.defaultWidth,
        );
        final strong = BorderSide(
          color: dark ? colors.textMuted : colors.focus,
          width: TRGeneratedBorders.focusWidth,
        );
        expect(side(0), quiet);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
        await tester.pumpAndSettle();
        expect(side(0), quiet);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(side(1), strong);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await tester.pumpAndSettle();
        expect(side(0), strong);
        expect(tester.getRect(fields.first), first);
        await tester.tap(fields.last);
        await tester.pumpAndSettle();
        expect(side(1), quiet);
        expect(
          (strong.color.computeLuminance() + 0.05) /
              (colors.surface.computeLuminance() + 0.05),
          dark ? greaterThan(3) : lessThan(1 / 3),
        );
      },
    );
  }
  testWidgets('editing completion can keep focus while submitting', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    String? submitted;
    await tester.pumpWidget(
      _app(
        TRTextField(
          focusNode: node,
          onEditingComplete: () {},
          onSubmitted: (value) => submitted = value,
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), 'server');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(node.hasFocus, isTrue);
    expect(submitted, 'server');
  });
  group('resolveFieldChrome', () {
    const solidFill = Color(0xFF010203);

    TRFieldChrome resolve(
      TRFieldAppearance appearance, {
      bool enabled = true,
      bool error = false,
      bool focused = false,
      bool hovered = false,
      bool open = false,
      bool readOnly = false,
    }) => resolveFieldChrome(
      appearance: appearance,
      colors: _colors,
      solidFill: solidFill,
      brightness: Brightness.light,
      enabled: enabled,
      error: error,
      focused: focused,
      hovered: hovered,
      open: open,
      readOnly: readOnly,
    );

    test(
      'solid frames prioritize invalid, focus, interactive hover, then rest',
      () {
        const solid = TRFieldAppearance.solid;
        for (final chrome in [resolve(solid), resolve(solid, open: true)]) {
          expect(chrome.fill, solidFill);
          expect(chrome.borderColor, TRGeneratedColors.light.controlBorder);
          expect(chrome.borderWidth, TRGeneratedBorders.defaultWidth);
        }
        for (final chrome in [
          resolve(solid, hovered: true, readOnly: true),
          resolve(solid, hovered: true, focused: true, enabled: false),
        ]) {
          expect(chrome.fill, solidFill);
          expect(chrome.borderColor, TRGeneratedColors.light.controlBorder);
          expect(chrome.borderWidth, TRGeneratedBorders.defaultWidth);
        }
        expect(
          resolve(solid, hovered: true).borderColor,
          TRGeneratedColors.light.borderStrong,
        );
        final focus = resolve(solid, hovered: true, focused: true);
        expect(focus.borderColor, _colors.focus);
        expect(focus.borderWidth, TRGeneratedBorders.focusWidth);
        expect(
          resolve(solid, error: true, hovered: true).borderColor,
          _colors.dangerBorder,
        );
        final invalid = resolve(solid, error: true, focused: true);
        expect(invalid.borderColor, _colors.dangerForeground);
        expect(invalid.borderWidth, TRGeneratedBorders.focusWidth);
      },
    );

    test('ghost is flat at rest and when disabled or read-only', () {
      for (final chrome in [
        resolve(TRFieldAppearance.ghost),
        resolve(TRFieldAppearance.ghost, enabled: false),
        resolve(TRFieldAppearance.ghost, readOnly: true),
        // A read-only field must not answer the pointer either.
        resolve(TRFieldAppearance.ghost, hovered: true, readOnly: true),
      ]) {
        expect(chrome.fill, Colors.transparent);
        expect(chrome.borderColor, Colors.transparent);
      }
    });

    test('ghost keeps hover, focus, open, and invalid emphasis', () {
      final colors = _colors;

      final hovered = resolve(TRFieldAppearance.ghost, hovered: true);
      expect(hovered.fill, colors.surfaceHover);
      expect(hovered.borderColor, Colors.transparent);

      final focused = resolve(TRFieldAppearance.ghost, focused: true);
      expect(focused.fill, colors.surface);
      expect(focused.borderColor, colors.focus);

      final open = resolve(TRFieldAppearance.ghost, open: true);
      expect(open.fill, colors.surfaceSelected);
      expect(open.borderColor, Colors.transparent);
      expect(open.borderWidth, TRGeneratedBorders.defaultWidth);

      final invalid = resolve(TRFieldAppearance.ghost, error: true);
      expect(invalid.borderColor, colors.dangerBorder);

      final invalidFocused = resolve(
        TRFieldAppearance.ghost,
        error: true,
        focused: true,
      );
      expect(invalidFocused.borderColor, colors.danger);
    });

    test('plain paints no chrome of its own in any interactive state', () {
      // The enclosing group owns the frame, so the field must not answer
      // hover, focus, or open with a second border inside that frame.
      for (final chrome in [
        resolve(TRFieldAppearance.plain),
        resolve(TRFieldAppearance.plain, hovered: true),
        resolve(TRFieldAppearance.plain, focused: true),
        resolve(TRFieldAppearance.plain, open: true),
        resolve(TRFieldAppearance.plain, enabled: false),
        resolve(TRFieldAppearance.plain, readOnly: true),
      ]) {
        expect(chrome.fill, Colors.transparent);
        expect(chrome.borderColor, Colors.transparent);
        expect(chrome.borderWidth, greaterThan(0));
      }
    });

    test('plain still reports an invalid value', () {
      // A group cannot know the field is invalid, so this emphasis is the one
      // thing the field keeps.
      final colors = _colors;

      expect(
        resolve(TRFieldAppearance.plain, error: true).borderColor,
        colors.dangerBorder,
      );
      expect(
        resolve(
          TRFieldAppearance.plain,
          error: true,
          focused: true,
        ).borderColor,
        colors.danger,
      );
    });

    test('ghost never changes a field metric', () {
      // Every ghost state returns a real border width, so a field keeps the
      // same box whichever appearance it is given.
      for (final chrome in [
        resolve(TRFieldAppearance.ghost),
        resolve(TRFieldAppearance.ghost, hovered: true),
        resolve(TRFieldAppearance.ghost, enabled: false),
        resolve(TRFieldAppearance.ghost, error: true),
      ]) {
        expect(chrome.borderWidth, greaterThan(0));
      }
    });
  });

  testWidgets('a ghost select trigger drops only its resting chrome', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const TRSelect<String>(
          appearance: TRFieldAppearance.ghost,
          items: [TRSelectItem<String>(value: 'a', label: 'Alpha')],
        ),
      ),
    );
    final style = tester.widget<TextButton>(find.byType(TextButton)).style!;
    final colors = _colors;

    expect(style.backgroundColor!.resolve(<WidgetState>{}), Colors.transparent);
    expect(style.side!.resolve(<WidgetState>{})!.color, Colors.transparent);
    expect(
      style.backgroundColor!.resolve({WidgetState.hovered}),
      colors.surfaceHover,
    );
    expect(
      style.backgroundColor!.resolve({WidgetState.focused}),
      colors.surface,
      reason: 'keyboard focus restores the shared field surface',
    );
    expect(
      style.side!.resolve({WidgetState.focused})!.color,
      colors.focus,
      reason: 'keyboard focus uses the same focus border as an input',
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets('solid select and input share frame tokens in $brightness', (
      tester,
    ) async {
      final light = brightness == Brightness.light;
      final tokens = light ? TRGeneratedColors.light : TRGeneratedColors.dark;
      await tester.pumpWidget(
        MaterialApp(
          theme: light ? TinyrackTheme.light() : TinyrackTheme.dark(),
          home: const Scaffold(
            body: Column(
              children: [
                TRSelect<String>(
                  width: 320,
                  items: [TRSelectItem(value: 'a', label: 'Alpha')],
                ),
                TRTextField(initialValue: 'design'),
              ],
            ),
          ),
        ),
      );
      final style = tester.widget<TextButton>(find.byType(TextButton)).style!;
      final frame = tester
          .widgetList<AnimatedContainer>(
            find.descendant(
              of: find.byType(TRTextField),
              matching: find.byType(AnimatedContainer),
            ),
          )
          .map((c) => c.foregroundDecoration)
          .whereType<BoxDecoration>()
          .first;
      final side = style.side!.resolve({})!;
      expect(side.color, tokens.controlBorder);
      expect(side, frame.border!.top);
      expect(side.width, TRGeneratedBorders.defaultWidth);
      final shape = style.shape!.resolve({})! as RoundedRectangleBorder;
      expect(shape.borderRadius, frame.borderRadius);
      expect(
        style.side!.resolve({WidgetState.hovered})!.color,
        tokens.borderStrong,
      );
    });
  }
  testWidgets('a solid select trigger keeps its resting chrome', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const TRSelect<String>(
          items: [TRSelectItem<String>(value: 'a', label: 'Alpha')],
        ),
      ),
    );
    final style = tester.widget<TextButton>(find.byType(TextButton)).style!;

    expect(style.backgroundColor!.resolve(<WidgetState>{}), _colors.surface);
    expect(
      style.side!.resolve(<WidgetState>{})!.color,
      TRGeneratedColors.light.controlBorder,
    );
  });

  testWidgets('a focused plain text field leaves the frame to its group', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: TRMeasurements.measureSm,
          child: TRTextField(
            appearance: TRFieldAppearance.plain,
            focusNode: focusNode,
          ),
        ),
      ),
    );

    Color border() => tester
        .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
        .map((container) => container.foregroundDecoration)
        .whereType<BoxDecoration>()
        .map((decoration) => decoration.border!.top.color)
        .first;

    expect(border(), Colors.transparent);

    focusNode.requestFocus();
    await tester.pumpAndSettle();

    expect(
      border(),
      Colors.transparent,
      reason: 'the surface wrapping the field paints the focus ring instead',
    );
  });

  testWidgets('an invalid text field paints the error border without a '
      'message', (tester) async {
    // A field whose message is owned by an enclosing component still has to
    // read as invalid on its own frame.
    await tester.pumpWidget(_app(const TRTextField(invalid: true)));
    await tester.pumpAndSettle();

    final border = tester
        .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
        .map((container) => container.foregroundDecoration)
        .whereType<BoxDecoration>()
        .map((decoration) => decoration.border!.top.color);
    expect(border, contains(_colors.dangerBorder));
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('ghost OTP slots stay flat until they are invalid', (
    tester,
  ) async {
    Future<List<BoxDecoration>> slots({String? errorText}) async {
      await tester.pumpWidget(
        _app(
          TROtpField(
            appearance: TRFieldAppearance.ghost,
            errorText: errorText,
            length: 3,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester
          .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
          .map((container) => container.decoration)
          .whereType<BoxDecoration>()
          .toList();
    }

    final resting = await slots();
    expect(resting, isNotEmpty);
    for (final decoration in resting) {
      expect(decoration.color, Colors.transparent);
      expect(decoration.border!.top.color, Colors.transparent);
    }

    final invalid = await slots(errorText: 'Wrong code');
    expect(
      invalid.map((decoration) => decoration.border!.top.color),
      everyElement(_colors.dangerBorder),
    );
  });
}
