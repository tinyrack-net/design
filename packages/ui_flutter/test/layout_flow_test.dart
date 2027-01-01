import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

Rect _face(WidgetTester tester, int index) => tester.getRect(
  find
      .descendant(
        of: find.byType(TRButton).at(index),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is AnimatedContainer && widget.decoration is BoxDecoration,
        ),
      )
      .first,
);

void main() {
  test('layout gap defaults', () {
    expect(TRLayoutGap.section, 16);
    expect(TRLayoutGap.field, 16);
    expect(TRLayoutGap.group, 12);
    expect(TRLayoutGap.heading, 8);
    expect(TRLayoutGap.action, 8);
  });

  for (final density in TRUiDensity.values) {
    for (final direction in TextDirection.values) {
      for (final scale in [1.0, 2.0]) {
        final scenario = '$density $direction ${scale}x';
        Widget app(double width, Widget child) => MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: TRUiDensityScope(
              density: density,
              child: Directionality(
                textDirection: direction,
                child: MediaQuery.withClampedTextScaling(
                  minScaleFactor: scale,
                  maxScaleFactor: scale,
                  child: Center(
                    child: SizedBox(width: width, child: child),
                  ),
                ),
              ),
            ),
          ),
        );

        testWidgets('page groups separate independent headings: $scenario', (
          tester,
        ) async {
          Widget section(String title) => TRFlowColumn.group(
            children: [
              TRSectionHeader(title: title),
              TRSettingsForm(children: [TRTextField(label: title)]),
            ],
          );
          await tester.pumpWidget(
            app(
              320,
              TRFlowColumn.pageGroups(
                children: [section('Task'), section('Time')],
              ),
            ),
          );
          final gapTokens = TRSpacing.of(
            tester.element(find.byType(TRFlowColumn).first),
          );
          final frames = find.byType(TRSettingsForm);
          final headers = find.byType(TRSectionHeader);
          final first = tester.getRect(frames.first);
          final next = tester.getRect(headers.last);
          final page = tester.getRect(find.byType(TRFlowColumn).first);
          expectEqualGaps([next.top - first.bottom, gapTokens.xl]);
          expectEqualGaps([
            first.top - tester.getBottomLeft(headers.first).dy,
            tester.getTopLeft(frames.last).dy - next.bottom,
            gapTokens.md,
          ]);
          expect(next.top - first.bottom, greaterThan(gapTokens.lg));
          expect(page.top, tester.getTopLeft(headers.first).dy);
          expect(page.bottom, tester.getBottomLeft(frames.last).dy);
        });
        testWidgets('nested flows own only their adjacent gaps: $scenario', (
          tester,
        ) async {
          Widget button(String label) =>
              TRButton(onPressed: () {}, child: Text(label));

          await tester.pumpWidget(
            app(
              320,
              TRFlowColumn.sections(
                children: [
                  TRFlowColumn.fields(
                    children: [
                      TRFlowColumn.group(
                        children: [
                          TRFlowColumn.related(
                            children: [button('Add'), button('Edit')],
                          ),
                          button('Copy'),
                        ],
                      ),
                      button('Reset'),
                    ],
                  ),
                  button('Save'),
                ],
              ),
            ),
          );
          final gapTokens = TRSpacing.of(
            tester.element(find.byType(TRFlowColumn).first),
          );
          final faces = [for (var i = 0; i < 5; i++) _face(tester, i)];
          expectNoSurfaceOverlap(faces);
          final gaps = [gapTokens.sm, gapTokens.md, gapTokens.lg, gapTokens.lg];
          for (final (i, gap) in gaps.indexed) {
            expectEqualGaps([gap, faces[i + 1].top - faces[i].bottom]);
          }
          final frame = tester.getRect(find.byType(TRFlowColumn).first);
          expect(frame.width, 320);
          expect(frame.top, faces.first.top);
          expect(frame.bottom, faces.last.bottom);
          for (final face in faces) {
            expect(face.left, frame.left);
            expect(face.right, frame.right);
          }
        });

        testWidgets('actions wrap at start and keep their size: $scenario', (
          tester,
        ) async {
          final focus = FocusNode();
          addTearDown(focus.dispose);
          final actions = TRActionGroup(
            children: [
              TRButton(
                focusNode: focus,
                onPressed: () {},
                child: const Text('Go'),
              ),
              TRButton(onPressed: () {}, child: const Text('No')),
              TRButton(onPressed: () {}, child: const Text('OK')),
            ],
          );
          List<Rect> faces() => [for (var i = 0; i < 3; i++) _face(tester, i)];
          final rtl = direction == TextDirection.rtl;
          double start(Rect face) => rtl ? face.right : face.left;
          double gap(Rect a, Rect b) =>
              rtl ? a.left - b.right : b.left - a.right;

          await tester.pumpWidget(app(700, actions));
          final gapTokens = TRSpacing.of(
            tester.element(find.byType(TRActionGroup)),
          );
          final wide = faces();
          expectEqualGaps([
            gapTokens.sm,
            gap(wide[0], wide[1]),
            gap(wide[1], wide[2]),
          ]);
          // Leave slack to distinguish start alignment from center or end.
          final width = wide[0].width + wide[1].width + gapTokens.sm + 4;
          await tester.pumpWidget(app(width, actions));
          await tester.pumpAndSettle();
          final frame = tester.getRect(find.byType(TRActionGroup));
          final resting = faces();
          final [first, second, last] = resting;
          expect(first.top, frame.top);
          expect(second.top, first.top);
          expect(start(first), start(frame));
          expect(start(last), start(frame));
          expect(last.bottom, frame.bottom);
          expectEqualGaps([
            gapTokens.sm,
            gap(first, second),
            last.top - first.bottom,
            last.top - second.bottom,
          ]);
          expect(resting.map((r) => r.size), wide.map((r) => r.size));

          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          expect(focus.hasFocus, isTrue);
          expect(faces(), resting);

          final mouse = await tester.createGesture(
            kind: PointerDeviceKind.mouse,
          );
          await mouse.addPointer();
          addTearDown(mouse.removePointer);
          await mouse.moveTo(first.center);
          await tester.pumpAndSettle();
          expect(faces(), resting);
          await mouse.down(first.center);
          await tester.pumpAndSettle();
          // The pressed face may translate; its neighbors must not move.
          final pressed = faces();
          expect(pressed.first.size, first.size);
          expect(pressed.skip(1), resting.skip(1));
          expect(tester.getRect(find.byType(TRActionGroup)), frame);
          await mouse.up();
          await tester.pumpAndSettle();
          expect(faces(), resting);
        });
      }
    }
  }
}
