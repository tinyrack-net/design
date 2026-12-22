import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  testWidgets('steps announce as a list with one item per stage', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: TRStepsRoot(
            children: [
              TRStepsItem(
                child: const Column(children: [Text('Where'), Text('Pick')]),
              ),
              TRStepsItem(
                child: const Column(children: [Text('What'), Text('Paste')]),
              ),
            ],
          ),
        ),
      ),
    );

    final list = tester.getSemantics(find.byType(TRStepsRoot));
    expect(list.role, SemanticsRole.list);
    final items = <SemanticsNode>[];
    list.visitChildren((child) {
      items.add(child);
      return true;
    });
    expect(items.map((i) => i.role), [
      SemanticsRole.listItem,
      SemanticsRole.listItem,
    ]);
    // Each stage keeps its own text; no stage absorbs its neighbor, and the
    // decorative numerals stay silent.
    for (final (i, words) in [
      ['Where', 'Pick'],
      ['What', 'Paste'],
    ].indexed) {
      final labels = <String>[];
      items[i].visitChildren((child) {
        labels.add(child.label);
        return true;
      });
      expect(labels, words);
    }
    expect(find.bySemanticsLabel(RegExp(r'^\d$')), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Step')), findsNothing);
    handle.dispose();
  });
}
