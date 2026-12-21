import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import '../support/geometry.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final density in [TRUiDensity.comfortable, TRUiDensity.standard]) {
      testWidgets(
        'fixed icons mirror Back around text and search ($direction, $density)',
        (t) async {
          var hits = 0;
          for (final search in [true, false]) {
            Widget button(IconData icon) => TRIconButton(
              appearance: TRAppearance.ghost,
              icon: Icon(icon),
              label: 'Action',
              onPressed: () => hits++,
            );
            await t.pumpWidget(
              MaterialApp(
                theme: TinyrackTheme.light(),
                home: Scaffold(
                  body: Directionality(
                    textDirection: direction,
                    child: MediaQuery(
                      data: MediaQueryData(textScaler: TextScaler.linear(1.2)),
                      child: TRUiDensityScope(
                        density: density,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            width: density == TRUiDensity.comfortable
                                ? 390
                                : 720,
                            height: 300,
                            child: TRFloatingPane(
                              keepTitle: true,
                              header: TRPaneHeader.standard(
                                leading: TRPaneLeading.icon(
                                  label: 'Back',
                                  icon: LucideIcons.arrowLeft,
                                  onPressed: () {},
                                ),
                                title: search
                                    ? const TRPaneTitle.custom(
                                        TRTextField(placeholder: 'Search'),
                                      )
                                    : const TRPaneTitle.text(
                                        'Scheduled tasks with a very long title that must truncate',
                                      ),
                                trailing: TRPaneTrailing.icons(
                                  search
                                      ? button(LucideIcons.listFilter)
                                      : button(LucideIcons.search),
                                  search ? null : button(LucideIcons.plus),
                                  search
                                      ? null
                                      : button(LucideIcons.listFilter),
                                ),
                              ),
                              body: const SizedBox.expand(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await t.pumpAndSettle();
            final pane = t.getRect(find.byType(TRPaneHeader));
            final back = t.getRect(find.byIcon(LucideIcons.arrowLeft));
            final filter = t.getRect(find.byIcon(LucideIcons.listFilter));
            final left = direction == TextDirection.ltr ? back : filter;
            final right = direction == TextDirection.ltr ? filter : back;
            expectEqualGaps([left.left - pane.left, pane.right - right.right]);
            expect(back.center.dy, filter.center.dy);
            if (search) {
              final field = t.getRect(find.byType(TRTextField));
              expectEqualGaps([
                field.left - left.right,
                right.left - field.right,
              ]);
            }
            await t.tap(find.byIcon(LucideIcons.listFilter));
            await t.pumpAndSettle();
          }
          expect(hits, 2);
        },
      );
    }
  }
}
