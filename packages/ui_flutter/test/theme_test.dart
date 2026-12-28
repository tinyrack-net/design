import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/src/generated/tokens.g.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _wrapNarrow(Widget child, {double width = 240}) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: child,
      ),
    ),
  ),
);

/// The [Focus] a [TRRadio] owns, which is a descendant rather than the
/// ancestor [Focus] the group installs for its arrow keys.
Focus _radioFocus(WidgetTester tester, int index) => tester.widget<Focus>(
  find.descendant(
    of: find.byType(TRRadio).at(index),
    matching: find.byType(Focus),
  ),
);

FocusNode _radioFocusNode(WidgetTester tester, int index) =>
    _radioFocus(tester, index).focusNode!;

/// Two routes whose page transition can be driven from the first one.
Widget _pageTransitionApp({TargetPlatform? platform}) => MaterialApp(
  theme: TinyrackTheme.light().copyWith(platform: platform),
  home: Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (routeContext) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(routeContext).pop(),
                child: const Text('second'),
              ),
            ),
          ),
        ),
        child: const Text('open'),
      ),
    ),
  ),
);

void main() {
  test('every platform animates pages with the Tinyrack builder', () {
    for (final theme in <ThemeData>[
      TinyrackTheme.light(),
      TinyrackTheme.dark(),
    ]) {
      for (final platform in TargetPlatform.values) {
        expect(
          theme.pageTransitionsTheme.builders[platform],
          isA<TRPageTransitionsBuilder>(),
          reason: 'no Tinyrack page transition for $platform',
        );
      }
    }
  });

  test('every platform presses with the same splash', () {
    // Material reaches for the ink sparkle on Android and the ripple
    // everywhere else. The sparkle also compiles a fragment shader, which a
    // headless test environment cannot always provide, so the divergence
    // shows up as an intermittent failure rather than a visible difference.
    for (final theme in <ThemeData>[
      TinyrackTheme.light(),
      TinyrackTheme.dark(),
    ]) {
      expect(theme.splashFactory, same(InkRipple.splashFactory));
    }
  });

  testWidgets('a pushed page uses navigation motion without overlay scaling', (
    tester,
  ) async {
    await tester.pumpWidget(
      _pageTransitionApp(platform: TargetPlatform.windows),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(TRMotion.slow ~/ 2);

    final midFlight = tester.getRect(find.text('second'));
    await tester.pumpAndSettle();
    final settled = tester.getRect(find.text('second'));

    expect(midFlight.size, settled.size);
  });

  testWidgets('a popped page keeps navigation content at its settled scale', (
    tester,
  ) async {
    await tester.pumpWidget(
      _pageTransitionApp(platform: TargetPlatform.windows),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final settled = tester.getRect(find.text('second'));

    await tester.tap(find.text('second'));
    await tester.pump();
    await tester.pump(TRMotion.slow ~/ 2);

    final page = find.text('second');
    expect(tester.getRect(page).left, greaterThan(settled.left));
    final fades = tester.widgetList<FadeTransition>(
      find.ancestor(of: page, matching: find.byType(FadeTransition)),
    );
    expect(
      fades.any((f) => f.opacity.value > 0 && f.opacity.value < 1),
      isTrue,
    );
    final midFlight = tester.getRect(page).size;
    expect(midFlight.width, closeTo(settled.width, 0.001));
    expect(midFlight.height, closeTo(settled.height, 0.001));
  });

  testWidgets('disabled animations skip the page transition', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _pageTransitionApp(),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(TRMotion.slow ~/ 2);

    final midFlight = tester.getRect(find.text('second'));
    await tester.pumpAndSettle();

    expect(midFlight, tester.getRect(find.text('second')));
  });

  test('light and dark themes expose semantic extensions', () {
    final light = TinyrackTheme.light().extension<TinyrackThemeData>()!;
    final dark = TinyrackTheme.dark().extension<TinyrackThemeData>()!;

    expect(light.surface, isNot(dark.surface));
    expect(light.foregroundFor(TRIntent.danger), light.dangerForeground);
    expect(dark.surfaceFor(TRIntent.info), dark.infoSurface);
    expect(
      TinyrackTheme.light().textTheme.bodyMedium?.fontFamily,
      'packages/tinyrack_ui/PretendardJPVariable',
    );
    expect(
      TinyrackTheme.light().textTheme.bodyMedium?.fontFamily,
      isNot(contains('packages/tinyrack_ui/packages/tinyrack_ui')),
    );
  });

  test('light and dark themes expose illustration roles', () {
    for (final (theme, generated) in <(ThemeData, TRGeneratedColorTheme)>[
      (TinyrackTheme.light(), TRGeneratedColors.light),
      (TinyrackTheme.dark(), TRGeneratedColors.dark),
    ]) {
      final illustration = theme.extension<TinyrackIllustrationThemeData>()!;
      expect(illustration.fillPrimary, generated.illustrationFillPrimary);
      expect(illustration.fillSecondary, generated.illustrationFillSecondary);
      expect(illustration.fillTertiary, generated.illustrationFillTertiary);
      expect(illustration.detail, generated.illustrationDetail);
      expect(illustration.stroke, generated.illustrationStroke);
      expect(illustration.shadow, generated.illustrationShadow);
    }
  });

  test('themes map Material color roles onto Tinyrack tokens', () {
    final themes =
        <(ThemeData, TRGeneratedColorTheme, TRGeneratedColorTheme, bool)>[
          (
            TinyrackTheme.light(),
            TRGeneratedColors.light,
            TRGeneratedColors.dark,
            true,
          ),
          (
            TinyrackTheme.dark(),
            TRGeneratedColors.dark,
            TRGeneratedColors.light,
            false,
          ),
        ];

    for (final (data, tokens, inverted, isLight) in themes) {
      final scheme = data.colorScheme;

      expect(scheme.outline, tokens.controlBorder);
      expect(scheme.outlineVariant, tokens.border);
      expect(scheme.onSurfaceVariant, tokens.textMuted);
      expect(scheme.scrim, tokens.scrim);
      expect(scheme.surfaceTint, Colors.transparent);
      expect(scheme.inverseSurface, tokens.surfaceInverse);
      expect(scheme.onInverseSurface, tokens.textInverse);
      expect(scheme.inversePrimary, inverted.primaryForeground);
      expect(scheme.surfaceContainerLowest, tokens.surface);
      expect(scheme.surfaceContainerLow, tokens.surface);
      expect(scheme.surfaceContainer, tokens.surfaceMuted);
      expect(scheme.surfaceContainerHigh, tokens.surfaceMuted);
      expect(scheme.surfaceContainerHighest, tokens.surfaceMuted);
      expect(scheme.surfaceDim, isLight ? tokens.surfaceMuted : tokens.surface);
      expect(
        scheme.surfaceBright,
        isLight ? tokens.surface : tokens.surfaceMuted,
      );
      expect(scheme.primaryContainer, tokens.surfaceSelected);
      expect(scheme.onPrimaryContainer, tokens.primaryForeground);
      expect(scheme.secondaryContainer, tokens.surfaceMuted);
      expect(scheme.onSecondaryContainer, tokens.text);
      expect(scheme.errorContainer, tokens.dangerSurface);
      expect(scheme.onErrorContainer, tokens.dangerForeground);
      expect(data.canvasColor, tokens.surface);
      expect(data.scaffoldBackgroundColor, tokens.surface);
      expect(data.dividerColor, tokens.border);

      // Flutter resolves an unset boundary role to `onBackground`, which in
      // turn resolves to `onSurface`. That fallback paints dividers and muted
      // metadata in the full-contrast text token, so pin the roles that would
      // otherwise collapse onto a foreground.
      expect(scheme.outline, isNot(scheme.onSurface));
      expect(scheme.outlineVariant, isNot(scheme.onSurface));
      expect(scheme.onSurfaceVariant, isNot(scheme.onSurface));
      expect(scheme.surfaceContainerHighest, isNot(scheme.surface));
    }
  });

  testWidgets('a scaffold paints the theme surface', (tester) async {
    for (final (theme, tokens) in <(ThemeData, TRGeneratedColorTheme)>[
      (TinyrackTheme.light(), TRGeneratedColors.light),
      (TinyrackTheme.dark(), TRGeneratedColors.dark),
    ]) {
      await tester.pumpWidget(
        MaterialApp(theme: theme, home: const Scaffold()),
      );
      await tester.pumpAndSettle();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      final material = tester.widget<Material>(
        find.descendant(
          of: find.byType(Scaffold),
          matching: find.byType(Material),
        ),
      );

      expect(scaffold.backgroundColor, isNull);
      expect(material.color, tokens.surface);
    }
  });

  testWidgets('a Material divider resolves to the border token', (
    tester,
  ) async {
    for (final (theme, tokens) in <(ThemeData, TRGeneratedColorTheme)>[
      (TinyrackTheme.light(), TRGeneratedColors.light),
      (TinyrackTheme.dark(), TRGeneratedColors.dark),
    ]) {
      late BuildContext dividerContext;
      // `MaterialApp.theme` animates between themes, so the second iteration
      // would read a value interpolated from the first. Install the theme
      // directly instead.
      await tester.pumpWidget(
        MaterialApp(
          home: Theme(
            data: theme,
            child: Builder(
              builder: (context) {
                dividerContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      expect(Divider.createBorderSide(dividerContext).color, tokens.border);
    }
  });

  test('every Material text role resolves to a Tinyrack typography style', () {
    for (final theme in <ThemeData>[
      TinyrackTheme.light(),
      TinyrackTheme.dark(),
    ]) {
      final text = theme.textTheme;
      final roles = <String, TextStyle?>{
        'displayLarge': text.displayLarge,
        'displayMedium': text.displayMedium,
        'displaySmall': text.displaySmall,
        'headlineLarge': text.headlineLarge,
        'headlineMedium': text.headlineMedium,
        'headlineSmall': text.headlineSmall,
        'titleLarge': text.titleLarge,
        'titleMedium': text.titleMedium,
        'titleSmall': text.titleSmall,
        'bodyLarge': text.bodyLarge,
        'bodyMedium': text.bodyMedium,
        'bodySmall': text.bodySmall,
        'labelLarge': text.labelLarge,
        'labelMedium': text.labelMedium,
        'labelSmall': text.labelSmall,
      };

      // An unset role leaves the metrics null, so text sized by it falls back
      // to whatever the ambient default happens to be rather than a token.
      for (final MapEntry(key: role, value: style) in roles.entries) {
        expect(style, isNotNull, reason: '$role is unset');
        expect(
          style!.fontFamily,
          TRGeneratedFontFamilies.body,
          reason: '$role does not use the token family',
        );
        expect(style.fontSize, isNotNull, reason: '$role has no size');
        expect(style.height, isNotNull, reason: '$role has no line height');
        expect(style.fontWeight, isNotNull, reason: '$role has no weight');
      }

      // The Material scale must not invert where Tinyrack collapses roles onto
      // a shared style.
      double size(TextStyle? style) => style!.fontSize!;
      expect(
        size(text.titleLarge),
        lessThanOrEqualTo(size(text.headlineSmall)),
      );
      expect(
        size(text.headlineSmall),
        lessThanOrEqualTo(size(text.headlineMedium)),
      );
      expect(
        size(text.headlineMedium),
        lessThanOrEqualTo(size(text.headlineLarge)),
      );
      expect(
        size(text.headlineLarge),
        lessThanOrEqualTo(size(text.displaySmall)),
      );
    }
  });

  test('icons are sized and colored from tokens', () {
    for (final (theme, tokens) in <(ThemeData, TRGeneratedColorTheme)>[
      (TinyrackTheme.light(), TRGeneratedColors.light),
      (TinyrackTheme.dark(), TRGeneratedColors.dark),
    ]) {
      // An unset icon theme leaves Material's 24px default, which is not a
      // Tinyrack measurement, so every bare Icon renders off the scale.
      expect(theme.iconTheme.size, TRControlMetrics.iconSizeOf(TRUiSize.md));
      expect(theme.iconTheme.color, tokens.text);
    }
  });

  test('text selection is themed from tokens', () {
    for (final (theme, tokens) in <(ThemeData, TRGeneratedColorTheme)>[
      (TinyrackTheme.light(), TRGeneratedColors.light),
      (TinyrackTheme.dark(), TRGeneratedColors.dark),
    ]) {
      final selection = theme.textSelectionTheme;

      expect(selection.cursorColor, tokens.text);
      expect(selection.selectionHandleColor, tokens.focus);
      expect(selection.selectionColor, tokens.textSelection);
      double contrast(Color a, Color b) {
        final x = a.computeLuminance() + .05;
        final y = b.computeLuminance() + .05;
        return x > y ? x / y : y / x;
      }

      for (final surface in [
        tokens.surface,
        tokens.surfaceMuted,
        tokens.surfaceHover,
        tokens.surfaceEditing,
        tokens.surfaceSelected,
      ]) {
        expect(
          contrast(tokens.textSelection, surface),
          greaterThanOrEqualTo(2.4),
        );
      }
      expect(
        contrast(tokens.textSelection, tokens.text),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  testWidgets('button reports loading semantics and prevents activation', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: TRButton(
            loading: true,
            loadingLabel: 'Deploying',
            onPressed: () => presses += 1,
            child: const Text('Deploy'),
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Deploying'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    final enabledBackground = button.style?.backgroundColor?.resolve({});
    final disabledBackground = button.style?.backgroundColor?.resolve({
      WidgetState.disabled,
    });
    expect(disabledBackground, enabledBackground);
    expect(find.byType(TRSpinner), findsOneWidget);
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.descendant(
              of: find.byType(TRButton),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity,
      0.5,
    );
    await tester.tap(find.byType(TRButton));
    expect(presses, 0);
  });

  testWidgets('disabled outline and ghost buttons keep transparent fills', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: const Scaffold(
          body: Column(
            children: [
              TRButton(
                appearance: TRAppearance.outline,
                onPressed: null,
                child: Text('Outline'),
              ),
              TRButton(
                appearance: TRAppearance.ghost,
                onPressed: null,
                child: Text('Ghost'),
              ),
            ],
          ),
        ),
      ),
    );

    for (final button in [
      tester.widget<OutlinedButton>(find.byType(OutlinedButton)),
      tester.widget<TextButton>(find.byType(TextButton)),
    ]) {
      expect(
        button.style?.backgroundColor?.resolve({WidgetState.disabled})?.a,
        0,
      );
    }
  });

  testWidgets('neutral outline and ghost buttons use muted foreground', (
    tester,
  ) async {
    final theme = TinyrackTheme.dark();
    final textMuted = theme.extension<TinyrackThemeData>()!.textMuted;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Column(
            children: [
              TRButton(
                appearance: TRAppearance.outline,
                onPressed: () {},
                child: const Text('Outline'),
              ),
              TRButton(
                appearance: TRAppearance.ghost,
                onPressed: () {},
                child: const Text('Ghost'),
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      tester
          .widget<OutlinedButton>(find.byType(OutlinedButton))
          .style
          ?.foregroundColor
          ?.resolve({}),
      textMuted,
    );
    expect(
      tester
          .widget<TextButton>(find.byType(TextButton))
          .style
          ?.foregroundColor
          ?.resolve({}),
      textMuted,
    );
  });

  testWidgets(
    'solid and outline intents use distinct fill and foreground roles',
    (tester) async {
      for (final (theme, generated) in <(ThemeData, TRGeneratedColorTheme)>[
        (TinyrackTheme.light(), TRGeneratedColors.light),
        (TinyrackTheme.dark(), TRGeneratedColors.dark),
      ]) {
        final colors = theme.extension<TinyrackThemeData>()!;
        final roles = <(TRIntent, Color, Color)>[
          (TRIntent.primary, generated.primary, generated.onPrimary),
          (TRIntent.info, generated.info, generated.onInfo),
          (TRIntent.success, generated.success, generated.onSuccess),
          (TRIntent.warning, generated.warning, generated.onWarning),
          (TRIntent.danger, generated.danger, generated.onDanger),
        ];

        for (final (intent, fill, onColor) in roles) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: Row(
                  children: [
                    TRButton(
                      key: const ValueKey('solid'),
                      intent: intent,
                      onPressed: () {},
                      child: const Text('Solid'),
                    ),
                    TRButton(
                      key: const ValueKey('outline'),
                      appearance: TRAppearance.outline,
                      intent: intent,
                      onPressed: () {},
                      child: const Text('Outline'),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final solidFrame = tester
              .widgetList<AnimatedContainer>(
                find.descendant(
                  of: find.byKey(const ValueKey('solid')),
                  matching: find.byType(AnimatedContainer),
                ),
              )
              .singleWhere((container) => container.decoration != null);
          final solid = tester.widget<FilledButton>(
            find.descendant(
              of: find.byKey(const ValueKey('solid')),
              matching: find.byType(FilledButton),
            ),
          );
          final outline = tester.widget<OutlinedButton>(
            find.descendant(
              of: find.byKey(const ValueKey('outline')),
              matching: find.byType(OutlinedButton),
            ),
          );

          expect((solidFrame.decoration! as BoxDecoration).color, fill);
          expect(solid.style?.foregroundColor?.resolve({}), onColor);
          expect(solid.style?.side?.resolve({})?.color, Colors.transparent);
          expect(outline.style?.foregroundColor?.resolve({}), switch (intent) {
            TRIntent.success => generated.actionSuccessText,
            TRIntent.danger => generated.actionDangerText,
            _ => colors.foregroundFor(intent),
          });
        }
      }
    },
  );

  testWidgets('button activates Space on key release', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    var presses = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: TRButton(
            focusNode: focusNode,
            onPressed: () => presses += 1,
            child: const Text('Deploy'),
          ),
        ),
      ),
    );

    focusNode.requestFocus();
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(presses, 0);
    final interactionTransforms = tester.widgetList<Transform>(
      find.descendant(
        of: find.byType(TRButton),
        matching: find.byType(Transform),
      ),
    );
    expect(
      interactionTransforms.any((widget) => widget.transform.storage[13] == 1),
      isTrue,
    );

    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(presses, 1);
  });

  testWidgets('text field preserves editing callbacks', (tester) async {
    final controller = TextEditingController(text: 'Rack alpha');
    addTearDown(controller.dispose);
    var value = '';
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: TRTextField(
            controller: controller,
            label: 'Name',
            onChanged: (next) => value = next,
          ),
        ),
      ),
    );

    expect(find.text('Rack alpha'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Rack beta');
    expect(value, 'Rack beta');
  });

  testWidgets('text field forwards secure and multiline editing contracts', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: const Scaffold(
          body: Column(
            children: [
              TRTextField(obscureText: true),
              TRTextField(minLines: 3, maxLines: 8),
            ],
          ),
        ),
      ),
    );

    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.first.obscureText, isTrue);
    expect(fields.last.minLines, 3);
    expect(fields.last.maxLines, 8);
  });

  testWidgets('text field participates in form validation, save, and reset', (
    tester,
  ) async {
    final formKey = GlobalKey<FormState>();
    String? savedValue;
    var resets = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: Form(
            key: formKey,
            child: TRTextField(
              autovalidateMode: AutovalidateMode.disabled,
              initialValue: 'Rack alpha',
              onReset: () => resets += 1,
              onSaved: (value) => savedValue = value,
              restorationId: 'rack-name',
              validator: (value) =>
                  value == null || value.isEmpty ? 'Name is required' : null,
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '');
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Name is required'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Rack beta');
    expect(formKey.currentState!.validate(), isTrue);
    formKey.currentState!.save();
    expect(savedValue, 'Rack beta');

    formKey.currentState!.reset();
    await tester.pump();
    expect(resets, 1);
    expect(find.text('Rack alpha'), findsOneWidget);
  });

  test('text field rejects controller and initial value together', () {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    expect(
      () => TRTextField(controller: controller, initialValue: 'Rack alpha'),
      throwsAssertionError,
    );
  });

  testWidgets('text field appearances keep or drop the resting frame', (
    tester,
  ) async {
    Future<AnimatedContainer> frame(TRFieldAppearance appearance) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(body: TRTextField(appearance: appearance)),
        ),
      );
      await tester.pumpAndSettle();
      return tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(TRTextField),
          matching: find.byType(AnimatedContainer),
        ),
      );
    }

    final colors = TinyrackTheme.light().extension<TinyrackThemeData>()!;

    final solid = await frame(TRFieldAppearance.solid);
    expect((solid.decoration! as BoxDecoration).color, colors.surface);
    final solidBorder =
        (solid.foregroundDecoration! as BoxDecoration).border!.top;
    expect(solidBorder.color, TRGeneratedColors.light.controlBorder);

    // Ghost stops painting the resting frame but keeps the border box at the
    // same width, so switching appearance never moves the field's metrics.
    final ghost = await frame(TRFieldAppearance.ghost);
    expect((ghost.decoration! as BoxDecoration).color, Colors.transparent);
    final ghostBorder =
        (ghost.foregroundDecoration! as BoxDecoration).border!.top;
    expect(ghostBorder.color, Colors.transparent);
    expect(ghostBorder.width, solidBorder.width);
  });

  testWidgets('textarea appearances keep or drop the resting frame', (
    tester,
  ) async {
    Future<AnimatedContainer> frame(TRFieldAppearance appearance) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(body: TRTextarea(appearance: appearance)),
        ),
      );
      await tester.pumpAndSettle();
      return tester.widget<AnimatedContainer>(
        find.descendant(
          of: find.byType(TRTextarea),
          matching: find.byType(AnimatedContainer),
        ),
      );
    }

    final solid = await frame(TRFieldAppearance.solid);
    final solidBorder =
        (solid.foregroundDecoration! as BoxDecoration).border!.top;
    expect(solidBorder.color, isNot(Colors.transparent));

    final ghost = await frame(TRFieldAppearance.ghost);
    final ghostDecoration = ghost.decoration! as BoxDecoration;
    expect(ghostDecoration.color, Colors.transparent);
    final ghostBorder =
        (ghost.foregroundDecoration! as BoxDecoration).border!.top;
    expect(ghostBorder.color, Colors.transparent);
    expect(ghostBorder.width, solidBorder.width);
  });

  testWidgets('dark solid fields strengthen their border on hover', (
    tester,
  ) async {
    Future<Color> hoveredBorder(Widget field, Finder finder) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.dark(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: 240, child: field),
            ),
          ),
        ),
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(finder));
      await tester.pumpAndSettle();

      final frame = tester.widget<AnimatedContainer>(
        find.descendant(of: finder, matching: find.byType(AnimatedContainer)),
      );
      final decoration =
          (frame.foregroundDecoration ?? frame.decoration)! as BoxDecoration;
      final color = decoration.border!.top.color;
      await mouse.removePointer();
      return color;
    }

    expect(
      await hoveredBorder(const TRTextField(), find.byType(TRTextField)),
      TRGeneratedColors.dark.borderStrong,
    );
    expect(
      await hoveredBorder(const TRTextarea(), find.byType(TRTextarea)),
      TRGeneratedColors.dark.borderStrong,
    );
  });

  testWidgets('a focused card reflects the focus of the group it hosts', (
    tester,
  ) async {
    Future<List<BoxDecoration>> decorations({required bool focused}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: TRCard(
              focused: focused,
              child: const TRTextField(appearance: TRFieldAppearance.ghost),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(TRCard),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((box) => box.decoration as BoxDecoration)
          .toList();
    }

    final theme = TinyrackTheme.light().extension<TinyrackThemeData>()!;

    // The resting card keeps its own border and paints no focus ring. A ghost
    // field still reserves its border box, so the frame it does not paint has
    // to be transparent rather than absent.
    final resting = await decorations(focused: false);
    expect(resting.first.border!.top.color, theme.border);
    expect(resting.first.border!.top.width, 1);
    expect(
      resting.skip(1).map((box) => box.border?.top.color ?? Colors.transparent),
      everyElement(Colors.transparent),
    );

    // The focused card paints the wider focus ring over that border, and it is
    // the only focus emphasis in the group: the unfocused ghost field inside
    // reserves a border box but leaves it transparent.
    final active = await decorations(focused: true);
    final rings = active
        .map((box) => box.border?.top)
        .nonNulls
        .where((side) => side.color == theme.focus)
        .toList();
    expect(rings, hasLength(1));
    expect(rings.single.width, greaterThan(1));
  });

  testWidgets('a focused card keeps its outer size', (tester) async {
    Future<Size> size({required bool focused}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: Center(
              child: TRCard(focused: focused, child: const SizedBox.square()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return tester.getSize(find.byType(TRCard));
    }

    // The wider focus border must not reflow the content it frames.
    expect(await size(focused: true), await size(focused: false));
  });

  testWidgets('plain text inputs delegate focus visibility to their host', (
    tester,
  ) async {
    final fieldFocus = FocusNode();
    final areaFocus = FocusNode();
    addTearDown(fieldFocus.dispose);
    addTearDown(areaFocus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              TRTextField(
                focusNode: fieldFocus,
                appearance: TRFieldAppearance.ghost,
              ),
              TRTextarea(
                focusNode: areaFocus,
                appearance: TRFieldAppearance.ghost,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField).first);
    await tester.pumpAndSettle();
    expect(fieldFocus.hasFocus, isTrue);
    expect(areaFocus.hasFocus, isFalse);

    await tester.tap(find.byType(TextField).last);
    await tester.pumpAndSettle();
    expect(areaFocus.hasFocus, isTrue);
    expect(fieldFocus.hasFocus, isFalse);
  });

  testWidgets('plain text inputs preserve disabled and read-only states', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: const Scaffold(
          body: Column(
            children: [
              TRTextField(enabled: false, appearance: TRFieldAppearance.ghost),
              TRTextarea(readOnly: true, appearance: TRFieldAppearance.ghost),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.first.enabled, isFalse);
    expect(fields.last.readOnly, isTrue);
    expect(
      tester
          .widget<AnimatedOpacity>(
            find.descendant(
              of: find.byType(TRTextField),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity,
      TRGeneratedOpacity.disabled,
    );
  });

  testWidgets('alert announces non-neutral status', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.dark(),
        home: const Scaffold(
          body: TRAlert(
            variant: TRStatusVariant.success,
            title: Text('Saved'),
            description: Text('The rack was updated.'),
          ),
        ),
      ),
    );

    final semantics = tester.getSemantics(find.byType(TRAlert));
    expect(semantics.flagsCollection.isLiveRegion, isTrue);
  });

  testWidgets('status components expose only the React status variants', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: const Scaffold(
          body: Column(
            children: [
              TRAlert(title: Text('Saved'), variant: TRStatusVariant.success),
              TRBadge(
                variant: TRStatusVariant.warning,
                child: Text('Attention'),
              ),
            ],
          ),
        ),
      ),
    );

    expect(TRStatusVariant.values.map((value) => value.name), [
      'neutral',
      'info',
      'success',
      'warning',
      'danger',
    ]);
    expect(find.byType(TRAlert), findsOneWidget);
    expect(find.byType(TRBadge), findsOneWidget);
  });

  testWidgets('card, spinner, icon button, and text expose shared variants', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              const TRCard(
                padding: TRCardPadding.lg,
                variant: TRCardVariant.elevated,
                child: TRCardHeader(
                  children: [
                    TRCardTitle(child: Text('Rack alpha')),
                    TRCardDescription(child: Text('Healthy')),
                  ],
                ),
              ),
              const TRSpinner(variant: TRSpinnerVariant.primary),
              TRIconButton(
                appearance: TRAppearance.outline,
                icon: const Icon(Icons.add),
                label: 'Add rack',
                loading: true,
                onPressed: () {},
              ),
              const TRText(
                'Rack status',
                align: TRTextAlign.center,
                color: TRTextColor.muted,
                truncate: true,
                variant: TRTextVariant.headingMd,
                weight: TRTextWeight.strong,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Add rack'), findsWidgets);
    expect(find.byType(TRSpinner), findsNWidgets(2));
    final text = tester.widget<Text>(find.text('Rack status'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expect(text.textAlign, TextAlign.center);
  });

  testWidgets('icon button accepts an externally owned focus node', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: TRIconButton(
            focusNode: focusNode,
            icon: const Icon(Icons.info_outline),
            label: 'Usage details',
            onPressed: () {},
          ),
        ),
      ),
    );

    focusNode.requestFocus();
    await tester.pump();

    expect(focusNode.hasFocus, isTrue);
  });

  testWidgets('horizontal separator spans the container width', (tester) async {
    await tester.pumpWidget(_wrapNarrow(const TRSeparator()));
    final size = tester.getSize(find.byType(TRSeparator));
    expect(size.width, 240);
    expect(size.height, 1);
  });

  testWidgets('separator variants preserve default and muted border colors', (
    tester,
  ) async {
    for (final theme in <ThemeData>[
      TinyrackTheme.light(),
      TinyrackTheme.dark(),
    ]) {
      Future<Color> separatorColor(TRSeparatorVariant variant) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            darkTheme: TinyrackTheme.dark(),
            themeMode: theme.brightness == Brightness.light
                ? ThemeMode.light
                : ThemeMode.dark,
            home: Scaffold(body: TRSeparator(variant: variant)),
          ),
        );
        await tester.pumpAndSettle();
        return tester
            .widget<ColoredBox>(
              find.descendant(
                of: find.byType(TRSeparator),
                matching: find.byType(ColoredBox),
              ),
            )
            .color;
      }

      final generated = theme.brightness == Brightness.light
          ? TRGeneratedColors.light
          : TRGeneratedColors.dark;
      expect(
        await separatorColor(TRSeparatorVariant.defaultVariant),
        generated.controlBorder,
      );
      expect(
        await separatorColor(TRSeparatorVariant.muted),
        theme.extension<TinyrackThemeData>()!.border,
      );
    }
  });

  testWidgets('vertical separator spans the given min length', (tester) async {
    await tester.pumpWidget(
      _wrapNarrow(
        const IntrinsicHeight(
          child: TRSeparator(
            orientation: TRSeparatorOrientation.vertical,
            minLength: 32,
          ),
        ),
      ),
    );
    final size = tester.getSize(find.byType(TRSeparator));
    expect(size.width, 1);
    expect(size.height, greaterThanOrEqualTo(32));
  });

  testWidgets('skeleton text shape fills the container width by default', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapNarrow(const TRSkeleton()));
    final size = tester.getSize(find.byType(TRSkeleton));
    expect(size.width, 240);
    expect(size.height, 16);
  });

  testWidgets('skeleton rectangle shape uses the measure-xs block height', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapNarrow(const TRSkeleton(shape: TRSkeletonShape.rectangle)),
    );
    final size = tester.getSize(find.byType(TRSkeleton));
    expect(size.width, 240);
    expect(size.height, 64);
  });

  testWidgets(
    'skeleton circle shape is square and ignores the width override',
    (tester) async {
      await tester.pumpWidget(
        _wrapNarrow(
          const TRSkeleton(shape: TRSkeletonShape.circle, width: 200),
        ),
      );
      final size = tester.getSize(find.byType(TRSkeleton));
      expect(size.width, size.height);
      expect(size.width, 48);
    },
  );

  testWidgets(
    'skeleton explicit width overrides the default fill for non-circle shapes',
    (tester) async {
      await tester.pumpWidget(_wrapNarrow(const TRSkeleton(width: 80)));
      final size = tester.getSize(find.byType(TRSkeleton));
      expect(size.width, 80);
    },
  );

  testWidgets('skeleton stops animating when animate is false', (tester) async {
    await tester.pumpWidget(_wrapNarrow(const TRSkeleton(animate: false)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(TRSkeleton), findsOneWidget);
  });

  testWidgets('skeleton honors reduced motion and keeps a stable frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapNarrow(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: TRSkeleton(),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(
      find.descendant(
        of: find.byType(TRSkeleton),
        matching: find.byType(CustomPaint),
      ),
      findsOneWidget,
    );
  });

  testWidgets('link invokes onTap when enabled', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrapNarrow(
        TRLink(onTap: () => tapped = true, child: const Text('Docs')),
      ),
    );
    await tester.tap(find.text('Docs'));
    expect(tapped, isTrue);
  });

  testWidgets('link does not invoke onTap when disabled', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrapNarrow(
        TRLink(
          disabled: true,
          onTap: () => tapped = true,
          child: const Text('Docs'),
        ),
      ),
    );
    await tester.tap(find.text('Docs'));
    expect(tapped, isFalse);
  });

  testWidgets('link raises opacity toward the hover token on pointer enter', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapNarrow(TRLink(onTap: () {}, child: const Text('Docs'))),
    );
    final restingOpacity = tester
        .widget<AnimatedOpacity>(find.byType(AnimatedOpacity))
        .opacity;
    expect(restingOpacity, 1.0);

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(gesture.removePointer);
    await gesture.addPointer(location: Offset.zero);
    await tester.pump();
    await gesture.moveTo(tester.getCenter(find.byType(TRLink)));
    await tester.pump();

    final hoveredOpacity = tester
        .widget<AnimatedOpacity>(find.byType(AnimatedOpacity))
        .opacity;
    expect(hoveredOpacity, lessThan(restingOpacity));
  });

  testWidgets('link activates on Enter but not Space while focused', (
    tester,
  ) async {
    var activations = 0;
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      _wrapNarrow(
        TRLink(
          focusNode: focusNode,
          onTap: () => activations += 1,
          child: const Text('Docs'),
        ),
      ),
    );
    focusNode.requestFocus();
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(activations, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(activations, 1);
  });

  testWidgets('link does not activate on Enter while disabled', (tester) async {
    var activations = 0;
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      _wrapNarrow(
        TRLink(
          disabled: true,
          focusNode: focusNode,
          onTap: () => activations += 1,
          child: const Text('Docs'),
        ),
      ),
    );
    focusNode.requestFocus();
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(activations, 0);
  });

  testWidgets('link focus ring does not change the link footprint', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      _wrapNarrow(
        TRLink(focusNode: focusNode, onTap: () {}, child: const Text('Docs')),
      ),
    );
    final unfocusedSize = tester.getSize(find.byType(TRLink));

    focusNode.requestFocus();
    await tester.pump();
    final focusedSize = tester.getSize(find.byType(TRLink));

    expect(focusedSize, unfocusedSize);
  });

  testWidgets('steps renders a numbered marker per item', (tester) async {
    await tester.pumpWidget(
      _wrapNarrow(
        TRStepsRoot(
          children: [
            TRStepsItem(child: const Text('Create account')),
            TRStepsItem(child: const Text('Verify email')),
          ],
        ),
      ),
    );
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Verify email'), findsOneWidget);
  });

  testWidgets('breadcrumbs renders a link per item except the current page', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrapNarrow(
        TRBreadcrumbs(
          items: [
            TRBreadcrumbsItem(label: 'Home', onTap: () => tapped = true),
            const TRBreadcrumbsItem(label: 'Components'),
            const TRBreadcrumbsItem(label: 'Breadcrumbs'),
          ],
        ),
      ),
    );
    expect(find.byType(TRLink), findsNWidgets(1));
    expect(find.text('/'), findsNWidgets(2));
    await tester.tap(find.text('Home'));
    expect(tapped, isTrue);
  });

  testWidgets('breadcrumbs renders nothing for an empty item list', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapNarrow(const TRBreadcrumbs(items: [])));
    expect(find.byType(TRBreadcrumbs), findsOneWidget);
    expect(find.byType(TRLink), findsNothing);
  });

  testWidgets('toggle flips pressed state on tap and reports the change', (
    tester,
  ) async {
    var pressed = false;
    await tester.pumpWidget(
      _wrapNarrow(
        TRToggle(
          onPressedChange: (next) => pressed = next,
          child: const Text('Bold'),
        ),
      ),
    );
    await tester.tap(find.text('Bold'));
    await tester.pump();
    expect(pressed, isTrue);
  });

  testWidgets('toggle does not flip when disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _wrapNarrow(
        TRToggle(
          disabled: true,
          onPressedChange: (_) => calls += 1,
          child: const Text('Bold'),
        ),
      ),
    );
    await tester.tap(find.text('Bold'));
    await tester.pump();
    expect(calls, 0);
  });

  testWidgets('toggle activates on Enter and Space while focused', (
    tester,
  ) async {
    var activations = 0;
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      _wrapNarrow(
        TRToggle(
          focusNode: focusNode,
          onPressedChange: (_) => activations += 1,
          child: const Text('Bold'),
        ),
      ),
    );
    focusNode.requestFocus();
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(activations, 1);

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(activations, 2);
  });

  testWidgets('toggle group enforces single selection by default', (
    tester,
  ) async {
    List<String>? lastValue;
    await tester.pumpWidget(
      _wrapNarrow(
        TRToggleGroup(
          defaultValue: const ['start'],
          onValueChange: (value) => lastValue = value,
          children: const [
            TRToggle(value: 'start', child: Text('Start')),
            TRToggle(value: 'end', child: Text('End')),
          ],
        ),
        width: 400,
      ),
    );

    await tester.tap(find.text('End'));
    await tester.pump();
    expect(lastValue, ['end']);

    await tester.tap(find.text('End'));
    await tester.pump();
    expect(lastValue, <String>[]);
  });

  testWidgets('toggle group accumulates multiple values when multiple', (
    tester,
  ) async {
    List<String>? lastValue;
    await tester.pumpWidget(
      _wrapNarrow(
        TRToggleGroup(
          defaultValue: const ['bold'],
          multiple: true,
          onValueChange: (value) => lastValue = value,
          children: const [
            TRToggle(value: 'bold', child: Text('Bold')),
            TRToggle(value: 'italic', child: Text('Italic')),
          ],
        ),
        width: 400,
      ),
    );

    await tester.tap(find.text('Italic'));
    await tester.pump();
    expect(lastValue, unorderedEquals(['bold', 'italic']));
  });

  testWidgets('toggle group moves focus with arrow keys and skips disabled', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapNarrow(
        const TRToggleGroup(
          defaultValue: ['start'],
          children: [
            TRToggle(value: 'start', child: Text('Start')),
            TRToggle(disabled: true, value: 'center', child: Text('Center')),
            TRToggle(value: 'end', child: Text('End')),
          ],
        ),
        width: 400,
      ),
    );
    FocusNode nodeFor(String label) =>
        Focus.of(tester.element(find.text(label)));

    nodeFor('Start').requestFocus();
    await tester.pump();
    expect(nodeFor('Start').hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(nodeFor('End').hasFocus, isTrue);

    // Focus loops past the last item by default.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(nodeFor('Start').hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pump();
    expect(nodeFor('End').hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pump();
    expect(nodeFor('Start').hasFocus, isTrue);
  });

  testWidgets('vertical toggle group stops at the ends without loopFocus', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapNarrow(
        const TRToggleGroup(
          defaultValue: ['top'],
          loopFocus: false,
          orientation: Axis.vertical,
          children: [
            TRToggle(value: 'top', child: Text('Top')),
            TRToggle(value: 'bottom', child: Text('Bottom')),
          ],
        ),
        width: 400,
      ),
    );
    FocusNode nodeFor(String label) =>
        Focus.of(tester.element(find.text(label)));

    nodeFor('Top').requestFocus();
    await tester.pump();

    // A horizontal arrow does not move focus in a vertical group.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(nodeFor('Top').hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(nodeFor('Bottom').hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(nodeFor('Bottom').hasFocus, isTrue);
  });

  testWidgets('grouped toggle keeps an explicit focus node', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      _wrapNarrow(
        TRToggleGroup(
          defaultValue: const ['start'],
          children: [
            TRToggle(
              focusNode: focusNode,
              value: 'start',
              child: const Text('Start'),
            ),
            const TRToggle(value: 'end', child: Text('End')),
          ],
        ),
        width: 400,
      ),
    );

    focusNode.requestFocus();
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
    expect(Focus.of(tester.element(find.text('End'))).hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
  });

  testWidgets('checkbox toggles checked state and reports the change', (
    tester,
  ) async {
    var checked = false;
    await tester.pumpWidget(
      _wrapNarrow(TRCheckbox(onCheckedChange: (next) => checked = next)),
    );
    await tester.tap(find.byType(TRCheckbox));
    await tester.pump();
    expect(checked, isTrue);
  });

  testWidgets('checkbox does not toggle when read-only', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _wrapNarrow(
        TRCheckbox(readOnly: true, onCheckedChange: (_) => calls += 1),
      ),
    );
    await tester.tap(find.byType(TRCheckbox));
    await tester.pump();
    expect(calls, 0);
  });

  testWidgets('checkbox renders an indeterminate glyph', (tester) async {
    await tester.pumpWidget(_wrapNarrow(const TRCheckbox(indeterminate: true)));
    expect(find.text('−'), findsOneWidget);
  });

  testWidgets('checkbox group accumulates checked values', (tester) async {
    List<String>? lastValue;
    await tester.pumpWidget(
      _wrapNarrow(
        TRCheckboxGroup(
          onValueChange: (value) => lastValue = value,
          children: const [
            TRCheckbox(value: 'terms'),
            TRCheckbox(value: 'newsletter'),
          ],
        ),
      ),
    );
    await tester.tap(find.byType(TRCheckbox).first);
    await tester.pump();
    expect(lastValue, ['terms']);
    await tester.tap(find.byType(TRCheckbox).last);
    await tester.pump();
    expect(lastValue, unorderedEquals(['terms', 'newsletter']));
  });

  testWidgets('radio group allows only one selected value at a time', (
    tester,
  ) async {
    String? lastValue;
    await tester.pumpWidget(
      _wrapNarrow(
        TRRadioGroup(
          defaultValue: 'start',
          onValueChange: (value) => lastValue = value,
          children: const [
            TRRadio(value: 'start'),
            TRRadio(value: 'end'),
          ],
        ),
      ),
    );
    await tester.tap(find.byType(TRRadio).last);
    await tester.pump();
    expect(lastValue, 'end');
  });

  testWidgets('radio group ignores taps while disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _wrapNarrow(
        TRRadioGroup(
          defaultValue: 'start',
          disabled: true,
          onValueChange: (_) => calls += 1,
          children: const [
            TRRadio(value: 'start'),
            TRRadio(value: 'end'),
          ],
        ),
      ),
    );
    await tester.tap(find.byType(TRRadio).last);
    await tester.pump();
    expect(calls, 0);
  });

  testWidgets('radio label is part of the tappable option', (tester) async {
    String? lastValue;
    await tester.pumpWidget(
      _wrapNarrow(
        TRRadioGroup(
          defaultValue: 'start',
          onValueChange: (value) => lastValue = value,
          children: const [
            TRRadio(value: 'start', label: Text('Start')),
            TRRadio(value: 'end', label: Text('End')),
          ],
        ),
      ),
    );

    await tester.tap(find.text('End'));
    await tester.pump();
    expect(lastValue, 'end');
  });

  testWidgets('radio glyph aligns with the first line of a compound label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapNarrow(
        const TRRadioGroup(
          value: 'compact',
          children: [
            TRRadio(
              value: 'compact',
              label: Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TRText('Compact', key: ValueKey('radio-title')),
                    TRText(
                      'Keeps status rows easy to scan.',
                      variant: TRTextVariant.caption,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final glyph = tester.getRect(
      find.descendant(
        of: find.byType(TRRadio),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final title = tester.getRect(find.byKey(const ValueKey('radio-title')));
    final firstLineHeight =
        TRTypography.body.fontSize! * TRTypography.body.height!;
    expect(
      glyph.center.dy,
      moreOrLessEquals(title.top + firstLineHeight / 2, epsilon: 0.5),
    );
  });

  testWidgets('radio can center its glyph on non-text compound content', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapNarrow(
        const TRRadioGroup(
          value: 'preview',
          children: [
            TRRadio(
              value: 'preview',
              labelAlignment: TRRadioLabelAlignment.center,
              label: SizedBox(
                key: ValueKey('radio-preview'),
                height: TRSpacing.fourExtraLarge,
              ),
            ),
          ],
        ),
      ),
    );

    final glyph = tester.getRect(
      find.descendant(
        of: find.byType(TRRadio),
        matching: find.byType(AnimatedContainer),
      ),
    );
    final preview = tester.getRect(find.byKey(const ValueKey('radio-preview')));
    expect(glyph.center.dy, moreOrLessEquals(preview.center.dy, epsilon: 0.5));
  });

  testWidgets(
    'radio group moves selection with arrow keys and skips disabled',
    (tester) async {
      String? lastValue;
      await tester.pumpWidget(
        _wrapNarrow(
          TRRadioGroup(
            defaultValue: 'start',
            onValueChange: (value) => lastValue = value,
            children: const [
              TRRadio(value: 'start'),
              TRRadio(disabled: true, value: 'center'),
              TRRadio(value: 'end'),
            ],
          ),
        ),
      );

      _radioFocusNode(tester, 0).requestFocus();
      await tester.pump();
      expect(_radioFocusNode(tester, 0).hasFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(_radioFocusNode(tester, 2).hasFocus, isTrue);
      expect(lastValue, 'end');

      // A vertical group answers the horizontal axis too, and focus wraps.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(_radioFocusNode(tester, 0).hasFocus, isTrue);
      expect(lastValue, 'start');

      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(_radioFocusNode(tester, 2).hasFocus, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(_radioFocusNode(tester, 0).hasFocus, isTrue);
    },
  );

  testWidgets('read-only radio group moves focus but keeps its value', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _wrapNarrow(
        TRRadioGroup(
          defaultValue: 'start',
          readOnly: true,
          onValueChange: (_) => calls += 1,
          children: const [
            TRRadio(value: 'start'),
            TRRadio(value: 'end'),
          ],
        ),
      ),
    );

    _radioFocusNode(tester, 0).requestFocus();
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(_radioFocusNode(tester, 1).hasFocus, isTrue);
    expect(calls, 0);
  });

  testWidgets('grouped radios share one tab stop on the selected option', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapNarrow(
        const TRRadioGroup(
          defaultValue: 'end',
          children: [
            TRRadio(value: 'start'),
            TRRadio(disabled: true, value: 'center'),
            TRRadio(value: 'end'),
          ],
        ),
      ),
    );

    expect(_radioFocus(tester, 0).skipTraversal, isTrue);
    expect(_radioFocus(tester, 1).skipTraversal, isTrue);
    expect(_radioFocus(tester, 1).canRequestFocus, isFalse);
    expect(_radioFocus(tester, 2).skipTraversal, isFalse);
  });

  testWidgets('grouped radio keeps an explicit focus node', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      _wrapNarrow(
        TRRadioGroup(
          defaultValue: 'start',
          children: [
            TRRadio(focusNode: focusNode, value: 'start'),
            const TRRadio(value: 'end'),
          ],
        ),
      ),
    );

    focusNode.requestFocus();
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
    expect(_radioFocusNode(tester, 1).hasFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
  });

  testWidgets('code renders text with the monospace font family', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapNarrow(const TRCode('rack.deploy()')));
    final text = tester.widget<Text>(find.text('rack.deploy()'));
    expect(text.style?.fontFamily, 'packages/tinyrack_ui/IBMPlexMono');
  });

  testWidgets('switch flips checked state on tap and reports the change', (
    tester,
  ) async {
    var checked = false;
    await tester.pumpWidget(
      _wrapNarrow(TRSwitch(onCheckedChange: (next) => checked = next)),
    );
    await tester.tap(find.byType(TRSwitch));
    await tester.pump();
    expect(checked, isTrue);
  });

  testWidgets('switch does not flip while read-only', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _wrapNarrow(TRSwitch(readOnly: true, onCheckedChange: (_) => calls += 1)),
    );
    await tester.tap(find.byType(TRSwitch));
    await tester.pump();
    expect(calls, 0);
  });

  testWidgets('switch names itself for assistive technology', (tester) async {
    await tester.pumpWidget(
      _wrapNarrow(const TRSwitch(semanticLabel: 'Automatic backups')),
    );
    expect(find.bySemanticsLabel('Automatic backups'), findsOneWidget);
  });

  testWidgets('switch activates on Space while focused', (tester) async {
    var activations = 0;
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      _wrapNarrow(
        TRSwitch(
          focusNode: focusNode,
          onCheckedChange: (_) => activations += 1,
        ),
      ),
    );
    focusNode.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(activations, 1);
  });

  testWidgets('collapsible expands and collapses its content on tap', (
    tester,
  ) async {
    var open = false;
    await tester.pumpWidget(
      _wrapNarrow(
        TRCollapsible(
          onOpenChange: (next) => open = next,
          trigger: const Text('Details'),
          content: const Text('Panel body'),
        ),
      ),
    );
    expect(find.text('Panel body'), findsNothing);

    await tester.tap(find.text('Details'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(open, isTrue);
    expect(find.text('Panel body'), findsOneWidget);

    await tester.tap(find.text('Details'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(open, isFalse);
    expect(find.text('Panel body'), findsNothing);
  });

  testWidgets(
    'collapsible content can resize while reduced motion is enabled',
    (tester) async {
      final itemCount = ValueNotifier<int>(1);
      addTearDown(itemCount.dispose);

      await tester.pumpWidget(
        _wrapNarrow(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: SizedBox(
              height: 240,
              child: ListView(
                children: <Widget>[
                  ValueListenableBuilder<int>(
                    valueListenable: itemCount,
                    builder: (context, count, child) => TRCollapsible(
                      defaultOpen: true,
                      trigger: const Text('Workspace'),
                      content: Column(
                        children: <Widget>[
                          for (var index = 0; index < count; index++)
                            Text('Worktree $index'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      itemCount.value = 2;
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Worktree 1'), findsOneWidget);
    },
  );

  testWidgets('collapsible attaches flush to an adjacent surface edge', (
    tester,
  ) async {
    BoxDecoration decorationOf(Finder finder) =>
        (tester.widget<DecoratedBox>(finder).decoration as BoxDecoration);
    Finder rootBox() => find
        .descendant(
          of: find.byType(TRCollapsible),
          matching: find.byType(DecoratedBox),
        )
        .first;

    await tester.pumpWidget(
      _wrapNarrow(
        const TRCollapsible(
          trigger: Text('Details'),
          content: Text('Panel body'),
        ),
      ),
    );
    final detached = decorationOf(rootBox());
    final detachedBorder = detached.border! as Border;
    expect(detachedBorder.bottom, isNot(BorderSide.none));
    expect(
      (detached.borderRadius! as BorderRadius).bottomLeft,
      isNot(Radius.zero),
    );

    await tester.pumpWidget(
      _wrapNarrow(
        const TRCollapsible(
          attachedEdge: TRCollapsibleAttachedEdge.bottom,
          trigger: Text('Details'),
          content: Text('Panel body'),
        ),
      ),
    );
    final bottomAttached = decorationOf(rootBox());
    final bottomBorder = bottomAttached.border! as Border;
    expect(bottomBorder.bottom, BorderSide.none);
    expect(bottomBorder.top, isNot(BorderSide.none));
    final bottomRadius = bottomAttached.borderRadius! as BorderRadius;
    expect(bottomRadius.bottomLeft, Radius.zero);
    expect(bottomRadius.bottomRight, Radius.zero);
    expect(bottomRadius.topLeft, isNot(Radius.zero));

    await tester.pumpWidget(
      _wrapNarrow(
        const TRCollapsible(
          attachedEdge: TRCollapsibleAttachedEdge.top,
          trigger: Text('Details'),
          content: Text('Panel body'),
        ),
      ),
    );
    final topAttached = decorationOf(rootBox());
    final topBorder = topAttached.border! as Border;
    expect(topBorder.top, BorderSide.none);
    expect(topBorder.bottom, isNot(BorderSide.none));
    final topRadius = topAttached.borderRadius! as BorderRadius;
    expect(topRadius.topLeft, Radius.zero);
    expect(topRadius.bottomLeft, isNot(Radius.zero));
  });

  testWidgets('collapsible does not toggle when disabled', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _wrapNarrow(
        TRCollapsible(
          disabled: true,
          onOpenChange: (_) => calls += 1,
          trigger: const Text('Details'),
          content: const Text('Panel body'),
        ),
      ),
    );
    await tester.tap(find.text('Details'));
    await tester.pump();
    expect(calls, 0);
  });

  testWidgets('textarea preserves editing callbacks and min line height', (
    tester,
  ) async {
    var value = '';
    await tester.pumpWidget(
      _wrapNarrow(TRTextarea(onChanged: (next) => value = next)),
    );
    await tester.enterText(find.byType(TextField), 'Rack notes');
    expect(value, 'Rack notes');

    final size = tester.getSize(find.byType(TRTextarea));
    expect(
      size.height,
      greaterThanOrEqualTo(TRGeneratedControlMetrics.mdHeight * 2),
    );
  });

  testWidgets('textarea does not accept input when read-only', (tester) async {
    final controller = TextEditingController(text: 'Existing');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _wrapNarrow(TRTextarea(controller: controller, readOnly: true)),
    );
    await tester.enterText(find.byType(TextField), 'Changed');
    expect(controller.text, 'Existing');
  });

  testWidgets('fieldset renders its legend above its children', (tester) async {
    await tester.pumpWidget(
      _wrapNarrow(
        const TRFieldset(
          legend: 'Contact',
          children: [Text('Email'), Text('Phone')],
        ),
      ),
    );
    expect(find.text('Contact'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Phone'), findsOneWidget);
  });

  testWidgets('field renders label, control, and error text', (tester) async {
    await tester.pumpWidget(
      _wrapNarrow(
        const TRField(
          control: TextField(),
          errorText: 'Name is required',
          label: 'Name',
        ),
      ),
    );
    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Name is required'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('tabs switches the visible panel on tap', (tester) async {
    String? lastValue;
    await tester.pumpWidget(
      _wrapNarrow(
        TRTabs(
          defaultValue: 'overview',
          onValueChange: (value) => lastValue = value,
          panelBuilder: (value) => Text('Panel: $value'),
          tabs: const [
            TRTabsTab(value: 'overview', label: 'Overview'),
            TRTabsTab(value: 'settings', label: 'Settings'),
          ],
        ),
        width: 400,
      ),
    );
    expect(find.text('Panel: overview'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(lastValue, 'settings');
    expect(find.text('Panel: settings'), findsOneWidget);
  });

  testWidgets('accordion enforces single open item by default', (tester) async {
    List<String>? lastValue;
    await tester.pumpWidget(
      _wrapNarrow(
        TRAccordion(
          defaultValue: const ['install'],
          onValueChange: (value) => lastValue = value,
          items: const [
            TRAccordionItem(
              value: 'install',
              trigger: Text('Install'),
              content: Text('Run the installer.'),
            ),
            TRAccordionItem(
              value: 'configure',
              trigger: Text('Configure'),
              content: Text('Edit the config file.'),
            ),
          ],
        ),
      ),
    );
    expect(find.text('Run the installer.'), findsOneWidget);
    expect(find.text('Edit the config file.'), findsNothing);

    await tester.tap(find.text('Configure'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(lastValue, ['configure']);
    expect(find.text('Edit the config file.'), findsOneWidget);
    expect(find.text('Run the installer.'), findsNothing);
  });

  testWidgets('accordion accumulates open items when multiple', (tester) async {
    List<String>? lastValue;
    await tester.pumpWidget(
      _wrapNarrow(
        TRAccordion(
          defaultValue: const ['install'],
          multiple: true,
          onValueChange: (value) => lastValue = value,
          items: const [
            TRAccordionItem(
              value: 'install',
              trigger: Text('Install'),
              content: Text('Run the installer.'),
            ),
            TRAccordionItem(
              value: 'configure',
              trigger: Text('Configure'),
              content: Text('Edit the config file.'),
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('Configure'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(lastValue, unorderedEquals(['install', 'configure']));
    expect(find.text('Run the installer.'), findsOneWidget);
    expect(find.text('Edit the config file.'), findsOneWidget);
  });

  testWidgets('accordion does not activate a disabled item', (tester) async {
    final reported = <List<String>>[];
    await tester.pumpWidget(
      _wrapNarrow(
        TRAccordion(
          onValueChange: reported.add,
          items: const [
            TRAccordionItem(
              value: 'install',
              trigger: Text('Install'),
              content: Text('Run the installer.'),
            ),
            TRAccordionItem(
              value: 'configure',
              disabled: true,
              trigger: Text('Configure'),
              content: Text('Edit the config file.'),
            ),
          ],
        ),
      ),
    );

    await tester.tap(find.text('Configure'));
    await tester.pumpAndSettle();
    expect(reported, isEmpty);
    expect(find.text('Edit the config file.'), findsNothing);
  });

  testWidgets('progress reports its rounded percentage value', (tester) async {
    await tester.pumpWidget(_wrapNarrow(const TRProgress(value: 42)));
    final semantics = tester.getSemantics(find.byType(TRProgress));
    expect(semantics.value, '42%');
  });

  testWidgets('progress renders indeterminate when value is null', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapNarrow(const TRProgress()));
    expect(
      find.descendant(
        of: find.byType(TRProgress),
        matching: find.byType(CustomPaint),
      ),
      findsOneWidget,
    );
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(tester.getSemantics(find.byType(TRProgress)).value, isEmpty);
  });

  testWidgets('meter reports its rounded percentage value', (tester) async {
    await tester.pumpWidget(_wrapNarrow(const TRMeter(value: 30, max: 40)));
    final semantics = tester.getSemantics(find.byType(TRMeter));
    expect(semantics.value, '75%');
  });

  testWidgets('avatar renders fallback initials without an image', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapNarrow(const TRAvatar(fallback: 'AB')));
    expect(find.text('AB'), findsOneWidget);
  });

  testWidgets('avatar is square-sized to the md visual height', (tester) async {
    await tester.pumpWidget(
      _wrapNarrow(const TRAvatar(fallback: 'AB', uiSize: TRVisualSize.md)),
    );
    final size = tester.getSize(find.byType(TRAvatar));
    expect(size.width, TRGeneratedControlMetrics.mdHeight);
    expect(size.height, TRGeneratedControlMetrics.mdHeight);
  });

  testWidgets('code block renders its code as monospace text', (tester) async {
    await tester.pumpWidget(
      _wrapNarrow(const TRCodeBlock(code: 'tinyrack deploy --env prod')),
    );
    final text = tester.widget<Text>(find.text('tinyrack deploy --env prod'));
    expect(text.style?.fontFamily, 'packages/tinyrack_ui/IBMPlexMono');
  });

  testWidgets('animated number renders the formatted target value', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapNarrow(const TRAnimatedNumber(value: 12345)));
    await tester.pumpAndSettle();
    expect(find.text('12,345'), findsOneWidget);
  });

  test('formatAnimatedNumber groups thousands and keeps fraction digits', () {
    expect(formatAnimatedNumber(1234567), '1,234,567');
    expect(formatAnimatedNumber(-1234.5, fractionDigits: 1), '-1,234.5');
    expect(formatAnimatedNumber(42), '42');
  });

  testWidgets('copy button copies the value and reports status changes', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') return null;
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final statuses = <TRCopyButtonStatus>[];
    await tester.pumpWidget(
      _wrapNarrow(
        TRCopyButton(
          onStatusChange: statuses.add,
          resetDelay: const Duration(milliseconds: 50),
          value: 'tinyrack.net',
        ),
      ),
    );
    expect(find.text('Copy'), findsOneWidget);

    await tester.tap(find.text('Copy'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Copied'), findsOneWidget);
    expect(statuses, [TRCopyButtonStatus.copied]);

    await tester.pump(const Duration(milliseconds: 60));
    expect(find.text('Copy'), findsOneWidget);
    expect(statuses, [TRCopyButtonStatus.copied, TRCopyButtonStatus.idle]);
  });

  testWidgets('copy button stays idle when the clipboard write fails', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            throw PlatformException(code: 'copy_fail');
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    final statuses = <TRCopyButtonStatus>[];
    await tester.pumpWidget(
      _wrapNarrow(
        TRCopyButton(onStatusChange: statuses.add, value: 'tinyrack.net'),
      ),
    );

    await tester.tap(find.text('Copy'));
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Copy'), findsOneWidget);
    expect(statuses, isEmpty);
  });

  testWidgets('copy button keeps its width across status changes', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async => null,
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      _wrapNarrow(const TRCopyButton(value: 'tinyrack.net')),
    );
    final idleWidth = tester.getSize(find.byType(TRCopyButton)).width;

    await tester.tap(find.text('Copy'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Copied'), findsOneWidget);
    expect(tester.getSize(find.byType(TRCopyButton)).width, idleWidth);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('toggle keeps a controlled pressed value fixed', (tester) async {
    final reported = <bool>[];
    await tester.pumpWidget(
      _wrapNarrow(
        TRToggle(
          onPressedChange: reported.add,
          pressed: false,
          child: const Text('Bold'),
        ),
      ),
    );
    await tester.tap(find.text('Bold'));
    await tester.pump();
    await tester.tap(find.text('Bold'));
    await tester.pump();
    // Uncontrolled state would alternate; controlled stays unpressed.
    expect(reported, [true, true]);
  });

  testWidgets('checkbox keeps a controlled checked value fixed', (
    tester,
  ) async {
    final reported = <bool>[];
    await tester.pumpWidget(
      _wrapNarrow(TRCheckbox(checked: false, onCheckedChange: reported.add)),
    );
    await tester.tap(find.byType(TRCheckbox));
    await tester.pump();
    await tester.tap(find.byType(TRCheckbox));
    await tester.pump();
    expect(reported, [true, true]);
  });

  testWidgets('switch keeps a controlled checked value fixed', (tester) async {
    final reported = <bool>[];
    await tester.pumpWidget(
      _wrapNarrow(TRSwitch(checked: false, onCheckedChange: reported.add)),
    );
    await tester.tap(find.byType(TRSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TRSwitch));
    await tester.pumpAndSettle();
    expect(reported, [true, true]);
  });

  testWidgets('toggle group keeps a controlled value fixed', (tester) async {
    final reported = <List<String>>[];
    await tester.pumpWidget(
      _wrapNarrow(
        TRToggleGroup(
          onValueChange: reported.add,
          value: const ['start'],
          children: const [
            TRToggle(value: 'start', child: Text('Start')),
            TRToggle(value: 'end', child: Text('End')),
          ],
        ),
        width: 400,
      ),
    );
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    // Uncontrolled state would alternate between [] and ['start'].
    expect(reported, [<String>[], <String>[]]);
  });

  testWidgets('checkbox group keeps a controlled value fixed', (tester) async {
    final reported = <List<String>>[];
    await tester.pumpWidget(
      _wrapNarrow(
        TRCheckboxGroup(
          onValueChange: reported.add,
          value: const ['terms'],
          children: const [
            TRCheckbox(value: 'terms'),
            TRCheckbox(value: 'newsletter'),
          ],
        ),
      ),
    );
    await tester.tap(find.byType(TRCheckbox).first);
    await tester.pump();
    await tester.tap(find.byType(TRCheckbox).first);
    await tester.pump();
    expect(reported, [<String>[], <String>[]]);
  });

  testWidgets('toggle group blocks child activation while disabled', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _wrapNarrow(
        TRToggleGroup(
          disabled: true,
          onValueChange: (_) => calls += 1,
          children: const [
            TRToggle(value: 'start', child: Text('Start')),
            TRToggle(value: 'end', child: Text('End')),
          ],
        ),
        width: 400,
      ),
    );
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(calls, 0);
  });

  testWidgets('checkbox group blocks child activation while disabled', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _wrapNarrow(
        TRCheckboxGroup(
          disabled: true,
          onValueChange: (_) => calls += 1,
          children: const [
            TRCheckbox(value: 'terms'),
            TRCheckbox(value: 'newsletter'),
          ],
        ),
      ),
    );
    await tester.tap(find.byType(TRCheckbox).first);
    await tester.pump();
    expect(calls, 0);
  });

  testWidgets('collapsible keeps a controlled open value fixed', (
    tester,
  ) async {
    final reported = <bool>[];
    await tester.pumpWidget(
      _wrapNarrow(
        TRCollapsible(
          onOpenChange: reported.add,
          open: false,
          trigger: const Text('Details'),
          content: const Text('Panel body'),
        ),
      ),
    );
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(find.text('Panel body'), findsNothing);
    await tester.tap(find.text('Details'));
    await tester.pumpAndSettle();
    expect(reported, [true, true]);
  });

  testWidgets('collapsible activates on Enter and on Space release', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      _wrapNarrow(
        TRCollapsible(
          onOpenChange: (_) => calls += 1,
          trigger: const Text('Details'),
          content: const Text('Panel body'),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(calls, 1);

    // Native disclosure buttons fire on Space release, not on press.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(calls, 1);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(calls, 2);
  });

  testWidgets('accordion keeps a controlled value fixed', (tester) async {
    final reported = <List<String>>[];
    await tester.pumpWidget(
      _wrapNarrow(
        TRAccordion(
          onValueChange: reported.add,
          value: const ['install'],
          items: const [
            TRAccordionItem(
              value: 'install',
              trigger: Text('Install'),
              content: Text('Run the installer.'),
            ),
            TRAccordionItem(
              value: 'configure',
              trigger: Text('Configure'),
              content: Text('Edit the config file.'),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    expect(find.text('Run the installer.'), findsOneWidget);
    await tester.tap(find.text('Install'));
    await tester.pumpAndSettle();
    // Uncontrolled state would alternate between [] and ['install'].
    expect(reported, [<String>[], <String>[]]);
  });

  testWidgets('accordion activates on Enter and on Space release', (
    tester,
  ) async {
    final reported = <List<String>>[];
    await tester.pumpWidget(
      _wrapNarrow(
        TRAccordion(
          onValueChange: reported.add,
          items: const [
            TRAccordionItem(
              value: 'install',
              trigger: Text('Install'),
              content: Text('Run the installer.'),
            ),
          ],
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(reported, [
      ['install'],
    ]);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(reported, hasLength(1));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(reported, [
      ['install'],
      <String>[],
    ]);
  });

  testWidgets('tabs keep a controlled value fixed', (tester) async {
    final reported = <String>[];
    await tester.pumpWidget(
      _wrapNarrow(
        TRTabs(
          onValueChange: reported.add,
          panelBuilder: (value) => Text('Panel: $value'),
          value: 'overview',
          tabs: const [
            TRTabsTab(value: 'overview', label: 'Overview'),
            TRTabsTab(value: 'settings', label: 'Settings'),
          ],
        ),
        width: 400,
      ),
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Panel: overview'), findsOneWidget);
    expect(find.text('Panel: settings'), findsNothing);
    expect(reported, ['settings']);
  });

  testWidgets('tabs activate on Enter and on Space release', (tester) async {
    final reported = <String>[];
    await tester.pumpWidget(
      _wrapNarrow(
        TRTabs(
          defaultValue: 'settings',
          onValueChange: reported.add,
          panelBuilder: (value) => Text('Panel: $value'),
          tabs: const [
            TRTabsTab(value: 'overview', label: 'Overview'),
            TRTabsTab(value: 'settings', label: 'Settings'),
          ],
        ),
        width: 400,
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(reported, ['overview']);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(reported, hasLength(1));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(reported, ['overview', 'overview']);
  });

  testWidgets('tabs ignore taps on a disabled tab', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _wrapNarrow(
        TRTabs(
          defaultValue: 'overview',
          onValueChange: (_) => calls += 1,
          panelBuilder: (value) => Text('Panel: $value'),
          tabs: const [
            TRTabsTab(value: 'overview', label: 'Overview'),
            TRTabsTab(value: 'settings', label: 'Settings', disabled: true),
          ],
        ),
        width: 400,
      ),
    );
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('Panel: overview'), findsOneWidget);
  });

  testWidgets('progress clamps values beyond its range', (tester) async {
    await tester.pumpWidget(_wrapNarrow(const TRProgress(value: 150)));
    expect(tester.getSemantics(find.byType(TRProgress)).value, '100%');

    await tester.pumpWidget(_wrapNarrow(const TRProgress(value: -10)));
    expect(tester.getSemantics(find.byType(TRProgress)).value, '0%');
  });

  testWidgets('meter clamps values beyond its range', (tester) async {
    await tester.pumpWidget(_wrapNarrow(const TRMeter(value: 120)));
    expect(tester.getSemantics(find.byType(TRMeter)).value, '100%');
  });
}
