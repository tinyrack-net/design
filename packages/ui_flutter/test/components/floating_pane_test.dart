import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import '../support/geometry.dart';

void main() {
  testWidgets('restored list positions apply before the first header paint', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final bucket = PageStorageBucket();
    Widget pane() => MaterialApp(
      theme: TinyrackTheme.light(),
      home: PageStorage(
        bucket: bucket,
        child: TRFloatingPane(
          scrollController: controller,
          header: const TRPaneHeader(title: Text('Brand')),
          body: ListView(
            controller: controller,
            key: const PageStorageKey('list'),
            children: const [SizedBox(height: 2000)],
          ),
        ),
      ),
    );
    double opacity() => tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text('Brand'), matching: find.byType(Opacity))
              .first,
        )
        .opacity;
    await tester.pumpWidget(pane());
    expect(opacity(), 1);
    final scroll = tester
        .state<ScrollableState>(find.byType(Scrollable))
        .position;
    scroll.jumpTo(scroll.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(opacity(), 0);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(pane());
    expect(opacity(), 0);
    tester.state<ScrollableState>(find.byType(Scrollable)).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(opacity(), 1);
  });
  for (final direction in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      testWidgets(
        'plain pinned title keeps its rail and truncates $direction $density',
        (tester) async {
          final title = 'Release review ' * 30;
          for (final floating in [false, true]) {
            await tester.pumpWidget(
              MaterialApp(
                theme: TinyrackTheme.light(),
                home: Directionality(
                  textDirection: direction,
                  child: TRUiDensityScope(
                    density: density,
                    child: TRFloatingPane(
                      keepTitle: true,
                      titleSurface: false,
                      alwaysFloating: floating,
                      header: TRPaneHeader.standard(
                        title: TRPaneTitle.text(title),
                        leading: TRPaneLeading.icon(
                          label: 'Back',
                          icon: Icons.arrow_back,
                          onPressed: () {},
                        ),
                        paneActions: [
                          TRPaneAction(label: 'Save', onPressed: () {}),
                        ],
                      ),
                      body: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              find.byType(BackdropFilter),
              findsNWidgets(floating ? 3 : 0),
            );
            final label = find.text(title);
            final rect = tester.getRect(label);
            expect(
              rect.overlaps(tester.getRect(find.byIcon(Icons.arrow_back))),
              isFalse,
            );
            expect(rect.overlaps(tester.getRect(find.text('Save'))), isFalse);
            expect(tester.widget<Text>(label).overflow, TextOverflow.ellipsis);
            expect(tester.widget<Text>(label).maxLines, 1);
            expect(
              find.ancestor(of: label, matching: find.byType(Opacity)),
              findsNothing,
            );
          }
        },
      );
      testWidgets('persistent surfaces share Back edges $direction $density', (
        tester,
      ) async {
        for (final title in const <TRPaneTitle>[
          TRPaneTitle.text('Files'),
          TRPaneTitle.menu(
            'Files',
            label: 'Density',
            icon: Icons.grid_view,
            menuChildren: [],
          ),
          TRPaneTitle.accessory(
            label: Text('Files'),
            trailing: Icon(Icons.check),
          ),
          TRPaneTitle.custom(Text('Files')),
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.light(),
              home: Scaffold(
                body: Directionality(
                  textDirection: direction,
                  child: TRUiDensityScope(
                    density: density,
                    child: TRFloatingPane(
                      alwaysFloating: true,
                      keepTitle: true,
                      header: TRPaneHeader.standard(
                        title: title,
                        leading: TRPaneLeading.icon(
                          label: 'Back',
                          icon: Icons.arrow_back,
                          onPressed: () {},
                        ),
                        paneActions: [
                          TRPaneAction(label: 'Save', onPressed: () {}),
                        ],
                      ),
                      body: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final surfaces = find.byType(BackdropFilter);
          expect(surfaces, findsNWidgets(3));
          final back = tester.getRect(surfaces.first);
          if (find.byType(TRMenu).evaluate().isNotEmpty) {
            final surface = tester.getRect(surfaces.at(1));
            final text = tester.getRect(find.text('Files'));
            final icon = tester.getRect(find.byIcon(Icons.grid_view));
            final menu = tester.getRect(find.byType(TRMenu));
            final ltr = direction == TextDirection.ltr;
            expectEqualGaps([
              ltr ? text.left - surface.left : surface.right - text.right,
              ltr ? surface.right - icon.right : icon.left - surface.left,
            ]);
            expect(
              ltr ? menu.right : menu.left,
              closeTo(ltr ? surface.right : surface.left, .01),
            );
            expect(tester.getRect(find.byType(TRMenu)).height, back.height);
          }
          for (final i in [1, 2]) {
            final box = tester.getRect(surfaces.at(i));
            expect(box.top, closeTo(back.top, .01));
            expect(box.bottom, closeTo(back.bottom, .01));
          }
          expectVerticallyCentered(back, tester.getRect(find.text('Files')));
        }
      });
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
