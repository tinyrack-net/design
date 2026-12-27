import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'support/geometry.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets(
      'independent settings cards retain spacing and keyed state $direction',
      (t) async {
        const a = TRDisclosureRow(
          key: ValueKey('a'),
          label: Text('First'),
          content: TRDividedRows(children: [Text('Value')]),
        );
        const b = TRDisclosureRow(
          key: ValueKey('b'),
          label: Text('Second'),
          content: Text('Second value'),
        );
        Future<void> show(List<Widget> rows) async {
          await t.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.dark(),
              home: Scaffold(
                body: Directionality(
                  textDirection: direction,
                  child: TRSettingsForm(children: rows),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
        }

        await show([a, b]);
        Rect bounds(Widget w) => t.getRect(find.byWidget(w));
        final before = bounds(b).top - bounds(a).bottom;
        expect(before, TRLayoutGap.heading);
        expect(bounds(a).height, bounds(b).height);
        await t.tap(find.text('First'));
        await t.pumpAndSettle();
        expect(bounds(b).top - bounds(a).bottom, before);
        expect(bounds(a).left, bounds(b).left);
        expect(bounds(a).right, bounds(b).right);
        final value = t.element(find.text('Value'));
        await show([a]);
        expect(t.element(find.text('Value')), same(value));
        await show([b, a]);
        expect(t.element(find.text('Value')), same(value));
        expect(bounds(a).top - bounds(b).bottom, before);
        await t.tap(find.text('Second'));
        await t.pumpAndSettle();
        expect(find.text('Value'), findsOneWidget);
        expect(find.text('Second value'), findsOneWidget);
      },
    );
  }
  testWidgets(
    'expanded settings actions use the same targets as sibling rows',
    (t) async {
      TRNavigationRow action(String name) => TRNavigationRow(
        label: Text(name),
        disclosure: false,
        onPressed: () {},
      );
      await t.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.dark(),
          home: Scaffold(
            body: TRSettingsForm(
              children: [
                TRNavigationRow(
                  label: const Text('Peer'),
                  trailing: const Text('Value'),
                  onPressed: () {},
                ),
                TRDisclosureRow(
                  label: const Text('Advanced'),
                  summary: const Text('Auto'),
                  defaultOpen: true,
                  content: TRDividedRows(
                    children: [
                      const Text('Help'),
                      action('Add'),
                      action('Other'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final rows = find.byType(TRNavigationRow);
      final peer = t.getRect(rows.first);
      expect(
        t.getRect(find.text('Auto')).right,
        greaterThan(t.getRect(find.text('Advanced')).right),
      );
      expect(
        t.getRect(find.text('Auto')).right,
        t.getRect(find.text('Value')).right,
      );
      expect(find.byIcon(LucideIcons.chevronDown), findsOneWidget);
      expect(
        t.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
        .5,
      );
      expect(t.getRect(rows.at(1)).size, peer.size);
      expect(
        t.getRect(rows.last).bottom,
        t.getRect(find.byType(TRDisclosureRow)).bottom,
      );
      expect(
        t.getRect(find.text('Peer')).left,
        t.getRect(find.text('Add')).left,
      );
      expectVerticallyCentered(
        t.getRect(rows.at(1)),
        t.getRect(find.text('Add')),
      );
    },
  );
  for (final density in TRUiDensity.values) {
    for (final direction in TextDirection.values) {
      for (final scale in [1.0, 1.4]) {
        testWidgets(
          'expanded settings retain frame and label rails $density $direction $scale',
          (t) async {
            Widget choice(String label) => TRSelect<int>.controlled(
              label: label,
              inlineValue: true,
              value: 1,
              items: const [TRSelectItem(value: 1, label: 'Yes')],
              onValueChange: (_) {},
            );
            await t.pumpWidget(
              MaterialApp(
                theme: TinyrackTheme.dark(),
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
                          width: 390,
                          child: TRSettingsForm(
                            children: [
                              TRDisclosureRow(
                                defaultOpen: true,
                                label: const Text('Group'),
                                content: TRDividedRows(
                                  children: [
                                    choice('Default'),
                                    const TRTextField(label: 'Folder'),
                                    TRDisclosureButton(
                                      defaultOpen: true,
                                      label: const Text('More'),
                                      content: TRDividedRows(
                                        children: [choice('Tool')],
                                      ),
                                    ),
                                  ],
                                ),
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
            await t.pumpAndSettle();
            final frame = t.getRect(find.byType(TRDisclosureRow));
            final label = t.getRect(find.text('Group'));
            double gap(Rect r) => direction == TextDirection.ltr
                ? r.left - frame.left
                : frame.right - r.right;
            final buttons = find.byType(TextButton);
            expect(buttons, findsNWidgets(2));
            void check() {
              for (final b in [buttons.first, buttons.last]) {
                final rect = t.getRect(b);
                expect(rect.left, frame.left);
                expect(rect.right, frame.right);
              }
              expectEqualGaps([
                gap(label),
                gap(t.getRect(find.byType(TRSeparator).first)),
                for (final s in ['Default', 'Folder', 'More', 'Tool'])
                  gap(t.getRect(find.text(s))),
              ]);
            }

            check();
            final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
            addTearDown(mouse.removePointer);
            await mouse.addPointer();
            final point =
                t.getRect(buttons.first).centerLeft + const Offset(2, 0);
            await mouse.moveTo(point);
            expect(
              t.hitTestOnBinding(point).path.map((e) => e.target),
              contains(t.renderObject(buttons.first)),
            );
            await t.pumpAndSettle();
            check();
            await mouse.down(point);
            await t.pumpAndSettle();
            check();
            await mouse.cancel();
            await t.sendKeyEvent(LogicalKeyboardKey.tab);
            await t.pumpAndSettle();
            check();
          },
        );
      }
    }
  }
  testWidgets('Titled list and embedded rows bound feedback to the trigger', (
    t,
  ) async {
    var taps = 0;
    await t.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.dark(),
        home: Scaffold(
          body: TRListCard(
            header: const Text('Heading'),
            children: [
              TRDisclosureRow(
                label: const Text('Expand'),
                content: TRDividedRows(
                  children: [
                    TRNavigationRow(
                      label: const Text('Nested'),
                      onPressed: () => taps++,
                    ),
                    const TRDisclosureRow(
                      label: Text('More'),
                      content: Text('Detail'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final frames = find.byType(AnimatedContainer);
    void corners(int index, BorderRadius expected) {
      final surface = t.widget<AnimatedContainer>(frames.at(index));
      for (final paint in [surface.decoration, surface.foregroundDecoration]) {
        expect((paint as BoxDecoration).borderRadius, expected);
      }
    }

    final closed = t.getRect(frames.first);
    final bottom = BorderRadius.vertical(
      bottom: Radius.circular(TRRadii.large.x - TRControlMetrics.borderWidth),
    );
    corners(0, bottom);
    await t.tapAt(closed.centerLeft + const Offset(1, 0));
    await t.pumpAndSettle();
    expect(t.getRect(frames.first), closed);
    for (var i = 0; i < 3; i++) {
      corners(i, BorderRadius.zero);
    }
    final embedded = t.getRect(find.byType(TRDividedRows).last);
    final link = t.getRect(frames.at(1));
    expectFullBleed(
      embedded,
      [link, t.getRect(frames.last)],
      [t.getRect(find.byType(TRSeparator))],
    );
    expect(embedded.left, t.getTopLeft(find.text('Expand')).dx);
    await t.tapAt(link.bottomCenter - const Offset(0, 1));
    await t.pumpAndSettle();
    expect(taps, 1);
    await t.tapAt(closed.center);
    await t.pumpAndSettle();
    corners(0, bottom);
    expect(t.getRect(frames.first), closed);
  });
  for (final density in TRUiDensity.values) {
    testWidgets(
      'Settings clip preserves the entire keyboard ring at $density',
      (t) async {
        await t.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            home: Scaffold(
              body: TRUiDensityScope(
                density: density,
                child: const TRSettingsForm(
                  children: [
                    TRDisclosureRow(
                      label: Text('Advanced'),
                      content: Text('Body'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        final row = find.byType(TRDisclosureRow);
        final clip = find
            .ancestor(of: row, matching: find.byType(ClipRRect))
            .first;
        final surface = find
            .descendant(of: row, matching: find.byType(AnimatedContainer))
            .first;
        final outer = t.getRect(clip);
        for (final key in [LogicalKeyboardKey.tab, LogicalKeyboardKey.enter]) {
          await t.sendKeyEvent(key);
          await t.pumpAndSettle();
          final frame = t.widget<AnimatedContainer>(surface);
          final ring = frame.foregroundDecoration! as BoxDecoration;
          expect(ring.border!.top.color, t.element(row).tinyrackTheme.focus);
          final corners = t
              .widget<ClipRRect>(clip)
              .borderRadius
              .resolve(TextDirection.ltr);
          expect(
            ring.borderRadius,
            key == LogicalKeyboardKey.enter
                ? BorderRadius.vertical(top: corners.topLeft)
                : corners,
          );
          expect(
            (frame.decoration! as BoxDecoration).borderRadius,
            ring.borderRadius,
          );
          expect(t.getRect(surface), outer);
          expectVerticallyCentered(outer, t.getRect(find.text('Advanced')));
        }
        expect(find.text('Body'), findsOneWidget);
      },
    );
  }
  for (final direction in TextDirection.values) {
    final ltr = direction == TextDirection.ltr;
    double start(Rect rect) => ltr ? rect.left : rect.right;
    final glyph = ltr ? LucideIcons.chevronRight : LucideIcons.chevronLeft;
    for (final density in TRUiDensity.values) {
      for (final scale in [1.0, 1.8]) {
        testWidgets(
          'Disclosure and link share rails through interaction: $direction $density $scale',
          (t) async {
            await t.pumpWidget(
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
                        child: TRListCard(
                          children: [
                            const TRDisclosureRow(
                              label: Text('Title'),
                              content: Text('Body'),
                            ),
                            TRNavigationRow(
                              label: const Text('Peer'),
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            final row = find.byType(TRDisclosureRow);
            Finder surface(Finder owner) => find.descendant(
              of: owner,
              matching: find.byType(AnimatedContainer),
            );
            final header = surface(row);
            final peer = surface(find.byType(TRNavigationRow));
            final frame = t
                .getRect(find.byType(TRCard))
                .deflate(TRControlMetrics.borderWidth);
            final original = t.getRect(header);
            final title = t.getRect(find.text('Title'));
            final link = t.getRect(peer);
            final arrow = find.descendant(
              of: row,
              matching: find.byType(AnimatedRotation),
            );
            expect(
              find.descendant(of: arrow, matching: find.byIcon(glyph)),
              findsOneWidget,
            );
            final icon = t.getRect(arrow);
            final peerIcon = t.getRect(
              find.descendant(of: peer, matching: find.byIcon(glyph)),
            );
            expect(original.size, link.size);
            expect(start(title), start(t.getRect(find.text('Peer'))));
            expectVerticallyCentered(original, title);
            expectVerticallyCentered(original, icon);
            expect(icon.size, peerIcon.size);
            expect(icon.left, peerIcon.left);
            final colors = t.element(row).tinyrackTheme;
            void verify({
              Color background = Colors.transparent,
              bool focused = false,
              bool open = false,
            }) {
              expect(t.getRect(header), original);
              expect(t.getRect(find.text('Title')), title);
              expect(t.getRect(arrow), icon);
              final paint = t.widget<AnimatedContainer>(header);
              expect((paint.decoration as BoxDecoration).color, background);
              expect(
                (paint.foregroundDecoration as BoxDecoration).border!.top.color,
                focused ? colors.focus : Colors.transparent,
              );
              final rows = [t.getRect(row), t.getRect(peer)];
              expectNoSurfaceOverlap(rows);
              expectFullBleed(
                t
                    .getRect(find.byType(TRCard))
                    .deflate(TRControlMetrics.borderWidth),
                rows,
                [t.getRect(find.byType(TRSeparator))],
              );
              if (!open) {
                expect(rows.last, link);
                expect(
                  t
                      .getRect(find.byType(TRCard))
                      .deflate(TRControlMetrics.borderWidth),
                  frame,
                );
              }
            }

            verify();
            final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
            await mouse.addPointer(location: Offset.zero);
            addTearDown(mouse.removePointer);
            await mouse.moveTo(icon.center);
            await t.pumpAndSettle();
            verify(background: colors.surfaceHover);
            await mouse.down(icon.center);
            await t.pump(const Duration(milliseconds: 150));
            await t.pumpAndSettle();
            verify(background: colors.surfacePressed);
            await mouse.up();
            await t.pumpAndSettle();
            verify(background: colors.surfaceHover, open: true);
            final body = t.getRect(find.text('Body'));
            expect(start(body), start(title));
            expect(body.top, greaterThanOrEqualTo(original.bottom));
            expect(body.bottom, lessThan(t.getRect(row).bottom));
            await mouse.moveTo(Offset.zero);
            await t.tap(find.text('Title'));
            await t.pumpAndSettle();
            verify();
            await t.sendKeyEvent(LogicalKeyboardKey.tab);
            await t.pumpAndSettle();
            verify(background: colors.surfaceHover, focused: true);
          },
        );
      }
    }
    testWidgets(
      'Settings placeholder preserves icon rail, label, description and neighbor: $direction',
      (t) async {
        Future<void> show(bool loading) async {
          await t.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.light(),
              home: Scaffold(
                body: Directionality(
                  textDirection: direction,
                  child: TRSettingsGroup(
                    children: [
                      if (loading)
                        const TRDisclosureRow.placeholder(
                          label: Text('Title'),
                          description: Text('Subtitle'),
                        )
                      else
                        const TRDisclosureRow(
                          label: Text('Title'),
                          description: Text('Subtitle'),
                          content: Text('Body'),
                        ),
                      TRNavigationRow(
                        label: const Text('Peer'),
                        description: const Text('Other'),
                        leading: const Icon(Icons.lock),
                        onPressed: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
        }

        final row = find.byType(TRDisclosureRow);
        final arrow = find.descendant(
          of: row,
          matching: find.byType(AnimatedRotation),
        );
        List<Rect> geometry() => [
          for (final f in [
            row,
            find.text('Title'),
            find.text('Subtitle'),
            arrow,
            find.byType(TRNavigationRow),
          ])
            t.getRect(f),
        ];
        await show(true);
        final loading = geometry();
        expect(loading.first.size, loading.last.size);
        expectVerticallyCentered(loading.first, loading[3]);
        expectEqualGaps([
          loading[1].top - loading.first.top,
          loading.first.bottom - loading[2].bottom,
        ]);
        final rail = start(t.getRect(find.text('Peer')));
        expect(start(loading[1]), rail);
        expect(start(loading[2]), rail);
        await show(false);
        expect(geometry(), loading);
        await t.tap(find.text('Subtitle'));
        await t.pumpAndSettle();
        expect(start(t.getRect(find.text('Body'))), rail);
        expect(geometry().sublist(1, 4), loading.sublist(1, 4));
      },
    );
  }

  for (final density in TRUiDensity.values) {
    testWidgets('Stacked headers keep equal rails at $density and large type', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: TRUiDensityScope(
              density: density,
              child: const MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
                child: Column(
                  children: [
                    TRAccordion(
                      items: [
                        TRAccordionItem(
                          value: 'first',
                          trigger: Text('First'),
                          content: Text('Content'),
                        ),
                        TRAccordionItem(
                          value: 'next',
                          trigger: Text('Next'),
                          content: Text('Other'),
                        ),
                      ],
                    ),
                    TRCollapsible(
                      trigger: Text('Title'),
                      description: Text('Subtitle'),
                      content: Text('Details'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final first = tester.getRect(find.text('First'));
      final next = tester.getRect(find.text('Next'));
      final title = tester.getRect(find.text('Title'));
      final subtitle = tester.getRect(find.text('Subtitle'));
      final row = tester.getRect(find.byType(TRCollapsible));
      final headers = find.byType(TRDisclosureRow);
      final a = tester.getRect(headers.first);
      final b = tester.getRect(headers.last);
      expectVerticallyCentered(a, first);
      expectVerticallyCentered(b, next);
      expectFullBleed(
        tester
            .getRect(find.byType(TRAccordion))
            .deflate(TRControlMetrics.borderWidth),
        [a, b],
        [tester.getRect(find.byType(TRSeparator))],
      );
      expectEqualGaps([title.top - row.top, row.bottom - subtitle.bottom]);
      expect(title.left, first.left);
      expect(subtitle.left, first.left);
      expect(subtitle.height, lessThan(title.height));
      await tester.tapAt(a.topCenter + const Offset(0, 1));
      await tester.pumpAndSettle();
      expect(find.text('Content'), findsOneWidget);
      expect(tester.getRect(find.text('First')), first);
    });
  }
  for (final width in [390.0, 1280.0]) {
    testWidgets('Chat target and detail rail at $width', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(size: Size(width, 800)),
              child: const TRChatToolDisclosure(
                compact: true,
                icon: LucideIcons.terminal,
                label: 'Run',
                status: TRChatToolStatus.succeeded,
                statusLabel: 'Done',
                details: Text('Result'),
              ),
            ),
          ),
        ),
      );
      final row = find.byType(TRChatToolDisclosure);
      final header = tester.getRect(row);
      final label = tester.getRect(find.text('Run'));
      expect(header.height, 44);
      final feedback = tester.getRect(
        find.descendant(of: row, matching: find.byType(AnimatedContainer)),
      );
      expectEqualGaps([
        header.left - feedback.left,
        feedback.right - header.right,
      ]);
      expectEqualGaps([label.top - header.top, header.bottom - label.bottom]);
      await tester.tap(find.text('Run'));
      await tester.pumpAndSettle();
      final details = tester.getRect(find.text('Result'));
      expect(details.left - header.left, 12); // Inset from the group rule.
      expect(label.left - header.left, 24); // After the status rail.
      expect(tester.getRect(row).bottom - details.bottom, 12);
    });
  }
}
