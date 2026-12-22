import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

Widget _app(TextDirection direction, Widget child, {double scale = 1}) =>
    MaterialApp(
      theme: TinyrackTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: Directionality(textDirection: direction, child: child),
          ),
        ),
      ),
    );

class _Focus extends FocusNode {
  bool get listening => hasListeners;
}

void main() {
  testWidgets(
    'Tab skips disabled and loading commands without skipping the next action',
    (t) async {
      final start = FocusNode();
      final end = FocusNode();
      addTearDown(start.dispose);
      addTearDown(end.dispose);
      await t.pumpWidget(
        _app(
          TextDirection.ltr,
          Column(
            children: [
              TRButton(
                focusNode: start,
                onPressed: () {},
                child: const Text('Start'),
              ),
              const TRButton(onPressed: null, child: Text('Disabled')),
              TRIconButton(
                icon: const Icon(Icons.add),
                label: 'Adding',
                loading: true,
                onPressed: () {},
              ),
              TRButton(
                focusNode: end,
                onPressed: () {},
                child: const Text('End'),
              ),
            ],
          ),
        ),
      );
      start.requestFocus();
      await t.pump();
      expect(start.hasFocus, isTrue);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      expect(end.hasFocus, isTrue);
    },
  );
  testWidgets(
    'textarea follows a replacement focus node and detaches the old listener',
    (t) async {
      final old = _Focus();
      final next = FocusNode();
      addTearDown(old.dispose);
      addTearDown(next.dispose);
      Widget app(FocusNode node) => _app(
        TextDirection.ltr,
        Column(
          children: [
            const TRTextField(),
            TRTextarea(focusNode: node),
          ],
        ),
      );
      await t.pumpWidget(app(old));
      await t.pumpWidget(app(next));
      final frame = find.descendant(
        of: find.byType(TRTextarea),
        matching: find.byType(AnimatedContainer),
      );
      Color border() =>
          (t.widget<AnimatedContainer>(frame).foregroundDecoration!
                  as BoxDecoration)
              .border!
              .top
              .color;
      final resting = border();
      await t.tap(find.byType(EditableText).first);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pumpAndSettle();
      expect(next.hasFocus, isTrue);
      expect(border(), isNot(resting));
      await t.pumpWidget(const SizedBox.shrink());
      expect(old.listening, isFalse);
    },
  );
  testWidgets(
    'loading releases focus and restores traversal after completion',
    (t) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      Widget app(bool loading) => _app(
        TextDirection.ltr,
        TRButton(
          focusNode: node,
          loading: loading,
          onPressed: () {},
          child: const Text('Save'),
        ),
      );
      await t.pumpWidget(app(false));
      node.requestFocus();
      await t.pump();
      expect(node.hasFocus, isTrue);
      await t.pumpWidget(app(true));
      await t.pump();
      expect(node.hasFocus, isFalse);
      expect(node.canRequestFocus, isFalse);
      await t.pumpWidget(app(false));
      await t.pumpAndSettle();
      node.requestFocus();
      await t.pump();
      expect(node.hasFocus, isTrue);
    },
  );
  for (final direction in TextDirection.values) {
    for (final size in TRUiSize.values) {
      testWidgets(
        'textarea text and next action stay on their rails through Tab $direction $size',
        (t) async {
          await t.pumpWidget(
            _app(
              direction,
              Column(
                children: [
                  TRTextField(uiSize: size, initialValue: 'Title'),
                  TRTextarea(uiSize: size, minLines: 4, initialValue: 'Notes'),
                  TRButton(onPressed: () {}, child: const Text('Done')),
                ],
              ),
              scale: 1.5,
            ),
          );
          await t.pumpAndSettle();
          final field = find.byType(EditableText).first;
          final area = find.byType(EditableText).last;
          final frame = find.byType(TRTextarea);
          final initial = t.getRect(area);
          final surface = t.getRect(frame);
          final button = t.getRect(find.byType(TRButton));
          await t.tap(field);
          await t.pumpAndSettle();
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pumpAndSettle();
          expect(t.widget<EditableText>(area).focusNode.hasFocus, isTrue);
          expect(t.getRect(frame), surface);
          expect(t.getRect(area), initial);
          expect(t.getRect(find.byType(TRButton)), button);
          expect(initial.left, t.getRect(field).left);
          expect(initial.right, t.getRect(field).right);
        },
      );
      testWidgets('loading uses the leading icon slot $direction $size', (
        t,
      ) async {
        Widget sample(bool loading) => _app(
          direction,
          Row(
            children: [
              TRButton(
                uiSize: size,
                loading: loading,
                leading: const Icon(Icons.save),
                onPressed: () {},
                child: const Text('Save'),
              ),
              TRIconButton(
                uiSize: size,
                loading: loading,
                icon: const Icon(Icons.add),
                label: 'New',
                onPressed: () {},
              ),
            ],
          ),
        );
        await t.pumpWidget(sample(false));
        final icon = t.getRect(find.byIcon(Icons.save));
        final next = t.getRect(find.byType(TRIconButton));
        final glyph = t.getRect(find.byIcon(Icons.add));
        await t.pumpWidget(sample(true));
        await t.pump(const Duration(milliseconds: 300));
        expect(t.getRect(find.byType(TRIconButton)), next);
        expect(t.getRect(find.byType(TRSpinner).first), icon);
        expect(t.getRect(find.byType(TRSpinner).last), glyph);
      });
      testWidgets('switch moves from logical start to end $direction $size', (
        t,
      ) async {
        const thumb = ValueKey('thumb');
        await t.pumpWidget(
          _app(
            direction,
            TRUiDensityScope(
              controlSize: size,
              child: TRSwitch(thumbKey: thumb, onCheckedChange: (_) {}),
            ),
          ),
        );
        final track = find
            .descendant(
              of: find.byType(TRSwitch),
              matching: find.byType(AnimatedContainer),
            )
            .first;
        final frame = t.getRect(track);
        for (final checked in [false, true]) {
          final dot = t.getRect(find.byKey(thumb));
          final right = checked == (direction == TextDirection.ltr);
          expectEqualGaps([
            dot.top - frame.top,
            frame.bottom - dot.bottom,
            right ? frame.right - dot.right : dot.left - frame.left,
          ]);
          await t.tap(find.byType(TRSwitch));
          await t.pumpAndSettle();
        }
      });
    }
    testWidgets('wrapped editor actions preserve their gap $direction', (
      t,
    ) async {
      Future<List<Rect>> actions(double width) async {
        t.view.physicalSize = Size(width, 600);
        await t.pumpWidget(
          _app(
            direction,
            TREditor(
              title: const Text('Edit'),
              content: const Text('Draft'),
              cancelLabel: 'Cancel',
              primaryAction: TRButton(
                onPressed: () {},
                child: const Text('Save'),
              ),
            ),
            scale: 1.5,
          ),
        );
        await t.pumpAndSettle();
        return [
          for (final e in find.byType(TRButton).evaluate())
            t.getRect(find.byWidget(e.widget)),
        ];
      }

      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final row = await actions(640);
      final stack = await actions(300);
      expectNoSurfaceOverlap(stack);
      expectEqualGaps([
        direction == TextDirection.ltr
            ? row.last.left - row.first.right
            : row.first.left - row.last.right,
        stack.last.top - stack.first.bottom,
      ]);
    });
  }
}
