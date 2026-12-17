import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  testWidgets('a long radio label wraps inside a narrow column', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: const Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 200,
              child: TRRadioGroup(
                defaultValue: 'a',
                children: [
                  TRRadio(
                    value: 'a',
                    label: Text(
                      'A label long enough that it has to wrap onto more lines',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final label = tester.getRect(
      find.text('A label long enough that it has to wrap onto more lines'),
    );
    expect(label.right, lessThanOrEqualTo(200));
  });
}
