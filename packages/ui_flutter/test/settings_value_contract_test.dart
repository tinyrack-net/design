import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  for (final theme in [TinyrackTheme.light(), TinyrackTheme.dark()]) {
    for (final direction in TextDirection.values) {
      testWidgets(
        'value hierarchy, responsive alignment and editing ${theme.brightness} $direction',
        (t) async {
          final c = TextEditingController(text: 'Demo');
          addTearDown(c.dispose);
          Future<void> show(double scale, {bool loading = false}) async {
            await t.pumpWidget(
              MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: Directionality(
                    textDirection: direction,
                    child: MediaQuery(
                      data: MediaQueryData(
                        textScaler: TextScaler.linear(scale),
                      ),
                      child: SizedBox(
                        width: 340,
                        child: TRSettingsForm(
                          children: [
                            if (loading)
                              const TRFieldSkeleton(
                                inlineValue: true,
                                label: 'Name',
                              )
                            else
                              TRTextField(
                                inlineValue: true,
                                label: 'Name',
                                controller: c,
                              ),
                            TRSelect<int>.controlled(
                              label: 'Protocol',
                              inlineValue: true,
                              value: 1,
                              items: const [
                                TRSelectItem(value: 1, label: 'Chat'),
                              ],
                              onValueChange: (_) {},
                            ),
                            const TRTextField(
                              label: 'URL',
                              initialValue: 'example.test',
                            ),
                            TRSelect<int>.controlled(
                              label: 'Model',
                              value: 1,
                              items: const [
                                TRSelectItem(value: 1, label: 'Custom'),
                              ],
                              onValueChange: (_) {},
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await t.pumpAndSettle();
          }

          await show(1);
          final colors = t.element(find.text('Name')).tinyrackTheme;
          for (final s in ['URL', 'Model']) {
            expect(
              t.widget<Text>(find.text(s)).style?.color,
              colors.textMuted,
              reason: s,
            );
          }
          for (final s in ['Name', 'Protocol', 'Chat', 'Custom']) {
            expect(
              t.widget<Text>(find.text(s)).style?.color,
              colors.text,
              reason: s,
            );
          }
          for (final e in t.widgetList<EditableText>(
            find.byType(EditableText),
          )) {
            expect(e.style.color, colors.text);
          }
          for (final bg in [
            colors.surfaceMuted,
            colors.surfaceHover,
            colors.surface,
          ]) {
            for (final ink in [colors.textMuted, colors.text]) {
              final ratio =
                  (ink.computeLuminance() + .05) /
                  (bg.computeLuminance() + .05);
              expect(ratio < 1 ? 1 / ratio : ratio, greaterThanOrEqualTo(4.5));
            }
          }
          expect(t.getSemantics(find.byType(EditableText).first).label, 'Name');
          final name = t.getRect(find.text('Name')),
              edit = t.getRect(find.byType(EditableText).first);
          expect(name.overlaps(edit), isFalse);
          expect(name.center.dy, closeTo(edit.center.dy, .5));
          expect(t.getRect(find.byType(TRTextField).first).height, 48);
          expect(
            t.widget<Text>(find.text('Name')).style?.fontSize,
            t.widget<Text>(find.text('Protocol')).style?.fontSize,
          );
          final anchor = t.getRect(find.text('Protocol'));
          await t.tap(find.text('Name'));
          await t.pumpAndSettle();
          await t.enterText(
            find.byType(EditableText).first,
            'long input ' * 20,
          );
          await t.pumpAndSettle();
          expect(t.getRect(find.text('Protocol')), anchor);
          await show(2);
          expect(
            t.getRect(find.byType(EditableText).first).top,
            greaterThanOrEqualTo(t.getRect(find.text('Name')).bottom),
          );
          expect(
            t.widget<Text>(find.text('Name')).style?.color,
            colors.textMuted,
          );
          expect(c.text, 'long input ' * 20);
          await show(1, loading: true);
          expect(t.getRect(find.text('Protocol')), anchor);
        },
      );
    }
  }
}
