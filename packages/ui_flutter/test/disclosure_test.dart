import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    MaterialApp(
      theme: TinyrackTheme.light(),
      home: Scaffold(
        body: Directionality(textDirection: direction, child: child),
      ),
    );

void main() {
  const row = TRDisclosureRow(label: Text('Details'), content: Text('Body'));
  const panel = TRCollapsible(trigger: Text('Panel'), content: Text('Body'));
  for (final (name, child, hint) in <(String, Widget, String)>[
    ('standalone row', row, 'TRDisclosureRow'),
    (
      'padded row',
      const TRDividedRows(
        children: [Padding(padding: EdgeInsets.all(4), child: row)],
      ),
      'TRDisclosureRow',
    ),
    ('panel in card', const TRListCard(children: [panel]), 'TRDisclosureRow'),
    (
      'panel in navigation',
      const TRNavigationGroup(children: [panel]),
      'TRDisclosureRow',
    ),
    (
      'panel in settings',
      const TRSettingsForm(children: [panel]),
      'TRDisclosureRow',
    ),
    (
      'row borrowing outer list',
      const TRNavigationGroup(
        children: [
          TRDisclosureRow(
            defaultOpen: true,
            label: Text('Parent'),
            content: row,
          ),
        ],
      ),
      'TRDisclosureRow',
    ),
    (
      'settings surface in content',
      const TRDisclosureRegion(
        open: true,
        child: TRSettingsForm(children: [row]),
      ),
      'TRDividedRows',
    ),
  ]) {
    testWidgets('Rejects $name with guidance', (t) async {
      final previous = ErrorWidget.builder;
      ErrorWidget.builder = (_) => const SizedBox.shrink();
      try {
        await t.pumpWidget(_host(child));
      } finally {
        ErrorWidget.builder = previous;
      }
      expect(
        t.takeException(),
        isA<AssertionError>().having(
          (e) => e.toString(),
          'message',
          contains(hint),
        ),
      );
    });
  }

  testWidgets(
    'Nested divided rows get their own slots and keys retain open state on reorder',
    (t) async {
      const first = TRDisclosureRow(
        key: ValueKey('first'),
        label: Text('First'),
        content: TRDividedRows(children: [row]),
      );
      const second = TRDisclosureRow(
        key: ValueKey('second'),
        label: Text('Second'),
        content: Text('Other'),
      );
      await t.pumpWidget(_host(const TRListCard(children: [first, second])));
      for (final label in ['First', 'Details']) {
        await t.tap(find.text(label));
        await t.pumpAndSettle();
      }
      final body = t.element(find.text('Body'));
      await t.pumpWidget(_host(const TRListCard(children: [second, first])));
      await t.pumpAndSettle();
      expect(t.element(find.text('Body')), same(body));
      expect(find.text('Other'), findsNothing);
      expect(
        t.getTopLeft(find.text('Second')).dy,
        lessThan(t.getTopLeft(find.text('First')).dy),
      );
    },
  );

  testWidgets('Placeholder is undimmed, inert and skipped with disabled rows', (
    t,
  ) async {
    final changes = <bool>[];
    await t.pumpWidget(
      _host(
        TRSettingsForm(
          children: [
            const TRDisclosureRow.placeholder(label: Text('Loading')),
            TRDisclosureRow(
              label: const Text('Locked'),
              content: const Text('Hidden'),
              enabled: false,
              onOpenChange: changes.add,
            ),
            row,
          ],
        ),
      ),
    );
    final loading = find.text('Loading');
    final flags = t.getSemantics(loading).flagsCollection;
    expect(flags.isButton, isFalse);
    expect(flags.isExpanded, Tristate.none);
    expect(
      t
          .widget<AnimatedOpacity>(
            find
                .ancestor(of: loading, matching: find.byType(AnimatedOpacity))
                .first,
          )
          .opacity,
      1,
    );
    await t.tap(loading, warnIfMissed: false);
    await t.tap(find.text('Locked'));
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('Body'), findsOneWidget);
    expect(find.text('Hidden'), findsNothing);
    expect(changes, isEmpty);
  });

  for (final direction in TextDirection.values) {
    final rtl = direction == TextDirection.rtl;
    testWidgets('Logical arrows set, not toggle, row expansion in $direction', (
      t,
    ) async {
      final changes = <bool>[];
      await t.pumpWidget(
        _host(
          TRNavigationGroup(
            children: [
              TRDisclosureRow(
                label: const Text('Title'),
                content: const Text('Content'),
                onOpenChange: changes.add,
              ),
            ],
          ),
          direction: direction,
        ),
      );
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pumpAndSettle();
      for (final open in [true, false]) {
        final key = open == rtl
            ? LogicalKeyboardKey.arrowLeft
            : LogicalKeyboardKey.arrowRight;
        for (var i = 0; i < 2; i++) {
          await t.sendKeyEvent(key);
          await t.pumpAndSettle();
        }
        expect(find.text('Content'), open ? findsOneWidget : findsNothing);
      }
      expect(changes, [true, false]);
    });
    testWidgets('Custom indicator turns toward content in $direction', (
      t,
    ) async {
      for (final upward in [false, true]) {
        for (final open in [false, true]) {
          await t.pumpWidget(
            _host(
              Center(
                child: TRDisclosureIndicator(open: open, upward: upward),
              ),
              direction: direction,
            ),
          );
          await t.pumpAndSettle();
          expect(
            find.byIcon(
              upward
                  ? LucideIcons.chevronUp
                  : rtl
                  ? LucideIcons.chevronLeft
                  : LucideIcons.chevronRight,
            ),
            findsOneWidget,
          );
          expect(
            t.widget<AnimatedRotation>(find.byType(AnimatedRotation)).turns,
            !open
                ? 0
                : upward
                ? .5
                : rtl
                ? -.25
                : .25,
          );
        }
      }
    });
  }

  for (final button in [false, true]) {
    final name = button ? 'button' : 'row';
    Widget trigger(ValueChanged<bool> onChange, {bool? open}) => button
        ? TRDisclosureButton(
            label: const Text('Details'),
            content: const Text('Body'),
            onOpenChange: onChange,
            open: open,
          )
        : TRListCard(
            children: [
              TRDisclosureRow(
                label: const Text('Details'),
                content: const Text('Body'),
                onOpenChange: onChange,
                open: open,
              ),
            ],
          );
    testWidgets(
      '$name exposes expansion and activates on Enter and Space release',
      (t) async {
        final changes = <bool>[];
        await t.pumpWidget(_host(trigger(changes.add)));
        void verify(bool open) {
          final flags = t.getSemantics(find.text('Details')).flagsCollection;
          expect(flags.isButton, isTrue);
          expect(flags.isExpanded, open ? Tristate.isTrue : Tristate.isFalse);
          expect(find.text('Body'), open ? findsOneWidget : findsNothing);
        }

        verify(false);
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pumpAndSettle();
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await t.pumpAndSettle();
        verify(true);
        await t.sendKeyDownEvent(LogicalKeyboardKey.space);
        await t.pump();
        verify(true);
        expect(changes, [true]);
        await t.sendKeyUpEvent(LogicalKeyboardKey.space);
        await t.pumpAndSettle();
        verify(false);
        expect(changes, [true, false]);
      },
    );
    testWidgets('Controlled $name waits for the owner', (t) async {
      final changes = <bool>[];
      await t.pumpWidget(_host(trigger(changes.add, open: false)));
      for (var i = 0; i < 2; i++) {
        await t.tap(find.text('Details'));
        await t.pumpAndSettle();
        expect(find.text('Body'), findsNothing);
      }
      expect(changes, [true, true]);
      await t.pumpWidget(_host(trigger(changes.add, open: true)));
      await t.pumpAndSettle();
      expect(find.text('Body'), findsOneWidget);
    });
  }

  testWidgets(
    'Region retains content state across animation boundaries and reversals, then unmounts',
    (t) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      Future<void> show(bool open) => t.pumpWidget(
        _host(
          TRDisclosureRegion(
            open: open,
            child: Focus(
              focusNode: focus,
              child: GestureDetector(
                onTap: () {},
                child: StatefulBuilder(
                  builder: (context, setState) => const Text('Content'),
                ),
              ),
            ),
          ),
        ),
      );
      final content = find.text('Content');
      final builder = find.descendant(
        of: find.byType(TRDisclosureRegion),
        matching: find.byType(StatefulBuilder),
      );
      await show(false);
      expect(content, findsNothing);
      await show(true);
      await t.pump(const Duration(milliseconds: 30));
      final state = t.state(builder);
      await t.pumpAndSettle();
      expect(t.state(builder), same(state));
      expect(content.hitTestable(), findsOneWidget);
      expect(find.bySemanticsLabel('Content'), findsOneWidget);
      focus.requestFocus();
      await t.pump();
      expect(focus.hasFocus, isTrue);
      await show(false);
      await t.pump(const Duration(milliseconds: 30));
      expect(t.state(builder), same(state));
      expect(focus.hasFocus, isFalse);
      expect(focus.canRequestFocus, isFalse);
      expect(content.hitTestable(), findsNothing);
      expect(
        t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!
            .toStringDeep(),
        isNot(contains('Content')),
      );
      await show(true);
      await t.pumpAndSettle();
      expect(t.state(builder), same(state));
      expect(focus.canRequestFocus, isTrue);
      await show(false);
      await t.pumpAndSettle();
      expect(state.mounted, isFalse);
      expect(content, findsNothing);
    },
  );
}
