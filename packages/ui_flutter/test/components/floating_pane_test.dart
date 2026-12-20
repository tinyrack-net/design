import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import '../support/geometry.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      testWidgets('independent floating controls $direction $density', (
        tester,
      ) async {
        var taps = 0;
        Widget pane(String name) => Expanded(
          child: TRFloatingPane(
            header: TRPaneHeader(
              title: Text(name),
              leading: TRIconButton(
                label: 'Back $name',
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  taps++;
                },
              ),
              paneActions: [
                TRPaneAction(
                  iconOnly: true,
                  icon: Icons.add,
                  label: 'Add $name',
                  onPressed: () {
                    taps++;
                  },
                ),
              ],
            ),
            body: Builder(
              builder: (context) => TRNavigationPane(
                topInset: TRFloatingPane.topInsetOf(context),
                children: [for (var i = 0; i < 80; i++) Text('$name $i')],
              ),
            ),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            home: Scaffold(
              body: Directionality(
                textDirection: direction,
                child: MediaQuery(
                  data: const MediaQueryData(
                    textScaler: TextScaler.linear(1.3),
                  ),
                  child: TRUiDensityScope(
                    density: density,
                    child: Row(children: [pane('Left'), pane('Right')]),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final back = find.byIcon(Icons.arrow_back).first;
        final add = find.byIcon(Icons.add).first;
        final header = tester.getRect(find.byType(TRPaneHeader).first);
        final start = tester.getRect(back);
        final action = tester.getRect(add);
        expectVerticallyCentered(header, start);
        expectVerticallyCentered(header, action);
        expect(
          tester.getTopLeft(find.text('Left 0')).dy,
          greaterThan(header.bottom),
        );
        final scroll = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        scroll.jumpTo(80);
        await tester.pumpAndSettle();
        expect(tester.getRect(back), start);
        expect(tester.getRect(add), action);
        expect(find.byType(BackdropFilter), findsNWidgets(2));
        await tester.tap(back);
        await tester.tap(add);
        expect(taps, 2);
        scroll.jumpTo(0);
        await tester.pumpAndSettle();
        expect(find.byType(BackdropFilter), findsNothing);
      });
    }
  }
}
