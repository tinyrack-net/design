import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _app(Widget strip, TextDirection direction, {double width = 760}) =>
    MaterialApp(
      theme: TinyrackTheme.light(),
      home: Directionality(
        textDirection: direction,
        child: Center(
          child: SizedBox(width: width, child: strip),
        ),
      ),
    );

FocusNode _node(WidgetTester t, String label) =>
    Focus.of(t.element(find.text(label)));

Future<void> _key(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyEvent(key);
  await t.pumpAndSettle();
}

void main() {
  for (final pills in [false, true]) {
    final kind = pills ? 'pills' : 'tabs';
    for (final direction in TextDirection.values) {
      final rtl = direction == TextDirection.rtl;
      final next = rtl
          ? LogicalKeyboardKey.arrowLeft
          : LogicalKeyboardKey.arrowRight;
      final back = rtl
          ? LogicalKeyboardKey.arrowRight
          : LogicalKeyboardKey.arrowLeft;
      testWidgets(
        '$kind $direction: arrows loop over enabled tabs, Enter selects',
        (t) async {
          final selected = <String>[];
          const tabs = [
            TRTabsTab(value: 'a', label: 'A'),
            TRTabsTab(value: 'b', label: 'B', disabled: true),
            TRTabsTab(value: 'c', label: 'C'),
            TRTabsTab(value: 'd', label: 'D'),
          ];
          await t.pumpWidget(
            _app(
              pills
                  ? TRTabs.pills(tabs: tabs, onValueChange: selected.add)
                  : TRTabs(tabs: tabs, onValueChange: selected.add),
              direction,
            ),
          );
          await _key(t, LogicalKeyboardKey.tab);
          expect(_node(t, 'A').hasPrimaryFocus, isTrue);
          _node(t, 'B').requestFocus();
          await t.pumpAndSettle();
          expect(_node(t, 'A').hasPrimaryFocus, isTrue);
          expect(
            t.getSemantics(find.text('B')),
            matchesSemantics(
              label: 'B',
              isButton: true,
              hasEnabledState: true,
              hasSelectedState: true,
            ),
          );
          await _key(t, back);
          expect(_node(t, 'D').hasPrimaryFocus, isTrue);
          await _key(t, next);
          expect(_node(t, 'A').hasPrimaryFocus, isTrue);
          await _key(t, next);
          expect(_node(t, 'C').hasPrimaryFocus, isTrue);
          expect(selected, isEmpty);
          expect(
            t.getSemantics(find.text('C')),
            isSemantics(isFocused: true, isSelected: false),
          );
          await _key(t, LogicalKeyboardKey.enter);
          expect(selected, ['c']);
          expect(t.getSemantics(find.text('C')), isSemantics(isSelected: true));
          await _key(t, back);
          expect(_node(t, 'A').hasPrimaryFocus, isTrue);
        },
      );
      testWidgets('$kind $direction: reveal a distant enabled tab', (t) async {
        final tabs = [
          const TRTabsTab(value: 'a', label: 'A'),
          for (var i = 0; i < 12; i++)
            TRTabsTab(value: '$i', label: 'Blocked $i', disabled: true),
          const TRTabsTab(value: 'z', label: 'Z'),
        ];
        await t.pumpWidget(
          _app(
            pills ? TRTabs.pills(tabs: tabs) : TRTabs(tabs: tabs),
            direction,
            width: 240,
          ),
        );
        await _key(t, LogicalKeyboardKey.tab);
        await _key(t, next);
        expect(find.text('Z').hitTestable(), findsOneWidget);
        expect(_node(t, 'Z').hasPrimaryFocus, isTrue);
        await _key(t, back);
        expect(find.text('A').hitTestable(), findsOneWidget);
        expect(_node(t, 'A').hasPrimaryFocus, isTrue);
      });
    }
    testWidgets(
      '$kind: Tab reaches close independently; activation never selects',
      (t) async {
        final calls = <String>[];
        final tabs = [
          TRTabsTab(
            value: 'a',
            label: 'A',
            onClose: () => calls.add('close'),
            closeLabel: 'Close A',
          ),
          const TRTabsTab(value: 'b', label: 'B', disabled: true),
          const TRTabsTab(value: 'c', label: 'C'),
        ];
        await t.pumpWidget(
          _app(
            pills
                ? TRTabs.pills(tabs: tabs, onValueChange: calls.add)
                : TRTabs(
                    tabs: tabs,
                    onValueChange: calls.add,
                    dragConfiguration: TRTabsDragConfiguration(
                      groupId: 'g',
                      onDrop: (_) => calls.add('drop'),
                    ),
                  ),
            TextDirection.ltr,
          ),
        );
        await _key(t, LogicalKeyboardKey.tab);
        await _key(t, LogicalKeyboardKey.tab);
        expect(
          primaryFocus!.context!.findAncestorWidgetOfExactType<TRIconButton>(),
          isNotNull,
        );
        expect(
          t.getSemantics(find.bySemanticsLabel('Close A')),
          isSemantics(isFocusable: true, hasTapAction: true),
        );
        expect(t.getSemantics(find.text('A')), isSemantics(isFocused: false));
        await _key(t, LogicalKeyboardKey.enter);
        await _key(t, LogicalKeyboardKey.space);
        expect(calls, ['close', 'close']);
        await _key(t, LogicalKeyboardKey.tab);
        expect(_node(t, 'C').hasPrimaryFocus, isTrue);
      },
    );
  }
}
