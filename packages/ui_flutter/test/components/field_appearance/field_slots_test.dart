import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import '../../support/geometry.dart';

void main() {
  for (final size in TRUiSize.values) {
    for (final direction in TextDirection.values) {
      testWidgets('select, search and action share rails: $size $direction', (
        tester,
      ) async {
        var cleared = false;
        for (final filled in [false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: filled ? TinyrackTheme.dark() : TinyrackTheme.light(),
              home: Scaffold(
                body: Directionality(
                  textDirection: direction,
                  child: MediaQuery(
                    data: MediaQueryData(
                      textScaler: TextScaler.linear(filled ? 1.2 : 1),
                    ),
                    child: TRUiDensityScope(
                      controlSize: size,
                      child: SizedBox(
                        width: 320,
                        child: Column(
                          children: [
                            TRSelect<String>.controlled(
                              width: double.infinity,
                              leadingIcon: LucideIcons.monitor,
                              placeholder: 'Environment',
                              value: filled ? 'dev' : null,
                              items: const [
                                TRSelectItem(
                                  value: 'dev',
                                  label:
                                      'Development environment with a long name',
                                ),
                              ],
                            ),
                            TRTextField(
                              key: ValueKey(filled),
                              initialValue: filled ? 'design' : null,
                              placeholder: 'Search',
                              leadingIcon: LucideIcons.search,
                              trailingAction: filled
                                  ? TRFieldAction(
                                      label: 'Clear',
                                      icon: LucideIcons.x,
                                      onPressed: () {
                                        cleared = true;
                                      },
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          Rect icon(IconData data) => tester.getRect(find.byIcon(data));
          final select = tester.getRect(find.byType(TextButton).first);
          final field = tester.getRect(find.byType(TRTextField));
          final leading = icon(LucideIcons.monitor);
          final trailing = icon(LucideIcons.chevronDown);
          expect(leading.center.dx, icon(LucideIcons.search).center.dx);
          expectVerticallyCentered(select, leading);
          expectVerticallyCentered(select, trailing);
          expectVerticallyCentered(field, icon(LucideIcons.search));
          expectEqualGaps(
            direction == TextDirection.ltr
                ? [leading.left - select.left, select.right - trailing.right]
                : [trailing.left - select.left, select.right - leading.right],
          );
          final label = tester.getRect(
            find.text(
              filled
                  ? 'Development environment with a long name'
                  : 'Environment',
            ),
          );
          final input = tester.getRect(find.byType(EditableText));
          expect(
            direction == TextDirection.ltr ? label.left : label.right,
            direction == TextDirection.ltr ? input.left : input.right,
          );
          if (filled) {
            final clear = icon(LucideIcons.x);
            expect(clear.center.dx, trailing.center.dx);
            expect(clear.width, closeTo(trailing.width, 0.01));
            expect(clear.height, closeTo(trailing.height, 0.01));
            expectVerticallyCentered(field, clear);
            final hit = tester.getRect(find.byType(TRIconButton));
            expect(hit.width, closeTo(select.height, 0.01));
            expect(hit.height, closeTo(select.height, 0.01));
            await tester.tapAt(hit.center);
            await tester.pumpAndSettle();
            expect(cleared, isTrue);
          }
        }
      });
    }
  }
}
