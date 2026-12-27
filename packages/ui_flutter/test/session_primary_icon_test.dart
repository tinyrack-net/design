import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/src/generated/tokens.g.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

enum _Command { enabled, disabled, loading, loadingWithoutCallback }

final _boundary = GlobalKey();

Widget _app({
  required ThemeData theme,
  required bool rail,
  required _Command state,
  TRUiDensity density = TRUiDensity.standard,
  TRIntent intent = TRIntent.primary,
  TRAppearance appearance = TRAppearance.solid,
  VoidCallback? onPressed,
}) {
  final loading =
      state == _Command.loading || state == _Command.loadingWithoutCallback;
  final callback = state == _Command.enabled || state == _Command.loading
      ? onPressed ?? () {}
      : null;
  return MaterialApp(
    theme: theme,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: RepaintBoundary(
            key: _boundary,
            child: SizedBox(
              width: 390,
              child: TRUiDensityScope(
                density: density,
                child: TRPaneHeader.standard(
                  title: const TRPaneTitle.text('Edit'),
                  leading: TRPaneLeading.icon(
                    label: 'Back',
                    icon: Icons.arrow_back,
                    onPressed: () {},
                  ),
                  trailing: rail
                      ? TRPaneTrailing.icons(
                          TRIconButton(
                            label: 'Save',
                            icon: const Icon(Icons.save),
                            intent: intent,
                            appearance: appearance,
                            loading: loading,
                            onPressed: callback,
                          ),
                        )
                      : null,
                  paneActions: [
                    if (!rail)
                      TRPaneAction(
                        label: 'Save',
                        icon: Icons.save,
                        iconOnly: true,
                        intent: intent,
                        loading: loading,
                        onPressed: callback,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

final _save = find.byType(TRIconButton).last;

/// The painted surface between the glyph and the top edge of the control.
Future<Color> _surface(WidgetTester t) async {
  final boundary =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = boundary.toImageSync();
  final bytes = await t.runAsync(
    () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
  );
  final target = t.getRect(_save);
  final x = target.center.dx.floor();
  final y = target.top.floor() + 4;
  final pixel = bytes!.getUint32(4 * (y * image.width + x));
  image.dispose();
  return Color((pixel >> 8) | 0xff000000);
}

Color _ink(WidgetTester t, Finder glyph) =>
    IconTheme.of(t.element(glyph)).color!;

double _opacity(WidgetTester t) => t
    .widget<AnimatedOpacity>(
      find.descendant(of: _save, matching: find.byType(AnimatedOpacity)),
    )
    .opacity;

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (x > y ? x + .05 : y + .05) / (x > y ? y + .05 : x + .05);
}

void main() {
  for (final (theme, tokens) in [
    (TinyrackTheme.light(), TRGeneratedColors.light),
    (TinyrackTheme.dark(), TRGeneratedColors.dark),
  ]) {
    for (final rail in [false, true]) {
      final slot = rail ? 'icon rail' : 'pane action';
      testWidgets(
        'primary icon separates ready, unavailable and busy ($slot, ${theme.brightness})',
        (t) async {
          for (final density in [
            TRUiDensity.standard,
            TRUiDensity.comfortable,
          ]) {
            List<Rect>? initial;
            for (final state in _Command.values) {
              await t.pumpWidget(
                _app(theme: theme, rail: rail, state: state, density: density),
              );
              await t.pump(const Duration(milliseconds: 400));
              final surface = await _surface(t);
              final busy =
                  state == _Command.loading ||
                  state == _Command.loadingWithoutCallback;
              final reason = '$density $state';
              if (state == _Command.disabled) {
                expect(surface, tokens.surfaceMuted, reason: reason);
                expect(_ink(t, find.byIcon(Icons.save)), tokens.text);
                expect(_opacity(t), TRGeneratedOpacity.disabled);
              } else {
                expect(surface, tokens.primary, reason: reason);
                final glyph = busy
                    ? find.byType(TRSpinner)
                    : find.byIcon(Icons.save);
                expect(_ink(t, glyph), tokens.onPrimary, reason: reason);
                expect(_contrast(_ink(t, glyph), surface), greaterThan(4.5));
                expect(_opacity(t), 1, reason: reason);
              }
              expect(find.byType(TRSpinner), busy ? findsOne : findsNothing);
              expect(find.bySemanticsLabel('Save'), findsOneWidget);

              // Availability never moves the command or unbalances the header.
              final header = t.getRect(find.byType(TRPaneHeader));
              final back = t.getRect(find.byType(TRIconButton).first);
              final save = t.getRect(_save);
              expectEqualGaps([
                back.left - header.left,
                header.right - save.right,
              ]);
              expectVerticallyCentered(header, save);
              initial ??= [header, back, save];
              expect([header, back, save], initial, reason: reason);
            }
          }
        },
      );
    }
  }

  testWidgets('primary icon answers hover and ignores taps while busy', (
    t,
  ) async {
    var saves = 0;
    final theme = TinyrackTheme.light();
    Widget app(_Command state) =>
        _app(theme: theme, rail: false, state: state, onPressed: () => saves++);
    await t.pumpWidget(app(_Command.enabled));
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(t.getCenter(_save));
    await t.pumpAndSettle();
    expect(await _surface(t), TRGeneratedColors.light.primaryHover);
    await t.tap(_save);
    await t.pumpAndSettle();
    expect(saves, 1);
    await t.pumpWidget(app(_Command.loading));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(_save, warnIfMissed: false);
    await t.pump();
    expect(saves, 1);
    expect(await _surface(t), TRGeneratedColors.light.primary);
  });

  testWidgets('neutral and ghost icons keep the quiet header treatment', (
    t,
  ) async {
    for (final (intent, appearance) in [
      (TRIntent.neutral, TRAppearance.solid),
      (TRIntent.danger, TRAppearance.solid),
      (TRIntent.primary, TRAppearance.ghost),
    ]) {
      await t.pumpWidget(
        _app(
          theme: TinyrackTheme.light(),
          rail: true,
          state: _Command.enabled,
          intent: intent,
          appearance: appearance,
        ),
      );
      await t.pumpAndSettle();
      expect(
        await _surface(t),
        TRGeneratedColors.light.surfaceMuted,
        reason: '$intent $appearance',
      );
    }
  });
}
