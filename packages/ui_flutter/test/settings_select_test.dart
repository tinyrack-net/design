import "package:flutter/rendering.dart" show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final mobile in [true, false]) {
      testWidgets(
        'inline choice aligns to the value edge and sheet text rail $direction mobile=$mobile',
        (t) async {
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = Size(mobile ? 390 : 1280, 800);
          addTearDown(t.view.reset);
          await t.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.dark(),
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 960,
                    child: Directionality(
                      textDirection: direction,
                      child: TRUiDensityScope(
                        density: mobile
                            ? TRUiDensity.comfortable
                            : TRUiDensity.standard,
                        child: Builder(
                          builder: (context) => TRSettingsForm(
                            children: [
                              TRSelect<int>.controlled(
                                label: 'Access',
                                inlineValue: true,
                                presentation: TRSelectPresentation.adaptive(
                                  context,
                                ),
                                value: 1,
                                items: const [
                                  TRSelectItem(
                                    value: 1,
                                    label: 'Read',
                                    description:
                                        'Read across all projects without changing the original files.',
                                  ),
                                  TRSelectItem(
                                    value: 2,
                                    label: 'Edit',
                                    description: 'Change files',
                                  ),
                                ],
                                onValueChange: (_) {},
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
          final anchor = t.getRect(find.byType(TRSelect<int>));
          await t.tap(find.text('Access'));
          await t.pumpAndSettle();
          final item = t.getRect(find.widgetWithText(MenuItemButton, 'Edit'));
          final longText = find.text(
            "Read across all projects without changing the original files.",
          );
          final paragraph = t.renderObject<RenderParagraph>(longText);
          expect(paragraph.didExceedMaxLines, isFalse);
          final hit = t.getRect(find.widgetWithText(MenuItemButton, "Read"));
          expect(hit.contains(t.getRect(longText).bottomCenter), isTrue);
          if (mobile) {
            final title = t.getRect(
              find.descendant(
                of: find.byType(TRDrawer),
                matching: find.text('Access'),
              ),
            );
            final label = t.getRect(find.text('Edit')),
                detail = t.getRect(find.text('Change files'));
            double start(Rect r) =>
                direction == TextDirection.ltr ? r.left : r.right;
            expect(start(title), start(label));
            expect(start(label), start(detail));
            expect(item.height, greaterThanOrEqualTo(48));
          } else {
            final surface = t.getRect(
              find.byWidgetPredicate(
                (w) => w.runtimeType.toString() == 'TRLayerSurface',
              ),
            );
            expect(
              surface.width,
              lessThanOrEqualTo(TRMeasurements.overlayWidthSm),
            );
            expect(
              direction == TextDirection.ltr ? surface.right : surface.left,
              direction == TextDirection.ltr ? anchor.right : anchor.left,
            );
          }
        },
      );
    }
  }
  for (final direction in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      testWidgets(
        'inline choice matches adjacent navigation and toggle $direction $density',
        (t) async {
          await t.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.dark(),
              home: Scaffold(
                body: Directionality(
                  textDirection: direction,
                  child: TRUiDensityScope(
                    density: density,
                    controlSize: density == TRUiDensity.standard
                        ? TRUiSize.lg
                        : TRUiSize.xl,
                    child: SizedBox(
                      width: 360,
                      child: TRSettingsForm(
                        children: [
                          TRNavigationRow(
                            label: const Text('Open'),
                            trailing: const Center(
                              widthFactor: 1,
                              child: Text('Default'),
                            ),
                            onPressed: () {},
                          ),
                          TRSelect<int>.controlled(
                            label: 'Mode',
                            inlineValue: true,
                            value: 1,
                            items: const [TRSelectItem(value: 1, label: 'All')],
                            onValueChange: (_) {},
                          ),
                          TRNavigationRow.toggle(
                            label: const Text('Sync'),
                            checked: true,
                            onChanged: (_) {},
                          ),
                          TRSelect<int>.controlled(
                            label: 'Type',
                            value: 1,
                            items: const [TRSelectItem(value: 1, label: 'One')],
                            onValueChange: (_) {},
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          final rows = [
            for (final f in [
              find.byType(TRNavigationRow).first,
              find.byType(TRSelect<int>).first,
              find.byType(TRNavigationRow).last,
              find.byType(TRSelect<int>).last,
            ])
              t.getRect(f),
          ];
          final labels = [
            for (final s in ['Open', 'Mode', 'Sync']) t.getRect(find.text(s)),
          ];
          for (var i = 0; i < 3; i++) {
            expect(rows[i].height, 48);
            expect(
              rows[i + 1].top - rows[i].bottom,
              TRControlMetrics.borderWidth,
            );
            expectVerticallyCentered(rows[i], labels[i], tolerance: .5);
            double start(Rect r) =>
                direction == TextDirection.ltr ? r.left : r.right;
            expect(start(labels[i]), start(labels.first));
          }
          TextStyle ink(String label) =>
              t.renderObject<RenderParagraph>(find.text(label)).text.style!;
          for (final label in ['Mode', 'All', 'Default']) {
            expect(ink(label).fontSize, ink('Open').fontSize, reason: label);
            expect(ink(label).color, ink('Open').color, reason: label);
            expect(
              ink(label).fontWeight,
              ink('Open').fontWeight,
              reason: label,
            );
          }
          double end(String label) {
            final rect = t.getRect(find.text(label));
            return direction == TextDirection.ltr ? rect.right : rect.left;
          }

          expect(end('All'), end('Default'));
          expect(rows.last.height, 56);
        },
      );
    }
    testWidgets(
      'inline value shares the label line and wraps at scale $direction',
      (t) async {
        Future<void> show(bool loading, double scale) async {
          await t.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.dark(),
              home: Scaffold(
                body: Directionality(
                  textDirection: direction,
                  child: MediaQuery(
                    data: MediaQueryData(
                      size: const Size(320, 640),
                      textScaler: TextScaler.linear(scale),
                    ),
                    child: SizedBox(
                      width: 320,
                      child: TRSettingsForm(
                        children: [
                          if (loading)
                            const TRSelect<int>.loading(
                              label: 'Mode',
                              loadingLabel: 'Loading',
                              inlineValue: true,
                            )
                          else
                            TRSelect<int>.controlled(
                              label: 'Mode',
                              inlineValue: true,
                              value: 1,
                              items: const [
                                TRSelectItem(
                                  value: 1,
                                  label: 'Together',
                                  description: 'All messages',
                                ),
                              ],
                              onValueChange: (_) {},
                            ),
                          const Text('Next'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        await show(true, 1);
        final next = t.getRect(find.text('Next'));
        final anchor = t.getRect(find.byType(TRSelect<int>));
        expect(anchor.height, 48);
        await show(false, 1);
        await t.pumpAndSettle();
        expect(t.getRect(find.text('Next')), next);
        expect(t.getRect(find.byType(TRSelect<int>)), anchor);
        final title = t.getRect(find.text('Mode')),
            value = t.getRect(find.text('Together'));
        expect(title.center.dy, closeTo(value.center.dy, .5));
        expect(title.overlaps(value), false);
        expect(title.left < value.left, direction == TextDirection.ltr);
        expect(find.text('All messages'), findsNothing);
        await show(false, 2);
        await t.pumpAndSettle();
        expect(
          t.getRect(find.text('Together')).top,
          greaterThanOrEqualTo(t.getRect(find.text('Mode')).bottom),
        );
        expect(t.takeException(), isNull);
      },
    );
    for (final density in TRUiDensity.values) {
      testWidgets(
        'loading select preserves value, neighbor and arrow rails: $direction $density',
        (t) async {
          for (final scale in [1.0, 1.5]) {
            final focus = FocusNode();
            addTearDown(focus.dispose);
            Future<void> show(bool pending) => t.pumpWidget(
              MaterialApp(
                theme: TinyrackTheme.light(),
                home: Scaffold(
                  body: Directionality(
                    textDirection: direction,
                    child: MediaQuery(
                      data: MediaQueryData(
                        textScaler: TextScaler.linear(scale),
                      ),
                      child: TRUiDensityScope(
                        density: density,
                        child: SizedBox(
                          width: 320,
                          child: TRSettingsForm(
                            children: [
                              if (pending)
                                const TRSelect<int>.loading(
                                  label: 'Retention',
                                  loadingLabel: 'Loading',
                                  helperText: 'Keep archived conversations',
                                )
                              else
                                TRSelect<int>.controlled(
                                  label: 'Retention',
                                  helperText: 'Keep archived conversations',
                                  focusNode: focus,
                                  value: 1,
                                  items: const [
                                    TRSelectItem(value: 1, label: 'Forever'),
                                  ],
                                  onValueChange: (_) {},
                                ),
                              const Text('Next'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            List<Rect> bounds() => [
              for (final f in [
                find.byType(TRSelect<int>),
                find.text('Retention'),
                find.byIcon(LucideIcons.chevronDown),
                find.text('Keep archived conversations'),
                find.text('Next'),
              ])
                t.getRect(f),
            ];
            await show(true);
            final before = bounds();
            final bar = t.getRect(find.byType(TRSkeleton));
            expect(bar.width, greaterThan(0));
            expect(find.bySemanticsLabel('Retention, Loading'), findsOneWidget);
            expect(
              t.widget<TextButton>(find.byType(TextButton)).onPressed,
              isNull,
            );
            await t.tapAt(before.first.center);
            await t.pump();
            expect(find.byType(TRSkeleton), findsOneWidget);
            await show(false);
            await t.pumpAndSettle();
            expect(bounds(), before);
            final value = t.getRect(find.text('Forever'));
            expectVerticallyCentered(value, bar);
            expect(
              direction == TextDirection.ltr ? bar.left : bar.right,
              direction == TextDirection.ltr ? value.left : value.right,
            );
            focus.requestFocus();
            await t.pumpAndSettle();
            expect(focus.hasFocus, isTrue);
            expect(bounds(), before);
            await t.pumpWidget(const SizedBox.shrink());
          }
        },
      );
      testWidgets(
        'settings select support follows row insets: $direction $density',
        (t) async {
          for (final error in [false, true]) {
            await t.pumpWidget(
              MaterialApp(
                theme: TinyrackTheme.light(),
                home: Scaffold(
                  body: Directionality(
                    textDirection: direction,
                    child: MediaQuery(
                      data: MediaQueryData(
                        textScaler: TextScaler.linear(error ? 1.4 : 1),
                      ),
                      child: TRUiDensityScope(
                        density: density,
                        child: SizedBox(
                          width: 320,
                          child: TRSettingsForm(
                            children: [
                              TRSelect<int>.controlled(
                                label: 'Retention',
                                value: 1,
                                items: const [
                                  TRSelectItem(value: 1, label: 'Forever'),
                                ],
                                onValueChange: (_) {},
                                helperText: 'Help',
                                errorText: error ? 'Error' : null,
                              ),
                              const Text('Next'),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            final row = t.getRect(find.byType(TRSelect<int>));
            final support = t.getRect(find.text(error ? 'Error' : 'Help'));
            final button = find.byType(TextButton);
            expect(t.getRect(button), row);
            final style = t.widget<TextButton>(button).style!;
            final shape =
                style.shape!.resolve({WidgetState.hovered})!
                    as RoundedRectangleBorder;
            final radius = shape.borderRadius.resolve(direction);
            expect(radius.topLeft.x, greaterThan(0));
            expect(radius.bottomLeft, Radius.zero);
            final label = t.getRect(find.text('Retention'));
            final next = t.getRect(find.text('Next'));
            double start(Rect rect) => direction == TextDirection.ltr
                ? rect.left - row.left
                : row.right - rect.right;
            expectEqualGaps([start(label), start(support), start(next)]);
            expectEqualGaps([
              row.bottom - support.bottom,
              t.getRect(find.byType(TRSettingsForm)).bottom - next.bottom,
            ]);
          }
        },
      );
    }
  }
}
