import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import '../support/geometry.dart';

void main() {
  testWidgets('a keyed row gets its new divider clearance on the first frame', (
    t,
  ) async {
    const key = ValueKey('task');
    Future<void> show(int count) => t.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: TRDividedRows(
            children: [
              TRNavigationRow(
                key: key,
                label: const Text('Task'),
                onPressed: () {},
              ),
              if (count > 1)
                TRNavigationRow(label: const Text('Second'), onPressed: () {}),
            ],
          ),
        ),
      ),
    );
    for (final count in [1, 2, 1]) {
      await show(count);
      final first = t.getRect(find.byKey(key));
      final list = t.getRect(find.byType(TRDividedRows));
      await t.pumpAndSettle();
      expect(t.getRect(find.byKey(key)), first);
      expect(t.getRect(find.byType(TRDividedRows)), list);
    }
  });

  testWidgets('Mixed card keeps the field and navigation on the same rail', (
    t,
  ) async {
    final focus = FocusNode();
    addTearDown(focus.dispose);
    await t.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: TRListCard(
            children: [
              TRTextField(label: 'Name', focusNode: focus),
              TRNavigationRow(label: const Text('Next'), onPressed: () {}),
            ],
          ),
        ),
      ),
    );
    final inner = t
        .getRect(find.byType(TRCard))
        .deflate(TRControlMetrics.borderWidth);
    final line = t.getRect(find.byType(TRSeparator));
    final nav = t.getRect(find.byType(TRNavigationRow));
    final field = find
        .ancestor(
          of: find.byType(TRTextField),
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.position == DecorationPosition.foreground,
          ),
        )
        .first;
    expectFullBleed(inner, [t.getRect(field), nav], [line]);
    expect(
      t.getTopLeft(find.text('Name')).dx,
      t.getTopLeft(find.text('Next')).dx,
    );
    await t.tapAt(inner.topCenter + const Offset(0, 1));
    await t.pumpAndSettle();
    expect(focus.hasPrimaryFocus, isTrue);
    final ring = t.widget<DecoratedBox>(field).decoration as BoxDecoration;
    expect(
      ring.borderRadius,
      BorderRadius.vertical(
        top: Radius.circular(TRRadii.large.x - TRControlMetrics.borderWidth),
      ),
    );
    expect(t.getRect(find.byType(TRNavigationRow)), nav);
  });
  testWidgets(
    'horizontal dividers reach only the nearest full-width card frame',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: const Scaffold(
            body: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TRListCard(
                  header: Text('Heading'),
                  children: [Text('One'), Text('Two')],
                ),
                TRCard(
                  child: Column(
                    children: [Text('Three'), TRSeparator(), Text('Four')],
                  ),
                ),
                TRListCard(
                  children: [
                    TRDividedRows(children: [Text('Loading'), Text('Loading')]),
                  ],
                ),
                TRCard(
                  child: Center(
                    child: SizedBox(width: 100, child: TRSeparator()),
                  ),
                ),
                SizedBox(
                  width: 100,
                  child: Center(
                    child: SizedBox(width: 100, child: TRSeparator()),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        final rule = find.descendant(
          of: find.byType(TRSeparator).at(i),
          matching: find.byType(ColoredBox),
        );
        final rect = t.getRect(rule);
        if (i >= 3) {
          expect(rect.width, 100);
          continue;
        }
        final inner = t
            .getRect(find.byType(TRCard).at(i))
            .deflate(TRControlMetrics.borderWidth);
        expect(rect.left, inner.left);
        expect(rect.right, inner.right);
      }
      expect(t.takeException(), isNull);
    },
  );
  for (final density in TRUiDensity.values) {
    for (final direction in TextDirection.values) {
      testWidgets('shared content rail $density $direction', (t) async {
        for (final dark in [false, true]) {
          await t.pumpWidget(
            MaterialApp(
              theme: dark ? TinyrackTheme.dark() : TinyrackTheme.light(),
              home: Scaffold(
                body: TRUiDensityScope(
                  density: density,
                  child: Directionality(
                    textDirection: direction,
                    child: MediaQuery(
                      data: MediaQueryData(
                        textScaler: TextScaler.linear(dark ? 1.4 : 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const TRCard(
                            padding: TRCardPadding.lg,
                            child: TRSectionHeader(
                              title: 'Regular',
                              description: 'Description',
                              trailing: TRSwitch(semanticLabel: 'Setting'),
                            ),
                          ),
                          const TRListCard(
                            header: TRSectionHeader(title: 'Servers'),
                            children: [Text('Empty')],
                          ),
                          TRListCard(
                            header: const TRSectionHeader(
                              title: 'Skills',
                              description: 'Description',
                            ),
                            children: [
                              TRNavigationRow(
                                leading: const Icon(Icons.book),
                                label: const Text('runtime'),
                                onPressed: () {},
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          final rtl = direction == TextDirection.rtl;
          double start(Rect r) => rtl ? r.right : r.left;
          final regular = t.getRect(find.text('Regular'));
          for (final item in [
            find.text('Servers'),
            find.text('Description').last,
            find.text('Empty'),
            find.text('Skills'),
            find.byIcon(Icons.book),
          ]) {
            expect(
              start(t.getRect(item)),
              closeTo(start(regular), .01),
              reason: item.toString(),
            );
          }
          for (final (i, label) in ['Regular', 'Servers', 'Skills'].indexed) {
            final frame = t.getRect(find.byType(TRCard).at(i));
            final heading = t.getRect(find.text(label));
            expect(
              heading.top - frame.top,
              closeTo((start(heading) - start(frame)).abs(), .5),
            );
          }
          expect(t.takeException(), isNull);
        }
      });
    }
  }
  testWidgets(
    'empty and titled lists never add a leading or trailing divider',
    (t) async {
      for (final count in [0, 1, 2]) {
        await t.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            home: Scaffold(
              body: Align(
                child: TRListCard(
                  header: const Text('Title'),
                  children: [
                    for (var i = 0; i < count; i++)
                      TRNavigationRow(label: Text('Row $i'), onPressed: () {}),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(find.byType(TRSeparator), findsNWidgets(count == 2 ? 1 : 0));
        final inner = t
            .getRect(find.byType(TRCard))
            .deflate(TRControlMetrics.borderWidth);
        final title = t.getRect(find.text('Title'));
        expectEqualGaps([
          title.top - inner.top,
          if (count > 0)
            t.getTopLeft(find.byType(TRNavigationRow).first).dy - title.bottom
          else
            inner.bottom - title.bottom,
        ]);
      }
    },
  );
  for (final density in TRUiDensity.values) {
    for (final dark in [false, true]) {
      for (final direction in TextDirection.values) {
        testWidgets('list geometry $density dark=$dark $direction', (t) async {
          final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
          await mouse.addPointer();
          addTearDown(mouse.removePointer);
          for (final count in [3, 1]) {
            final rows = [
              for (var i = 0; i < count; i++)
                TRNavigationRow(
                  label: Text('Row $i'),
                  description: i == 1
                      ? const Text('Description wraps across lines')
                      : null,
                  selected: i == 0,
                  onPressed: () {},
                ),
            ];
            await t.pumpWidget(
              MaterialApp(
                theme: dark ? TinyrackTheme.dark() : TinyrackTheme.light(),
                home: Scaffold(
                  body: Directionality(
                    textDirection: direction,
                    child: MediaQuery(
                      data: MediaQueryData(
                        textScaler: TextScaler.linear(count == 1 ? 1 : 1.4),
                      ),
                      child: TRUiDensityScope(
                        density: density,
                        child: Align(
                          child: SizedBox(
                            width: 320,
                            child: TRListCard(children: rows),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            final interior = t
                .getRect(find.byType(TRCard))
                .deflate(TRControlMetrics.borderWidth);
            List<Rect> surfaces() => [
              for (var i = 0; i < count; i++)
                t.getRect(
                  find
                      .ancestor(
                        of: find.text('Row $i'),
                        matching: find.byType(AnimatedContainer),
                      )
                      .first,
                ),
            ];
            final original = surfaces();
            final colors = t.element(find.byType(TRCard)).tinyrackTheme;
            final arc = Radius.circular(
              TRRadii.of(t.element(find.byType(TRCard))).lg -
                  TRControlMetrics.borderWidth,
            );
            final frames = find.byType(AnimatedContainer);
            BoxDecoration fill(int index) =>
                t.widget<AnimatedContainer>(frames.at(index)).decoration!
                    as BoxDecoration;
            BoxDecoration ring(int index) =>
                t
                        .widget<AnimatedContainer>(frames.at(index))
                        .foregroundDecoration!
                    as BoxDecoration;
            expect(fill(0).color, colors.surfaceHover);

            void verify() {
              final rects = surfaces();
              expect(rects, original);
              for (var i = 0; i < count; i++) {
                final expected = BorderRadius.vertical(
                  top: i == 0 ? arc : Radius.zero,
                  bottom: i == count - 1 ? arc : Radius.zero,
                );
                expect(fill(i).borderRadius, expected);
                expect(ring(i).borderRadius, expected);
                final label = t.getRect(find.text('Row $i'));
                expect(
                  direction == TextDirection.ltr
                      ? label.left - interior.left
                      : interior.right - label.right,
                  TRSpacing.of(t.element(find.byType(TRCard))).lg,
                );
              }
              expect(find.byType(TRSeparator), findsNWidgets(count - 1));
              expectNoSurfaceOverlap(rects);
              expectFullBleed(interior, rects, [
                for (var i = 0; i < count - 1; i++)
                  t.getRect(find.byType(TRSeparator).at(i)),
              ]);
              expect(t.takeException(), isNull);
            }

            verify();
            final edge = original.last.centerLeft + const Offset(1, 0);
            await mouse.moveTo(edge);
            await t.pumpAndSettle();
            verify();
            expect(
              fill(count - 1).color,
              count == 1 ? colors.surfaceSelected : colors.surfaceHover,
            );
            await mouse.down(edge);
            await t.pump(const Duration(milliseconds: 150));
            await t.pumpAndSettle();
            verify();
            expect(fill(count - 1).color, colors.surfacePressed);
            await mouse.up();
            await mouse.moveTo(Offset.zero);
            await t.sendKeyEvent(LogicalKeyboardKey.tab);
            await t.pumpAndSettle();
            verify();
            expect([
              for (var i = 0; i < count; i++) ring(i).border!.top.color,
            ], contains(colors.focus));
          }
        });
      }
    }
  }
}
