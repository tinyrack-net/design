import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  for (final lines in [1, 6]) {
    testWidgets(
      'field label survives entry and independent disclosure ($lines lines)',
      (t) async {
        const label = 'Server URL';
        await t.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            home: Scaffold(
              body: TRTextField(
                label: label,
                maxLines: lines,
                placeholder: 'Example',
                help: const TRDisclosureButton(
                  label: Text('Help'),
                  content: Text('Explanation'),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final input = find.byType(EditableText);
        void check() {
          final node = t.getSemantics(input);
          expect(node, isSemantics(isTextField: true));
          expect(node.label, startsWith(label));
          expect(node.label, isNot(contains('Help')));
          expect(node.label.split(label), hasLength(2));
        }

        check();
        await t.enterText(input, 'https://example.test');
        await t.pumpAndSettle();
        check();
        await t.tap(find.text('Help'));
        await t.pumpAndSettle();
        check();
        expect(find.text('Explanation'), findsOneWidget);
      },
    );
  }
}
