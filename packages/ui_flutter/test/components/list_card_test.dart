import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import '../support/geometry.dart';

void main() {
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
            void verify() {
              final rects = surfaces();
              expect(rects, original);
              expect(find.byType(TRSeparator), findsNWidgets(count - 1));
              expectNoSurfaceOverlap(rects);
              expectEqualInsets(interior, rects, [
                for (var i = 0; i < count - 1; i++)
                  t.getRect(find.byType(TRSeparator).at(i)),
              ]);
              expect(t.takeException(), isNull);
            }

            verify();
            await mouse.moveTo(original.last.center);
            await t.pumpAndSettle();
            verify();
            await mouse.down(original.last.center);
            await t.pumpAndSettle();
            verify();
            await mouse.up();
            await t.sendKeyEvent(LogicalKeyboardKey.tab);
            await t.pumpAndSettle();
            verify();
          }
        });
      }
    }
  }
}
