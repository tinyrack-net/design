import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import '../support/geometry.dart';

Widget _app(
  Widget child, {
  TextDirection textDirection = TextDirection.ltr,
  TextScaler textScaler = TextScaler.noScaling,
}) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: true, textScaler: textScaler),
    child: Directionality(
      textDirection: textDirection,
      child: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 320, child: child),
        ),
      ),
    ),
  ),
);

AnimatedContainer _row(WidgetTester tester, String label) =>
    tester.widget<AnimatedContainer>(
      find
          .ancestor(
            of: find.text(label),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );

Color? _background(WidgetTester tester, String label) =>
    (_row(tester, label).decoration as BoxDecoration?)?.color;

void main() {
  testWidgets('compact actions stay aligned on hover and keyboard focus', (
    tester,
  ) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(500, 500));
    addTearDown(mouse.removePointer);
    for (final direction in TextDirection.values) {
      for (final scale in [1.0, 1.6]) {
        await tester.pumpWidget(
          _app(
            TRNavigationGroup(
              children: [
                for (final name in ['A', 'B'])
                  TRNavigationRow(
                    compact: true,
                    uiSize: TRUiSize.lg,
                    selected: name == 'B',
                    label: Text(name),
                    disclosure: false,
                    actionPlaceholder: const Icon(Icons.circle),
                    trailing: TRIconButton(
                      uiSize: TRUiSize.md,
                      label: 'Options $name',
                      icon: const Icon(Icons.more_horiz),
                      onPressed: _noop,
                    ),
                    onPressed: _noop,
                  ),
              ],
            ),
            textDirection: direction,
            textScaler: TextScaler.linear(scale),
          ),
        );
        await tester.pumpAndSettle();
        final rows = find.byType(TRNavigationRow);
        final first = tester.getRect(rows.first);
        expect(
          tester.getRect(rows.last).top - first.bottom,
          TRSpacing.extraSmall,
        );
        expect(
          tester.getCenter(find.text('A')).dy,
          closeTo(first.center.dy, .5),
        );
        expect(first.height, tester.getSize(rows.last).height);
        if (scale == 1) {
          expect(
            first.height,
            TRControlMetrics.heightOf(TRUiSize.md) + 2 * TRSpacing.extraSmall,
          );
        }
        double opacity() => tester
            .widget<AnimatedOpacity>(
              find
                  .ancestor(
                    of: find.byType(TRIconButton).first,
                    matching: find.byType(AnimatedOpacity),
                  )
                  .first,
            )
            .opacity;
        final marker = find.byIcon(Icons.circle).first;
        final action = find.byType(TRIconButton).first;
        final title = tester.getRect(find.text('A'));
        expect(tester.getCenter(marker), tester.getCenter(action));
        expect(opacity(), 0);
        await mouse.moveTo(first.center);
        await tester.pumpAndSettle();
        expect(opacity(), 1);
        expect(tester.getRect(find.text('A')), title);
        expect(tester.getCenter(marker), tester.getCenter(action));
        await mouse.moveTo(const Offset(500, 500));
        await tester.pumpAndSettle();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(opacity(), 1);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(opacity(), 1);
        expect(tester.getRect(rows.first), first);
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
  testWidgets(
    'aligned field, action and static row share icon and label axes',
    (tester) async {
      for (final size in TRUiSize.values) {
        await tester.pumpWidget(
          _app(
            Column(
              children: [
                TRTextField(uiSize: size),
                TRTextField(
                  uiSize: size,
                  prefix: const Icon(LucideIcons.search),
                  placeholder: 'Find',
                ),
                TRNavigationRow(
                  uiSize: size,
                  alignToControl: true,
                  leading: const Icon(LucideIcons.folder),
                  label: const Text('Folder'),
                  onPressed: _noop,
                ),
                TRNavigationRow.staticContent(
                  uiSize: size,
                  leading: const Icon(LucideIcons.folderOpen),
                  label: const Text('Path'),
                ),
              ],
            ),
          ),
        );
        final field = tester.getRect(find.byType(TRTextField).last);
        expect(
          field.height,
          tester.getSize(find.byType(TRTextField).first).height,
        );
        for (final icon in [
          LucideIcons.search,
          LucideIcons.folder,
          LucideIcons.folderOpen,
        ]) {
          expect(
            tester.getCenter(find.byIcon(icon)).dx,
            field.left + TRControlMetrics.heightOf(size) / 2,
          );
        }
        expectVerticallyCentered(
          field,
          tester.getRect(find.byIcon(LucideIcons.search)),
          tolerance: 1e-9,
        );
        final x = tester.getTopLeft(find.text('Folder')).dx;
        expect(tester.getTopLeft(find.text('Path')).dx, x);
        expect(tester.getTopLeft(find.byType(EditableText).last).dx, x);
      }
    },
  );
  testWidgets('custom breadcrumb separators stay outside links', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        TRBreadcrumbs(
          separator: const Icon(LucideIcons.chevronRight),
          items: const [
            TRBreadcrumbsItem(label: 'Home', onTap: _noop),
            TRBreadcrumbsItem(label: 'Folder'),
          ],
        ),
      ),
    );
    expect(
      tester.getRect(find.byIcon(LucideIcons.chevronRight)).left,
      greaterThan(tester.getRect(find.byType(TRLink)).right),
    );
  });
  testWidgets(
    'navigation peers have equal, nonzero clearance without dividers',
    (tester) async {
      await tester.pumpWidget(
        _app(
          TRNavigationGroup(
            children: [
              for (final label in ['First', 'Next', 'Last'])
                TRNavigationRow(
                  label: Text(label),
                  selected: label == 'First',
                  onPressed: _noop,
                ),
            ],
          ),
        ),
      );
      final rows = [
        for (var i = 0; i < 3; i++)
          tester.getRect(find.byType(TRNavigationRow).at(i)),
      ];
      expectNoSurfaceOverlap(rows);
      expectEqualGaps([
        rows[1].top - rows[0].bottom,
        rows[2].top - rows[1].bottom,
      ]);
      expect(find.byType(TRSeparator), findsNothing);
    },
  );
  testWidgets('uses token padding and preserves one-line minimum height', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [
            TRNavigationRow(label: Text('One line'), onPressed: _noop),
            TRNavigationRow(
              label: Text('Two lines'),
              description: Text('Supporting copy'),
              onPressed: _noop,
            ),
          ],
        ),
      ),
    );

    for (final label in ['One line', 'Two lines']) {
      expect(
        (_row(tester, label).child! as Container).padding,
        const EdgeInsets.symmetric(
          horizontal: TRSpacing.medium,
          vertical: TRSpacing.small,
        ),
      );
    }
    expect(tester.getSize(find.text('One line')).height, lessThanOrEqualTo(21));
    expect(tester.getSize(find.text('One line')).height, lessThan(40));
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.text('One line'),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          )
          .height,
      40,
    );
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.text('Two lines'),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          )
          .height,
      51,
    );
  });

  testWidgets('uses 8px vertical padding at every explicit size', (
    tester,
  ) async {
    for (final uiSize in TRUiSize.values) {
      await tester.pumpWidget(
        _app(
          TRNavigationRow(
            label: Text(uiSize.name),
            description: const Text('Supporting copy'),
            onPressed: _noop,
            uiSize: uiSize,
          ),
        ),
      );
      expect(
        (_row(tester, uiSize.name).child! as Container).padding,
        const EdgeInsets.symmetric(
          horizontal: TRSpacing.medium,
          vertical: TRSpacing.small,
        ),
      );
    }
  });

  testWidgets('shows a direction-aware indicator only when actionable', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const TRNavigationRow(label: Text('Forward'), onPressed: _noop)),
    );
    expect(
      tester.widget<Icon>(find.byType(Icon).last).icon,
      LucideIcons.chevronRight,
    );

    await tester.pumpWidget(
      _app(
        const TRNavigationRow(label: Text('Forward'), onPressed: _noop),
        textDirection: TextDirection.rtl,
      ),
    );
    expect(
      tester.widget<Icon>(find.byType(Icon).last).icon,
      LucideIcons.chevronLeft,
    );

    await tester.pumpWidget(
      _app(const TRNavigationRow(label: Text('Unavailable'))),
    );
    expect(find.byType(Icon), findsNothing);

    await tester.pumpWidget(
      _app(
        const TRNavigationRow(
          label: Text('Disabled'),
          enabled: false,
          onPressed: _noop,
        ),
      ),
    );
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('disclosure: false hides the chevron of an actionable row', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const TRNavigationRow(
          label: Text('Destination'),
          disclosure: false,
          onPressed: _noop,
        ),
      ),
    );
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('reports selected, actionable, and disabled semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      _app(
        const TRNavigationRow(
          label: Text('Selected destination'),
          selected: true,
          onPressed: _noop,
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('Selected destination')),
      matchesSemantics(
        label: 'Selected destination',
        isButton: true,
        isEnabled: true,
        hasEnabledState: true,
        isSelected: true,
        hasSelectedState: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );

    await tester.pumpWidget(
      _app(
        const TRNavigationRow(
          label: Text('Disabled destination'),
          enabled: false,
          onPressed: _noop,
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('Disabled destination')),
      matchesSemantics(
        label: 'Disabled destination',
        isButton: true,
        hasEnabledState: true,
        hasSelectedState: true,
        isFocusable: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets(
    'supports selection, hover, press, focus, and keyboard activation',
    (tester) async {
      var activations = 0;
      await tester.pumpWidget(
        _app(
          TRNavigationRow(
            label: const Text('Destination'),
            selected: true,
            onPressed: () => activations += 1,
          ),
        ),
      );
      final theme = Theme.of(
        tester.element(find.byType(TRNavigationRow)),
      ).extension<TinyrackThemeData>()!;
      expect(_background(tester, 'Destination'), theme.surfaceHover);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('Destination')));
      await tester.pump();
      expect(_background(tester, 'Destination'), theme.surfaceSelected);
      await mouse.down(tester.getCenter(find.text('Destination')));
      await tester.pump();
      expect(_background(tester, 'Destination'), theme.surfacePressed);
      await mouse.up();
      await tester.pump();
      expect(activations, 1);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(activations, 2);
    },
  );

  testWidgets(
    'a trailing control handles its press without activating the row',
    (tester) async {
      var rowActivations = 0;
      var trailingActivations = 0;
      await tester.pumpWidget(
        _app(
          TRNavigationRow(
            label: const Text('Destination'),
            trailing: TRIconButton(
              key: const ValueKey('trailing'),
              icon: const Icon(LucideIcons.ellipsis),
              label: 'More',
              onPressed: () => trailingActivations += 1,
            ),
            onPressed: () => rowActivations += 1,
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('trailing')));
      await tester.pump();
      expect(trailingActivations, 1);
      expect(rowActivations, 0);
    },
  );

  for (final kind in ['icon button', 'menu']) {
    testWidgets('a trailing $kind keeps its own accessible name apart from '
        'the row', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          TRNavigationRow(
            label: const Text('Destination'),
            onPressed: _noop,
            trailing: kind == 'menu'
                ? TRMenu.icon(
                    icon: const Icon(LucideIcons.ellipsis),
                    label: 'More',
                    menuChildren: const [
                      TRMenuItem(onPressed: _noop, child: Text('Delete')),
                    ],
                  )
                : const TRIconButton(
                    icon: Icon(LucideIcons.ellipsis),
                    label: 'More',
                    onPressed: _noop,
                  ),
          ),
        ),
      );
      // The row is named by its label only, and the control is a separate
      // button named by its own label, so assistive technology and tests can
      // reach each one.
      expect(find.bySemanticsLabel('Destination'), findsOneWidget);
      expect(find.bySemanticsLabel('More'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Destination.*More')), findsNothing);
      semantics.dispose();
    });
  }

  testWidgets('scaled two-line content remains readable without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const TRNavigationRow(
          label: Text('A long navigation destination that wraps'),
          description: Text('A supporting description'),
          leading: Icon(LucideIcons.folder),
          trailing: Text('⌘1'),
          onPressed: _noop,
        ),
        textScaler: const TextScaler.linear(2),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}

void _noop() {}
