import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/src/generated/tokens.g.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(width: 320, child: child),
    ),
  ),
);

double _height(TRUiSize size) => switch (size) {
  TRUiSize.sm => TRGeneratedControlMetrics.smHeight,
  TRUiSize.md => TRGeneratedControlMetrics.mdHeight,
  TRUiSize.lg => TRGeneratedControlMetrics.lgHeight,
  TRUiSize.xl => TRGeneratedControlMetrics.xlHeight,
};

void main() {
  for (final size in TRUiSize.values) {
    for (final appearance in TRFieldAppearance.values) {
      testWidgets('$size $appearance field is one control tall with the '
          'placeholder and value centered', (tester) async {
        final controller = TextEditingController();
        await tester.pumpWidget(
          _app(
            TRTextField(
              uiSize: size,
              appearance: appearance,
              controller: controller,
              placeholder: 'Placeholder',
            ),
          ),
        );
        final box = tester.getRect(find.byType(TRTextField));
        expect(box.height, _height(size));

        final hint = tester.getRect(find.text('Placeholder'));
        expect(hint.center.dy, closeTo(box.center.dy, 0.5));

        controller.text = 'Value';
        await tester.pump();
        final value = tester.getRect(find.byType(EditableText));
        expect(value.center.dy, closeTo(box.center.dy, 0.5));
        expect(tester.getRect(find.byType(TRTextField)).height, _height(size));
      });
    }
  }

  testWidgets('a multi-line field starts one control tall and grows by lines', (
    tester,
  ) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      _app(
        TRTextField(
          controller: controller,
          placeholder: 'Placeholder',
          minLines: 1,
          maxLines: 8,
          keyboardType: TextInputType.multiline,
        ),
      ),
    );
    final box = tester.getRect(find.byType(TRTextField));
    expect(box.height, TRGeneratedControlMetrics.mdHeight);
    expect(
      tester.getRect(find.text('Placeholder')).center.dy,
      closeTo(box.center.dy, 0.5),
    );
  });
}
