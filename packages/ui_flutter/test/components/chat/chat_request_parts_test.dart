import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'package:tinyrack_ui/src/generated/tokens.g.dart';

import '../../support/geometry.dart';

Widget _app(Widget child, {double width = 420, double screen = 1280}) =>
    MaterialApp(
      theme: TinyrackTheme.dark(),
      home: MediaQuery(
        data: MediaQueryData(size: Size(screen, 900), disableAnimations: true),
        child: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    );

Rect _frame(WidgetTester tester) => tester.getRect(
  find
      .descendant(
        of: find.byType(TRChatRequestCard),
        matching: find.byType(DecoratedBox),
      )
      .first,
);

Rect _row(WidgetTester tester, String label) => tester.getRect(
  find.ancestor(of: find.text(label), matching: find.byType(MouseRegion)).first,
);

void main() {
  for (final dir in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      testWidgets(
        'request heading, body, choice and typed answer rails $dir $density',
        (t) async {
          final other = TextEditingController();
          addTearDown(other.dispose);
          await t.pumpWidget(
            _app(
              Directionality(
                textDirection: dir,
                child: TRUiDensityScope(
                  density: density,
                  child: TRChatRequestCard(
                    icon: LucideIcons.file,
                    eyebrow: 'Step 1 of 3',
                    title: 'Choose',
                    description: 'Choose several',
                    body: TRChatRequestOptions(
                      options: const ['News'],
                      selected: const {},
                      onSelect: (_) {},
                      otherController: other,
                      otherPlaceholder: 'Other',
                    ),
                    secondaryActions: [
                      TRButton(
                        appearance: TRAppearance.ghost,
                        onPressed: () {},
                        child: const Text('Skip'),
                      ),
                    ],
                    actions: [
                      TRButton(onPressed: () {}, child: const Text('Next')),
                    ],
                  ),
                ),
              ),
              width: 320,
              screen: 390,
            ),
          );
          double start(Rect r) => dir == TextDirection.ltr ? r.left : r.right;
          Rect text(String s) => t.getRect(find.text(s));
          final label = text('News');
          expect(start(text('Other')), closeTo(start(label), .01));
          final frame = find
              .descendant(
                of: find.byType(TRTextField),
                matching: find.byType(AnimatedContainer),
              )
              .first;
          final resting = t.getRect(frame);
          final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
          await mouse.addPointer(location: resting.center);
          addTearDown(mouse.removePointer);
          await t.pumpAndSettle();
          void checkInsets() {
            final surface = t.getRect(frame);
            final editor = t.getRect(find.byType(EditableText));
            expect(surface, resting);
            expectEqualGaps([
              editor.left - surface.left,
              surface.right - editor.right,
            ]);
            expectVerticallyCentered(surface, editor);
          }

          checkInsets();
          await t.enterText(find.byType(EditableText), 'Typed');
          await t.pumpAndSettle();
          checkInsets();
          expect(
            start(t.getRect(find.byType(EditableText))),
            closeTo(start(label), .01),
          );
          expect(start(text('Skip')), closeTo(start(text('Choose')), .01));
          expect(start(text('Choose several')), start(text('Choose')));
          expect(
            text('Choose').top - text('Step 1 of 3').bottom,
            TRSpacing.small,
          );
          expect(
            text('Choose several').top - text('Choose').bottom,
            TRSpacing.small,
          );
          expect(
            _row(t, 'News').top - text('Choose several').bottom,
            TRSpacing.small,
          );
          expect(
            t.getRect(find.widgetWithText(TRButton, 'Next')).height,
            TRControlMetrics.heightOf(
              TRUiDensityScope.resolveSize(t.element(find.text('Next')), null),
            ),
          );
        },
      );
    }
  }

  testWidgets('every part of the card shares one text rail', (tester) async {
    final other = TextEditingController();
    addTearDown(other.dispose);
    await tester.pumpWidget(
      _app(
        TRChatRequestCard(
          icon: LucideIcons.messageCircleQuestionMark,
          title: 'Which emails?',
          header: TRChatRequestSteps(
            count: 2,
            current: 0,
            onSelect: (_) {},
            semanticLabels: const ['Which emails?', 'How to deliver?'],
            label: '1 of 2',
          ),
          body: TRChatRequestOptions(
            options: const ['Shopping', 'Newsletters'],
            selected: const {},
            onSelect: (_) {},
            multiple: true,
            otherController: other,
            otherPlaceholder: 'Something else',
          ),
          secondaryActions: [
            TRButton(
              appearance: TRAppearance.ghost,
              onPressed: () {},
              child: const Text('Skip'),
            ),
          ],
          actions: [TRButton(onPressed: () {}, child: const Text('Next'))],
        ),
      ),
    );
    final frame = _frame(tester);
    final title = tester.getRect(find.text('Which emails?'));
    final rail = title.left;
    expect(rail - frame.left, greaterThanOrEqualTo(TRSpacing.medium));
    // The first step circle is painted on the rail, its hit target bleeds.
    final circle = tester.getRect(
      find
          .descendant(
            of: find.byType(TRChatRequestSteps),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    expect(circle.left, closeTo(rail, .01));
    // Glyphs and the pencil share one icon rail; labels start after it.
    const iconRail = TRGeneratedControlMetrics.lgIconSize;
    for (final label in ['Shopping', 'Newsletters']) {
      expect(
        tester.getRect(find.text(label)).left,
        closeTo(rail + iconRail + TRSpacing.small, .01),
      );
    }
    expect(
      tester.getRect(find.byIcon(LucideIcons.pencil)).center.dx,
      closeTo(rail + iconRail / 2, .01),
    );
    // Hover ink bleeds into the card inset by the row inset, symmetrically.
    final row = _row(tester, 'Shopping');
    expect(row.left, closeTo(rail - chatRequestRowInset, .01));
    expect(
      row.right,
      closeTo(frame.right - rail + frame.left + chatRequestRowInset, .01),
    );
    // The footer: skip at the start, the primary action at the end.
    final skip = tester.getRect(find.byType(TRButton).first);
    final next = tester.getRect(find.byType(TRButton).last);
    expect(row.top - title.bottom, TRSpacing.small);
    expect(
      skip.top - tester.getBottomLeft(find.byType(TRChatRequestOptions)).dy,
      TRSpacing.medium,
    );
    // Leave room inside the border even when keyboard focus paints outside.
    // The borderless label shares the title rail exactly.
    expect(
      skip.left - frame.left,
      greaterThan(
        TRControlMetrics.focusOffset +
            TRControlMetrics.focusWidth +
            TRControlMetrics.borderWidth,
      ),
    );
    expect(tester.getRect(find.text('Skip')).left, closeTo(rail, .01));
    expect(next.right, closeTo(frame.right - (rail - frame.left), .01));
    expect(next.top, closeTo(skip.top, .01));
  });

  testWidgets('option rows are equal, centered and evenly spaced', (
    tester,
  ) async {
    for (final (screen, height) in [
      (1280.0, TRGeneratedControlMetrics.mdHeight),
      (390.0, TRGeneratedControlMetrics.xlHeight),
    ]) {
      await tester.pumpWidget(
        _app(
          screen: screen,
          TRChatRequestOptions(
            options: const ['One', 'Two', 'Three'],
            selected: const {1},
            onSelect: (_) {},
          ),
        ),
      );
      final rows = [
        for (final l in ['One', 'Two', 'Three']) _row(tester, l),
      ];
      for (final row in rows) {
        expect(row.height, closeTo(height, .01));
      }
      expectEqualGaps([
        for (var i = 1; i < rows.length; i++) rows[i].top - rows[i - 1].top,
      ]);
      for (final label in ['One', 'Two', 'Three']) {
        expectVerticallyCentered(
          _row(tester, label),
          tester.getRect(find.text(label)),
        );
      }
    }
  });

  testWidgets(
    'scaled RTL options grow without moving on hover, press or focus',
    (tester) async {
      const label = 'A long option that wraps over several lines';
      await tester.pumpWidget(
        _app(
          width: 280,
          screen: 390,
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(1.5)),
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: TRChatRequestOptions(
                  options: const [label, 'Next'],
                  selected: const {0},
                  onSelect: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      final row = _row(tester, label);
      expect(row.height, greaterThan(_row(tester, 'Next').height));
      expect(row.bottom, _row(tester, 'Next').top);
      expect(
        row.right - tester.getRect(find.text(label)).right,
        chatRequestRowInset +
            TRGeneratedControlMetrics.lgIconSize +
            TRSpacing.small,
      );
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      await mouse.moveTo(row.center);
      await tester.pumpAndSettle();
      expect(_row(tester, label), row);
      await mouse.down(row.center);
      await tester.pumpAndSettle();
      expect(_row(tester, label), row);
      await mouse.up();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(_row(tester, label), row);
    },
  );

  testWidgets('a long option wraps inside its row and keeps the glyph on the '
      'first line block', (tester) async {
    const long =
        'Include every newsletter, digest and promotional mail that I have '
        'not opened in the last three months';
    await tester.pumpWidget(
      _app(
        width: 280,
        TRChatRequestOptions(
          options: const [long, 'Short'],
          selected: const {},
          onSelect: (_) {},
        ),
      ),
    );
    final text = tester.renderObject<RenderParagraph>(find.text(long));
    expect(text.didExceedMaxLines, isFalse);
    final row = _row(tester, long);
    final label = tester.getRect(find.text(long));
    expect(label.right, lessThanOrEqualTo(row.right));
    expect(row.height, greaterThan(_row(tester, 'Short').height));
    expect(tester.takeException(), isNull);
  });

  testWidgets('options answer by tap, keyboard and accessibility', (
    tester,
  ) async {
    final taps = <int>[];
    await tester.pumpWidget(
      _app(
        TRChatRequestOptions(
          options: const ['Tea', 'Coffee'],
          selected: const {0},
          onSelect: taps.add,
        ),
      ),
    );
    await tester.tap(find.text('Coffee'));
    expect(taps, [1]);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(taps, [1, 0]);
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.text('Tea')),
      matchesSemantics(
        label: 'Tea',
        isButton: true,
        hasCheckedState: true,
        isChecked: true,
        isInMutuallyExclusiveGroup: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('disabled options do not answer', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(
      _app(
        TRChatRequestOptions(
          options: const ['Tea'],
          selected: const {},
          onSelect: taps.add,
          enabled: false,
        ),
      ),
    );
    await tester.tap(find.text('Tea'));
    expect(taps, isEmpty);
  });

  testWidgets('step tabs move between questions and mark answers', (
    tester,
  ) async {
    final selected = <int>[];
    await tester.pumpWidget(
      _app(
        TRChatRequestSteps(
          count: 3,
          current: 1,
          answered: const {0},
          onSelect: selected.add,
          semanticLabels: const ['First', 'Second', 'Third'],
          label: '2 of 3',
        ),
      ),
    );
    expect(find.byIcon(LucideIcons.check), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Third'));
    await tester.tap(find.bySemanticsLabel('First'));
    expect(selected, [2, 0]);
    final strip = tester.getRect(find.byType(TRChatRequestSteps));
    expect(strip.height, TRGeneratedControlMetrics.mdHeight);
    final tabs = [
      for (final l in ['First', 'Second', 'Third'])
        tester.getRect(find.bySemanticsLabel(l)),
    ];
    expectEqualGaps([
      for (var i = 1; i < tabs.length; i++) tabs[i].left - tabs[i - 1].left,
    ]);
    expectVerticallyCentered(strip, tester.getRect(find.text('2 of 3')));
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Second')),
      isSemantics(isSelected: true, isButton: true, label: 'Second'),
    );
    handle.dispose();
  });
}
