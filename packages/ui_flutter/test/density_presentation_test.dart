import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  for (final useSheet in [true, false]) {
    for (final density in TRUiDensity.values) {
      testWidgets(
        'panel and select honor the same input policy: $useSheet $density',
        (t) async {
          t.view.devicePixelRatio = 1;
          t.view.physicalSize = const Size(390, 844);
          addTearDown(t.view.reset);
          late TRSelectPresentation select;
          await t.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.light(),
              builder: (_, child) => TRUiDensityScope(
                density: density,
                child: TRAdaptiveActions(useSheet: useSheet, child: child!),
              ),
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    select = TRSelectPresentation.adaptive(context);
                    return TRButton(
                      onPressed: () => showTRPanel<void>(
                        context: context,
                        title: const Text('Details'),
                        contentBuilder: (_) => const TRText('Body'),
                      ),
                      child: const Text('Open'),
                    );
                  },
                ),
              ),
            ),
          );
          expect(select is TRSelectSheetPresentation, useSheet);
          await t.tap(find.text('Open'));
          await t.pumpAndSettle();
          expect(
            find.byType(TRDrawer),
            useSheet ? findsOneWidget : findsNothing,
          );
          expect(
            find.byType(TRDialog),
            useSheet ? findsNothing : findsOneWidget,
          );
          expect(TRUiDensityScope.of(t.element(find.text('Body'))), density);
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}
