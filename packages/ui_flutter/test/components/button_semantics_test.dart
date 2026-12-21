import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(body: child),
);

/// The semantics node that carries the button flag and tap action.
SemanticsNode _buttonNode(WidgetTester tester, Finder finder) {
  final node = tester.getSemantics(finder);
  SemanticsNode? found;
  void visit(SemanticsNode n) {
    final data = n.getSemanticsData();
    if (found == null && data.flagsCollection.isButton) found = n;
    n.visitChildren((c) {
      visit(c);
      return true;
    });
  }

  visit(node);
  return found ?? node;
}

void main() {
  testWidgets('undimmed disabled icon has no tap action', (tester) async {
    final handle = tester.ensureSemantics();
    for (final dim in [true, false]) {
      await tester.pumpWidget(
        _app(
          TRIconButton(
            label: 'Edit',
            icon: const Icon(Icons.edit),
            onPressed: null,
            dimWhenDisabled: dim,
            appearance: TRAppearance.ghost,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byType(TRIconButton);
      final fade = find.descendant(
        of: button,
        matching: find.byType(AnimatedOpacity),
      );
      expect(
        tester.widget<AnimatedOpacity>(fade.first).opacity,
        dim ? lessThan(1.0) : equals(1.0),
      );
      expect(
        _buttonNode(
          tester,
          button,
        ).getSemanticsData().hasAction(SemanticsAction.tap),
        isFalse,
      );
    }
    handle.dispose();
  });

  testWidgets('icon button names its own button node inside a header', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        TRPaneHeader(
          title: const TRText.inherit('Settings'),
          leading: TRIconButton(
            label: 'Open navigation',
            icon: const Icon(Icons.menu),
            onPressed: () {},
          ),
        ),
      ),
    );

    // A screen reader announces the button node. The label used to sit on a
    // wrapper that merged into the header, leaving the button unnamed and
    // the header announced as "Open navigation Settings".
    final button = _buttonNode(tester, find.byType(TRIconButton));
    final data = button.getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.label, 'Open navigation');
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    expect(find.bySemanticsLabel('Settings'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a loading icon button announces its loading label once', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        TRIconButton(
          label: 'Send',
          loadingLabel: 'Sending',
          loading: true,
          icon: const Icon(Icons.send),
          onPressed: () {},
        ),
      ),
    );

    final data = _buttonNode(
      tester,
      find.byType(TRIconButton),
    ).getSemanticsData();
    expect(data.label, 'Sending');
    // The loading state is in the label; repeating it as the value made
    // screen readers say "Sending Sending".
    expect(data.value, isEmpty);
    handle.dispose();
  });

  testWidgets('a text button keeps its visible label as its name', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(TRButton(onPressed: () {}, child: const Text('Save'))),
    );

    final data = _buttonNode(tester, find.byType(TRButton)).getSemanticsData();
    expect(data.flagsCollection.isButton, isTrue);
    expect(data.label, 'Save');
    handle.dispose();
  });
}
