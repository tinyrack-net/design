import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _group({
  required String? value,
  required ValueChanged<String> onChange,
  bool settings = false,
}) {
  final group = TRRadioGroup(
    value: value,
    onValueChange: onChange,
    children: const [
      TRRadio(value: 'a', label: Text('Alpha')),
      TRRadio(value: 'b', label: Text('Beta')),
      TRRadio(value: 'c', label: Text('Gamma'), disabled: true),
    ],
  );
  return MaterialApp(
    theme: TinyrackTheme.light(),
    home: Scaffold(body: settings ? TRSettingsForm(children: [group]) : group),
  );
}

void main() {
  for (final settings in [false, true]) {
    testWidgets('the announced radio selects on a semantics tap '
        '(settings: $settings)', (tester) async {
      final handle = tester.ensureSemantics();
      String? value = 'a';
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) => _group(
            value: value,
            settings: settings,
            onChange: (v) => setState(() => value = v),
          ),
        ),
      );

      final beta = tester.getSemantics(find.text('Beta'));
      final data = beta.getSemanticsData();
      expect(data.label, 'Beta');
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      expect(data.flagsCollection.isInMutuallyExclusiveGroup, isTrue);

      tester.binding.performSemanticsAction(
        SemanticsActionEvent(
          type: SemanticsAction.tap,
          viewId: tester.view.viewId,
          nodeId: beta.id,
        ),
      );
      await tester.pump();
      expect(value, 'b');

      // Disabled radios announce themselves without offering the action.
      final gamma = tester.getSemantics(find.text('Gamma')).getSemanticsData();
      expect(gamma.hasAction(SemanticsAction.tap), isFalse);

      // Pointer taps still select through the visual hit area.
      await tester.tap(find.text('Alpha'));
      await tester.pump();
      expect(value, 'a');
      handle.dispose();
    });
  }
}
