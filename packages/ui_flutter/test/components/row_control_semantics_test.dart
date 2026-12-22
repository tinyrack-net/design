import 'dart:ui' show CheckedState, Tristate;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _host(TRNavigationRow child) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(body: TRSettingsGroup(children: [child])),
);

void main() {
  testWidgets('a disabled trailing switch keeps its own name and leaves the '
      'row its text', (tester) async {
    final handle = tester.ensureSemantics();
    var opened = 0;
    await tester.pumpWidget(
      _host(
        TRNavigationRow(
          label: const Text('Browser'),
          description: const Text('Unavailable'),
          disclosure: false,
          onPressed: () => opened++,
          trailing: TRSwitch(
            checked: true,
            disabled: true,
            semanticLabel: 'Use Browser',
            onCheckedChange: (_) {},
          ),
        ),
      ),
    );

    final row = tester.getSemantics(find.text('Browser')).getSemanticsData();
    expect(row.label, 'Browser\nUnavailable');
    expect(row.flagsCollection.isButton, isTrue);
    expect(row.hasAction(SemanticsAction.tap), isTrue);

    final toggle = tester
        .getSemantics(find.bySemanticsLabel('Use Browser'))
        .getSemanticsData();
    expect(toggle.flagsCollection.isToggled, isNot(Tristate.none));
    expect(toggle.label, 'Use Browser');
    expect(toggle.hasAction(SemanticsAction.tap), isFalse);
    handle.dispose();
  });

  testWidgets('a leading checkbox does not announce its check mark', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        TRNavigationRow.staticContent(
          leading: TRCheckbox(
            checked: true,
            semanticLabel: 'notes',
            onCheckedChange: (_) {},
          ),
          label: const Text('notes'),
          description: const Text('uvx mcp-notes'),
        ),
      ),
    );
    final data = tester
        .getSemantics(find.bySemanticsLabel(RegExp('^notes')))
        .getSemanticsData();
    expect(data.label, isNot(contains('✓')));
    expect(data.flagsCollection.isChecked, CheckedState.isTrue);
    handle.dispose();
  });
}
