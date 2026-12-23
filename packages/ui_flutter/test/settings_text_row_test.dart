import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'package:tinyrack_ui/src/generated/tokens.g.dart';
import 'support/geometry.dart';

void main() {
  testWidgets(
    'Tab outlines the row; clicking the same editor clears only the ring',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: const Scaffold(
            body: TRSettingsForm(
              children: [
                TRTextField(label: 'First'),
                TRTextarea(label: 'Second'),
              ],
            ),
          ),
        ),
      );
      final fields = find.byType(EditableText);
      Color edge(String label) {
        final row = find
            .ancestor(
              of: find.text(label),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is DecoratedBox &&
                    w.position == DecorationPosition.foreground,
              ),
            )
            .first;
        return (t.widget<DecoratedBox>(row).decoration as BoxDecoration)
            .border!
            .top
            .color;
      }

      final colors = t.element(fields.first).tinyrackTheme;
      await t.tap(fields.first);
      await t.pumpAndSettle();
      expect(edge('First'), Colors.transparent);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pumpAndSettle();
      expect(edge('Second'), colors.focus);
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      await mouse.down(t.getCenter(fields.last));
      await mouse.up();
      await t.pumpAndSettle();
      expect(
        t.widget<EditableText>(fields.last).focusNode.hasPrimaryFocus,
        isTrue,
      );
      expect(edge('Second'), Colors.transparent);
      await t.sendKeyEvent(LogicalKeyboardKey.keyA);
      await t.enterText(fields.last, 'Draft');
      await t.pumpAndSettle();
      expect(edge('Second'), Colors.transparent);
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pumpAndSettle();
      expect(edge('First'), colors.focus);
      await t.tap(find.text('First'));
      await t.pumpAndSettle();
      expect(edge('First'), Colors.transparent);
      expect(find.text('Draft'), findsOneWidget);
    },
  );
  testWidgets(
    'framed and disclosed fields drop the inner edge without flattening standalone search',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: const Scaffold(
            body: Column(
              children: [
                TRTextField(label: 'Standalone'),
                TRCard(
                  child: Row(
                    children: [
                      Expanded(child: TRTextField(label: 'Nested')),
                      Expanded(
                        child: TRTextField(
                          label: 'Search',
                          textInputAction: TextInputAction.search,
                        ),
                      ),
                    ],
                  ),
                ),
                TRCollapsible(
                  defaultOpen: true,
                  trigger: Text('More'),
                  content: TRTextField(label: 'Address'),
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      Color edge(int i) {
        final frame = find
            .descendant(
              of: find.byType(TRTextField).at(i),
              matching: find.byType(AnimatedContainer),
            )
            .first;
        final box =
            t.widget<AnimatedContainer>(frame).foregroundDecoration!
                as BoxDecoration;
        return box.border!.top.color;
      }

      expect(edge(0), isNot(Colors.transparent));
      expect(edge(1), Colors.transparent);
      expect(edge(2), edge(0));
      expect(edge(3), Colors.transparent);
      await t.tap(find.byType(EditableText).last);
      await t.pumpAndSettle();
      expect(edge(3), Colors.transparent);
    },
  );

  testWidgets('textarea moves error emphasis to the whole row', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: const Scaffold(
          body: TRSettingsForm(
            children: [TRTextarea(label: 'Notes', errorText: 'Required')],
          ),
        ),
      ),
    );
    final label = find.text('Notes');
    final colors = t.element(label).tinyrackTheme;
    final frame = find
        .ancestor(
          of: label,
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.position == DecorationPosition.foreground,
          ),
        )
        .first;
    Color edge(Finder finder) =>
        ((t.widget<DecoratedBox>(finder).decoration as BoxDecoration).border!
                as Border)
            .top
            .color;
    expect(t.getRect(frame), t.getRect(find.byType(TRSettingsForm)));
    expect(
      t.getRect(frame).contains(t.getCenter(find.text('Required'))),
      isTrue,
    );
    expect(edge(frame), colors.dangerBorder);
    await t.tap(label);
    await t.pumpAndSettle();
    expect(edge(frame), colors.dangerForeground);
    expect(
      edge(
        find
            .descendant(
              of: find.byType(TRTextarea),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is DecoratedBox &&
                    w.position == DecorationPosition.foreground,
              ),
            )
            .first,
      ),
      Colors.transparent,
    );
  });
  testWidgets('single row follows form validation and focus node replacement', (
    t,
  ) async {
    final form = GlobalKey<FormState>();
    final first = FocusNode();
    final second = FocusNode();
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    Future<void> show(FocusNode node, {bool enabled = true}) async {
      await t.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: Form(
              key: form,
              child: TRSettingsForm(
                children: [
                  TRTextField(
                    label: 'Name',
                    enabled: enabled,
                    focusNode: node,
                    validator: (value) => value!.isEmpty ? 'Required' : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    await show(first);
    final label = find.text('Name');
    final colors = t.element(label).tinyrackTheme;
    final frame = find
        .ancestor(
          of: label,
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.position == DecorationPosition.foreground,
          ),
        )
        .first;
    BoxDecoration box() =>
        t.widget<DecoratedBox>(frame).decoration as BoxDecoration;
    Color edge() => (box().border! as Border).top.color;
    final radius = box().borderRadius! as BorderRadius;
    expect(radius.topLeft, isNot(Radius.zero));
    expect(radius, BorderRadius.all(radius.topLeft));
    expect(edge(), Colors.transparent);
    expect(form.currentState!.validate(), isFalse);
    await t.pumpAndSettle();
    expect(find.text('Required'), findsOneWidget);
    expect(edge(), colors.dangerBorder);
    await t.tap(label);
    await t.pumpAndSettle();
    expect(first.hasPrimaryFocus, isTrue);
    expect(edge(), colors.dangerForeground);
    await t.enterText(find.byType(TRTextField), 'Value');
    expect(form.currentState!.validate(), isTrue);
    await t.pumpAndSettle();
    expect(edge(), Colors.transparent);
    await show(second);
    await t.tap(label);
    await t.pumpAndSettle();
    expect(second.hasPrimaryFocus, isTrue);
    expect(first.hasFocus, isFalse);
    expect(find.text('Value'), findsOneWidget);
    await show(second, enabled: false);
    await t.tap(label);
    await t.pumpAndSettle();
    expect(second.hasFocus, isFalse);
    expect(edge(), Colors.transparent);
  });
  for (final direction in TextDirection.values) {
    testWidgets('settings text rows paint up to the rules: $direction', (
      t,
    ) async {
      final focus = FocusNode();
      final accessory = FocusNode();
      addTearDown(focus.dispose);
      addTearDown(accessory.dispose);
      var actions = 0;
      await t.pumpWidget(
        MaterialApp(
          theme: direction == TextDirection.ltr
              ? TinyrackTheme.light()
              : TinyrackTheme.dark(),
          home: Scaffold(
            body: Directionality(
              textDirection: direction,
              child: TRSettingsForm(
                children: [
                  TRTextField(
                    label: 'Title',
                    placeholder: 'Sample title',
                    focusNode: focus,
                    suffix: IconButton(
                      focusNode: accessory,
                      onPressed: () => actions++,
                      icon: const Icon(Icons.add),
                    ),
                  ),
                  const TRTextField(label: 'Code', invalid: true),
                  const TRTextarea(label: 'Notes'),
                ],
              ),
            ),
          ),
        ),
      );
      final group = find.byType(TRSettingsForm);
      final colors = t.element(group).tinyrackTheme;
      final bounds = t.getRect(group);
      final labels = [
        'Title',
        'Code',
        'Notes',
      ].map((s) => find.text(s)).toList();
      final before = labels.map(t.getRect).toList();
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      await t.tap(labels.first);
      await t.pumpAndSettle();
      expect(focus.hasPrimaryFocus, isTrue);
      Finder paint(int i, {bool border = true}) => find
          .ancestor(
            of: labels[i],
            matching: find.byWidgetPredicate(
              (w) =>
                  w is DecoratedBox &&
                  w.position ==
                      (border
                          ? DecorationPosition.foreground
                          : DecorationPosition.background) &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).borderRadius != null,
            ),
          )
          .first;
      BoxDecoration box(int i, {bool border = true}) =>
          t.widget<DecoratedBox>(paint(i, border: border)).decoration
              as BoxDecoration;
      Color edge(int i) => (box(i).border! as Border).top.color;
      final rows = [for (var i = 0; i < 3; i++) t.getRect(paint(i))];
      expectNoSurfaceOverlap(rows);
      expect(rows.first.top, bounds.top);
      expect(rows.last.bottom, bounds.bottom);
      for (final row in rows) {
        expect(row.width, bounds.width);
      }
      expectEqualGaps([
        rows[1].top - rows.first.bottom,
        rows.last.top - rows[1].bottom,
        TRControlMetrics.borderWidth,
      ]);
      expect(
        box(0).borderRadius,
        BorderRadius.vertical(
          top: (box(2).borderRadius! as BorderRadius).bottomLeft,
        ),
      );
      expect(box(2).borderRadius, isNot(BorderRadius.zero));
      expect(box(1).borderRadius, BorderRadius.zero);
      expect(edge(0), Colors.transparent);
      final editing =
          (direction == TextDirection.ltr
                  ? TRGeneratedColors.light
                  : TRGeneratedColors.dark)
              .surfaceEditing;
      expect(box(0, border: false).color, editing);
      expect(editing, isNot(colors.surface));
      expect(editing, isNot(colors.surfaceMuted));
      expect(editing, isNot(colors.surfaceHover));
      final ink = t.widget<Text>(find.text('Sample title')).style!.color!;
      final levels = [ink.computeLuminance(), editing.computeLuminance()]
        ..sort();
      expect(
        (levels.last + .05) / (levels.first + .05),
        greaterThanOrEqualTo(4.5),
      );
      expect(edge(1), colors.dangerBorder);
      final inner = t.widget<AnimatedContainer>(
        find
            .descendant(
              of: find.byType(TRTextField).last,
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect(
        ((inner.foregroundDecoration! as BoxDecoration).border! as Border)
            .top
            .color,
        Colors.transparent,
      );
      await t.tap(find.byIcon(Icons.add));
      await t.pumpAndSettle();
      expect(actions, 1);
      accessory.requestFocus();
      await t.pumpAndSettle();
      expect(edge(0), Colors.transparent);
      final gap = rows.last.bottomRight - const Offset(10, 5);
      await mouse.moveTo(gap);
      await t.pumpAndSettle();
      expect(box(2, border: false).color, colors.surfaceHover);
      await t.tapAt(gap);
      await t.pumpAndSettle();
      expect(
        t
            .widget<EditableText>(find.byType(EditableText).last)
            .focusNode
            .hasPrimaryFocus,
        isTrue,
      );
      expect(edge(2), Colors.transparent);
      expect(box(2, border: false).color, editing);
      await t.enterText(find.byType(TRTextarea), 'Edited');
      await t.pumpAndSettle();
      expect(find.text('Edited'), findsOneWidget);
      focus.requestFocus();
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pumpAndSettle();
      expect(edge(0), Colors.transparent);
      expect(labels.map(t.getRect), before);
    });
  }
}
