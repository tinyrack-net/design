import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

const _body = ValueKey('body');
const _overlay = ValueKey('overlay');
const _first = ValueKey('first');
const _readout = ValueKey('readout');
const _leading = ValueKey('leading');

Widget _host({
  required TextDirection direction,
  required TRUiDensity density,
  required double scale,
  required double width,
  bool overlay = false,
  bool chrome = true,
  bool enabled = true,
  bool focusFirst = false,
  String value = '1 / 12',
}) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Directionality(
    textDirection: direction,
    child: MediaQuery(
      data: MediaQueryData(
        size: Size(width, 600),
        textScaler: TextScaler.linear(scale),
      ),
      child: TRUiDensityScope(
        density: density,
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              height: 600,
              child: TRViewerFrame(
                chromeVisible: chrome,
                header: TRPaneHeader.standard(
                  leadingAlignment: TRPaneHeaderLeadingAlignment.glyph,
                  leading: TRPaneLeading.custom(
                    TRIconButton(
                      key: _leading,
                      appearance: TRAppearance.ghost,
                      label: 'Close',
                      icon: const Icon(Icons.close),
                      onPressed: () {},
                    ),
                  ),
                  title: const TRPaneTitle.text('report.pdf'),
                ),
                body: const ColoredBox(key: _body, color: Color(0x00000000)),
                overlay: overlay
                    ? const SizedBox(key: _overlay, height: 32)
                    : null,
                toolbar: TRViewerToolbar(
                  leading: [
                    TRIconButton(
                      key: _first,
                      appearance: TRAppearance.ghost,
                      autofocus: focusFirst,
                      label: 'Previous page',
                      icon: const Icon(Icons.chevron_left),
                      onPressed: enabled ? () {} : null,
                    ),
                    TRViewerReadout.button(
                      value,
                      key: _readout,
                      reserve: '88 / 88',
                      onPressed: enabled ? () {} : null,
                    ),
                    TRIconButton(
                      appearance: TRAppearance.ghost,
                      label: 'Next page',
                      icon: const Icon(Icons.chevron_right),
                      onPressed: enabled ? () {} : null,
                    ),
                  ],
                  trailing: [
                    TRIconButton(
                      appearance: TRAppearance.ghost,
                      label: 'Find',
                      icon: const Icon(Icons.search),
                      onPressed: enabled ? () {} : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  for (final dir in TextDirection.values) {
    testWidgets('Viewer overlay and mixed toolbar edges $dir', (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: Directionality(
              textDirection: dir,
              child: TRViewerFrame(
                body: const SizedBox.expand(),
                overlay: Row(
                  children: [
                    const Expanded(child: SizedBox(key: _overlay, height: 32)),
                    TRIconButton(
                      label: 'Close',
                      appearance: TRAppearance.ghost,
                      icon: const Icon(Icons.close),
                      onPressed: () {},
                    ),
                  ],
                ),
                toolbar: TRViewerToolbar(
                  leading: const [Text('Tools')],
                  trailing: [
                    TRIconButton(
                      label: 'Find',
                      appearance: TRAppearance.ghost,
                      icon: const Icon(Icons.search),
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      void check(Rect outer, Rect first, Rect last) {
        expectEqualGaps(
          dir == TextDirection.ltr
              ? [first.left - outer.left, outer.right - last.right]
              : [outer.right - first.right, last.left - outer.left],
        );
      }

      final surface = t.getRect(
        find
            .ancestor(
              of: find.byKey(_overlay),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      check(
        surface,
        t.getRect(find.byKey(_overlay)),
        t.getRect(find.byIcon(Icons.close)),
      );
      check(
        t.getRect(find.byType(TRViewerToolbar)),
        t.getRect(find.text('Tools')),
        t.getRect(find.byIcon(Icons.search)),
      );
    });
  }
  testWidgets('state changes keep the body, rail and readout in place', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final width in [320.0, 390.0, 900.0]) {
      for (final direction in TextDirection.values) {
        for (final density in TRUiDensity.values) {
          // A phone at large text moves commands into an overflow menu.
          for (final scale in [1.0, if (width > 320) 1.5]) {
            Future<(Rect, Rect, Rect)> render({
              bool overlay = false,
              bool chrome = true,
              bool enabled = true,
              bool focus = false,
              String value = '1 / 12',
            }) async {
              await tester.pumpWidget(
                _host(
                  direction: direction,
                  density: density,
                  scale: scale,
                  width: width,
                  overlay: overlay,
                  chrome: chrome,
                  enabled: enabled,
                  focusFirst: focus,
                  value: value,
                ),
              );
              await tester.pumpAndSettle();
              return (
                tester.getRect(find.byKey(_body)),
                tester.getRect(find.byType(TRViewerToolbar)),
                tester.getRect(find.byKey(_readout)),
              );
            }

            final reason = '$width $direction $density x$scale';
            final (body, rail, readout) = await render();
            for (final state in [
              await render(enabled: false),
              await render(overlay: true),
              await render(chrome: false),
              await render(focus: true),
              await render(value: '12 / 12'),
            ]) {
              expect(state.$1, body, reason: '$reason body');
              expect(state.$2, rail, reason: '$reason rail');
              expect(state.$3, readout, reason: '$reason readout');
            }

            // The rail rests at the header height plus its own rule, and
            // the body meets both without a gap or overlap.
            await render();
            final header = tester.getRect(find.byType(TRPaneHeader));
            expect(
              rail.height,
              closeTo(header.height + TRControlMetrics.borderWidth, .01),
              reason: '$reason rail includes its top rule; header has none',
            );
            expect(body.top, closeTo(header.bottom, .01), reason: reason);
            expect(body.bottom, closeTo(rail.top, .01), reason: reason);

            // Rail controls share the header's glyph rail and center line.
            final first = tester.getRect(find.byKey(_first));
            final leading = tester.getRect(find.byKey(_leading));
            final railBox = Rect.fromLTRB(
              rail.left,
              rail.bottom -
                  TRViewerToolbar.heightOf(
                    tester.element(find.byType(TRViewerToolbar)),
                  ),
              rail.right,
              rail.bottom,
            );
            expectVerticallyCentered(railBox, first);
            if (direction == TextDirection.ltr) {
              expect(first.left, closeTo(leading.left, .01), reason: reason);
            } else {
              expect(first.right, closeTo(leading.right, .01), reason: reason);
            }
            expectEqualGaps([
              first.top - railBox.top,
              railBox.bottom - first.bottom,
            ]);
          }
        }
      }
    }
  });

  testWidgets('overlay floats over the body with an even inset', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final direction in TextDirection.values) {
      for (final width in [320.0, 900.0]) {
        await tester.pumpWidget(
          _host(
            direction: direction,
            density: TRUiDensity.standard,
            scale: 1,
            width: width,
            overlay: true,
          ),
        );
        await tester.pumpAndSettle();
        final body = tester.getRect(find.byKey(_body));
        final overlay = tester.getRect(find.byKey(_overlay));
        final surface = tester.getRect(
          find
              .ancestor(
                of: find.byKey(_overlay),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        expect(surface.top - body.top, closeTo(TRSpacing.medium, .01));
        expect(surface.center.dx, closeTo(body.center.dx, .01));
        expect(
          surface.width,
          closeTo(
            (body.width - 2 * TRSpacing.medium).clamp(
              0,
              TRMeasurements.overlayWidthMd,
            ),
            .01,
          ),
        );
        final field = tester.element(find.byKey(_overlay));
        expect(
          surface.bottom - body.top + TRSpacing.small,
          closeTo(TRViewerFrame.overlayExtentOf(field), .01),
        );
        expectEqualGaps([
          overlay.top - surface.top,
          surface.bottom - overlay.bottom,
          overlay.left - surface.left,
          surface.right - overlay.right,
        ]);
      }
    }
  });

  testWidgets('hidden chrome is not focusable, tappable or announced', (
    tester,
  ) async {
    var taps = 0;
    final semantics = tester.ensureSemantics();
    Widget build(bool chrome) => MaterialApp(
      theme: TinyrackTheme.light(),
      home: Scaffold(
        body: TRViewerFrame(
          chromeVisible: chrome,
          body: const SizedBox.expand(),
          toolbar: TRViewerToolbar(
            leading: [
              TRIconButton(
                label: 'Rotate',
                icon: const Icon(Icons.rotate_right),
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(build(false));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TRIconButton), warnIfMissed: false);
    expect(taps, 0);
    expect(find.bySemanticsLabel('Rotate'), findsNothing);
    await tester.pumpWidget(build(true));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TRIconButton));
    expect(taps, 1);
    expect(find.bySemanticsLabel('Rotate'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('outside chrome keeps its size and honors reduced motion', (
    tester,
  ) async {
    const strip = ValueKey('strip');
    Widget build(bool visible, {bool reduce = false}) => MaterialApp(
      theme: TinyrackTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Scaffold(
          body: Column(
            children: [
              const Expanded(child: SizedBox.expand(key: _body)),
              TRViewerChrome(
                visible: visible,
                child: SizedBox(
                  key: strip,
                  height: TRControlMetrics.heightOf(TRUiSize.md),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(build(true));
    final body = tester.getRect(find.byKey(_body));
    final rect = tester.getRect(find.byKey(strip));
    await tester.pumpWidget(build(false));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(_body)), body);
    expect(tester.getRect(find.byKey(strip)), rect);
    expect(find.byKey(strip).hitTestable(), findsNothing);
    await tester.pumpWidget(build(true, reduce: true));
    await tester.pump();
    final opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.byKey(strip),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(opacity.duration, Duration.zero);
    expect(opacity.opacity, 1);
  });

  testWidgets('actions collapse by width only, never by state', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final density in TRUiDensity.values) {
      for (final width in [320.0, 599.0, 600.0, 900.0]) {
        final rails = <Rect>[];
        for (final enabled in [true, false]) {
          for (final selected in [false, true]) {
            await tester.pumpWidget(
              MaterialApp(
                theme: TinyrackTheme.light(),
                home: TRUiDensityScope(
                  density: density,
                  child: Scaffold(
                    body: Center(
                      child: SizedBox(
                        width: width,
                        height: 400,
                        child: TRViewerFrame(
                          body: const SizedBox.expand(),
                          toolbar: TRViewerToolbar(
                            leading: const [
                              TRViewerReadout('1 / 3', reserve: '3 / 3'),
                            ],
                            actions: [
                              TRViewerAction(
                                label: 'Wrap lines',
                                icon: Icons.wrap_text,
                                selected: selected,
                                onPressed: enabled ? () {} : null,
                              ),
                              TRViewerAction(
                                label: 'Find',
                                icon: Icons.search,
                                onPressed: enabled ? () {} : null,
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
            await tester.pumpAndSettle();
            final collapsed = width < TRViewerToolbar.compactWidth;
            expect(
              find.byType(TRMenu),
              collapsed ? findsOneWidget : findsNothing,
            );
            expect(find.byType(TRIconButton), findsNWidgets(collapsed ? 0 : 2));
            rails.add(tester.getRect(find.byType(TRViewerToolbar)));
            if (!collapsed) {
              final buttons = tester
                  .widgetList<TRIconButton>(find.byType(TRIconButton))
                  .toList();
              expect(
                buttons.first.appearance,
                selected ? TRAppearance.solid : TRAppearance.ghost,
              );
            }
          }
        }
        expect(rails.toSet(), hasLength(1), reason: '$density $width');
      }
    }
  });

  testWidgets('readouts reserve the widest value with tabular figures', (
    tester,
  ) async {
    for (final scale in [1.0, 2.0]) {
      final widths = <double>[];
      for (final value in ['1%', '100%', '800%']) {
        await tester.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            home: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: Scaffold(
                body: Center(child: TRViewerReadout(value, reserve: '800%')),
              ),
            ),
          ),
        );
        widths.add(tester.getSize(find.byType(TRViewerReadout)).width);
        final text = tester.widget<Text>(find.text(value));
        expect(
          text.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );
      }
      expect(widths.toSet(), hasLength(1), reason: 'x$scale $widths');
    }
  });
}
