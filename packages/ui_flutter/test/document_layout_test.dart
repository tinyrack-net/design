import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  for (final dir in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      testWidgets('Document rails $dir $density', (tester) async {
        Widget host(Widget child) => MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: Directionality(
              textDirection: dir,
              child: TRUiDensityScope(density: density, child: child),
            ),
          ),
        );
        Rect rect(String key) => tester.getRect(find.byKey(ValueKey(key)));
        Widget block(String key) => SizedBox.expand(key: ValueKey(key));
        await tester.pumpWidget(
          host(
            TRSplitView(
              ratio: .4,
              insetDivider: true,
              separatorLabel: 'Resize',
              onRatioChanged: (_) {},
              first: block('a'),
              second: block('b'),
            ),
          ),
        );
        final a = rect('a'),
            b = rect('b'),
            divider = rect('tr-split-view-separator');
        final (l, r) = dir == TextDirection.ltr ? (a, b) : (b, a);
        expectEqualGaps([divider.left - l.right, r.left - divider.right]);
        expect(l.left, 0);
        expect(r.right, 800);
        await tester.pumpWidget(
          host(
            SizedBox(
              width: 254,
              child: TRDocumentLayout(
                toolbar: TRDocumentToolbar(
                  title: const Text('Guide'),
                  actions: [
                    for (final name in ['Search', 'Add', 'Edit'])
                      TRPaneAction(
                        label: name,
                        onPressed: () {},
                        iconOnly: true,
                        icon: Icons.edit,
                      ),
                  ],
                ),
                child: block('code'),
              ),
            ),
          ),
        );
        expect(find.byType(TRMenu), findsOneWidget);
        expect(tester.getSize(find.text('Guide')).width, greaterThan(50));
        final gap =
            rect('code').top -
            tester.getRect(find.byType(TRDocumentToolbar)).bottom;
        Widget field(String key) => SizedBox(key: ValueKey(key), height: 40);
        await tester.pumpWidget(
          host(
            TRDocumentLayout(
              toolbar: field('bar'),
              search: TRDocumentSearch(
                find: field('find'),
                replace: field('replace'),
                findActions: const [Icon(Icons.search), Icon(Icons.close)],
                replaceActions: const [Icon(Icons.edit)],
              ),
              child: block('code'),
            ),
          ),
        );
        double distance(Rect a, Rect b) =>
            dir == TextDirection.ltr ? b.left - a.right : a.left - b.right;
        final searchGap = distance(
          tester.getRect(find.byIcon(Icons.search)),
          tester.getRect(find.byIcon(Icons.close)),
        );
        expect(
          searchGap,
          TRSpacing.of(tester.element(find.byIcon(Icons.search))).xs,
        );
        expect(rect('find').left, rect('replace').left);
        expect(rect('find').right, rect('replace').right);
        expectEqualGaps([
          gap,
          rect('find').top - rect('bar').bottom,
          rect('replace').top - rect('find').bottom,
          rect('code').top - rect('replace').bottom,
        ]);
        await tester.pumpWidget(
          host(
            TRDocumentLayout(
              page: true,
              toolbar: TRDocumentToolbar(
                title: const Text('Document'),
                actions: [
                  TRPaneAction(
                    label: 'Edit',
                    iconOnly: true,
                    icon: Icons.edit,
                    onPressed: () {},
                  ),
                ],
              ),
              search: TRDocumentSearch(
                find: field('find'),
                findActions: [
                  TRIconButton(
                    label: 'Close',
                    appearance: TRAppearance.ghost,
                    icon: const Icon(Icons.close),
                    onPressed: () {},
                  ),
                ],
              ),
              child: block('code'),
            ),
          ),
        );
        final code = rect('code');
        final layout = tester.getRect(find.byType(TRDocumentLayout));
        expectEqualGaps([
          code.left - layout.left,
          layout.right - code.right,
          for (final icon in [Icons.edit, Icons.close])
            dir == TextDirection.ltr
                ? layout.right - tester.getRect(find.byIcon(icon)).right
                : tester.getRect(find.byIcon(icon)).left - layout.left,
        ]);
        await tester.pumpWidget(
          host(
            TRToolbarGroup(
              children: [
                TRIconButton(
                  label: 'Previous',
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {},
                ),
                TRIconButton(
                  label: 'Next',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        );
        final buttons = find.byType(TRIconButton);
        final first = tester.getRect(buttons.first);
        final second = tester.getRect(buttons.last);
        expect(distance(first, second), searchGap);
        expect(first.size, second.size);
        expect(first.center.dy, second.center.dy);
        await tester.pumpWidget(
          host(
            const TRListCard(
              header: TRSectionHeader(title: 'Tools'),
              children: [
                TRDisclosureRow(label: Text('Details'), content: Text('Body')),
              ],
            ),
          ),
        );
        await tester.tap(find.text('Details'));
        await tester.pumpAndSettle();
        double start(String name) {
          final box = tester.getRect(find.text(name));
          return dir == TextDirection.ltr ? box.left : box.right;
        }

        expect(start('Details'), start('Tools'));
        expect(start('Body'), start('Tools'));
      });
    }
  }
}
