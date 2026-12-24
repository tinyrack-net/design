import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _app(
  Widget child, {
  double width = 720,
  TRUiDensity density = TRUiDensity.standard,
  TextScaler textScaler = TextScaler.noScaling,
}) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: MediaQuery(
    data: MediaQueryData(
      size: Size(width, 600),
      disableAnimations: true,
      textScaler: textScaler,
    ),
    child: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: TRUiDensityScope(density: density, child: child),
        ),
      ),
    ),
  ),
);

void main() {
  for (final direction in TextDirection.values) {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets(
        'editor header keeps back, title and save on one line $direction $scale',
        (t) async {
          var saves = 0;
          const title = 'プロバイダーを編集';
          const save = '変更を保存';
          for (final width in [320.0, 390.0]) {
            await t.pumpWidget(
              _app(
                Directionality(
                  textDirection: direction,
                  child: TRPaneHeader(
                    title: const Text(title),
                    leading: TRIconButton(
                      icon: const BackButtonIcon(),
                      label: 'Back',
                      onPressed: () {},
                    ),
                    actions: [
                      TRButton(
                        onPressed: () => saves++,
                        child: const Text(save),
                      ),
                    ],
                  ),
                ),
                width: width,
                density: TRUiDensity.comfortable,
                textScaler: TextScaler.linear(scale),
              ),
            );
            await t.pumpAndSettle();
            final back = t.getRect(find.byType(TRIconButton));
            final label = t.getRect(find.text(title));
            final action = t.getRect(find.widgetWithText(TRButton, save));
            expect(action.center.dy, back.center.dy);
            expect(label.center.dy, closeTo(back.center.dy, .5));
            expect(action.height, greaterThanOrEqualTo(48));
            expect(label.width, greaterThan(0));
            expect(
              t.getRect(find.text(save)).height,
              lessThanOrEqualTo(action.height),
            );
            expect(
              find.byWidgetPredicate((w) => w is Tooltip && w.message == title),
              findsOneWidget,
            );
            expect(label.overlaps(action), isFalse);
            expect(t.getSemantics(find.text(title)).label, contains(title));
            expect(find.bySemanticsLabel(save), findsOneWidget);
            await t.tap(find.widgetWithText(TRButton, save));
            await t.pump();
            expect(t.takeException(), isNull);
          }
          expect(saves, 2);
        },
      );
    }
  }
  for (final size in [TRUiSize.lg, TRUiSize.xl]) {
    testWidgets('header actions match the search control at $size', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRUiDensityScope(
            density: size == TRUiSize.xl
                ? TRUiDensity.comfortable
                : TRUiDensity.standard,
            controlSize: size,
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TRPaneHeader(
                  title: Text('Settings'),
                  actions: [
                    TRIconButton(
                      icon: Icon(Icons.search),
                      label: 'Search',
                      onPressed: null,
                    ),
                  ],
                ),
                TRPaneHeader(
                  title: Text('Skills'),
                  paneActions: [
                    TRPaneAction(
                      label: 'Import',
                      icon: Icons.upload,
                      iconOnly: true,
                      onPressed: null,
                    ),
                    TRPaneAction(
                      label: 'Add',
                      icon: Icons.add,
                      iconOnly: true,
                      intent: TRIntent.primary,
                      onPressed: null,
                    ),
                  ],
                ),
                TRPaneHeader(
                  title: Text('Edit'),
                  paneActions: [TRPaneAction(label: 'Save', onPressed: null)],
                ),
                TRDocumentToolbar(
                  title: Text('Files'),
                  actions: [
                    TRPaneAction(
                      label: 'Create',
                      icon: Icons.create_new_folder,
                      iconOnly: true,
                      onPressed: null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      final search = tester.getSize(
        find.widgetWithIcon(TRIconButton, Icons.search),
      );
      for (final icon in [Icons.upload, Icons.add, Icons.create_new_folder]) {
        expect(tester.getSize(find.widgetWithIcon(TRIconButton, icon)), search);
      }
      expect(
        tester.getSize(find.widgetWithText(TRButton, 'Save')).height,
        search.height,
      );
    });
  }
  testWidgets(
    'pane commands collapse without wrapping and retain touch targets',
    (tester) async {
      var taps = 0;
      final header = TRPaneHeader(
        divider: false,
        title: const Text('Skills'),
        leading: const Icon(Icons.arrow_back),
        paneActions: [
          TRPaneAction(label: 'Import', icon: Icons.upload, onPressed: null),
          TRPaneAction(
            label: 'New skill',
            icon: Icons.add,
            intent: TRIntent.primary,
            onPressed: () => taps++,
          ),
        ],
      );
      await tester.pumpWidget(_app(header));
      expect(find.text('Import'), findsOneWidget);
      expect(
        tester.getSize(find.byType(TRButton).last).height,
        TRControlMetrics.heightOf(TRUiSize.md),
      );
      await tester.pumpWidget(
        _app(header, width: 320, density: TRUiDensity.comfortable),
      );
      expect(find.text('Import'), findsNothing);
      expect(
        find.byWidgetPredicate((w) => w is Tooltip && w.message == 'New skill'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('New skill'), findsOneWidget);
      final add = tester.getCenter(find.byIcon(Icons.add));
      expect(add.dy, tester.getCenter(find.text('Skills')).dy);
      expect(
        add.dx - tester.getCenter(find.byIcon(Icons.upload)).dx,
        TRControlMetrics.heightOf(TRUiSize.xl),
      );
      await tester.tapAt(add);
      await tester.tapAt(add + const Offset(20, 0));
      expect(taps, 2);
    },
  );

  testWidgets('overflow keeps Save visible beside a long title', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        TRPaneHeader(
          title: Text('Long title ' * 15),
          paneActions: [
            TRPaneAction(
              label: 'Import',
              icon: Icons.upload,
              onPressed: () => taps++,
            ),
            const TRPaneAction(
              label: 'Delete',
              icon: Icons.delete,
              onPressed: null,
            ),
            const TRPaneAction(
              label: 'Save',
              intent: TRIntent.primary,
              onPressed: null,
            ),
          ],
        ),
        width: 320,
        density: TRUiDensity.comfortable,
      ),
    );
    expect(find.text('Save'), findsOneWidget);
    expect(
      tester.getSize(find.byType(TRPaneHeader)).height,
      lessThan(TRControlMetrics.heightOf(TRUiSize.xl) * 2),
    );
    await tester.tap(find.byType(TRMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });
  group('TRPaneHeader height', () {
    testWidgets('a title-only header stands one header tall', (tester) async {
      await tester.pumpWidget(
        _app(
          const TRPaneHeader(title: TRText.inherit('Provider'), divider: false),
        ),
      );

      expect(
        tester.getSize(find.byType(TRPaneHeader)).height,
        TRMeasurements.headerHeight,
      );
    });

    testWidgets('carrying an action does not make the header taller', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const TRPaneHeader(title: TRText.inherit('Provider'))),
      );
      final bare = tester.getSize(find.byType(TRPaneHeader)).height;

      await tester.pumpWidget(
        _app(
          TRPaneHeader(
            title: const TRText.inherit('Provider'),
            actions: <Widget>[
              TRIconButton(
                label: 'Add provider',
                onPressed: () {},
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
      );

      // Two panes draw their own headers side by side. A collection carrying
      // an action used to stand a control taller than a title-only detail, and
      // the seam between them showed it. A standard control is exactly the
      // resting height less its inset, so it costs the header nothing.
      expect(tester.getSize(find.byType(TRPaneHeader)).height, bare);
    });

    testWidgets('a second identity line grows the header past its rest', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const TRPaneHeader(title: TRText.inherit('Provider'))),
      );
      final bare = tester.getSize(find.byType(TRPaneHeader)).height;

      await tester.pumpWidget(
        _app(
          const TRPaneHeader(
            title: TRText.inherit('Provider'),
            description: TRText.inherit('Two connected'),
          ),
        ),
      );

      // Two stacked lines of type are more than the resting height holds, and
      // asking for a description is a deliberate choice by the caller. The
      // header grows for it rather than crushing the two lines together.
      expect(
        tester.getSize(find.byType(TRPaneHeader)).height,
        greaterThan(bare),
      );
    });

    testWidgets('content that cannot fit still grows the header', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const TRPaneHeader(
            title: TRText.inherit('A deliberately long pane heading'),
            description: TRText.inherit('/a/long/supporting/path'),
          ),
          width: 320,
          textScaler: const TextScaler.linear(2),
        ),
      );

      // The header height is a floor, not a cap: an enlarged text scale has to
      // be able to push the identity onto more lines rather than lose them.
      expect(
        tester.getSize(find.byType(TRPaneHeader)).height,
        greaterThan(TRMeasurements.headerHeight),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('a comfortable pane header is taller than a standard one', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(const TRPaneHeader(title: TRText.inherit('Provider'))),
      );
      final standard = tester.getSize(find.byType(TRPaneHeader)).height;

      await tester.pumpWidget(
        _app(
          const TRPaneHeader(title: TRText.inherit('Provider')),
          density: TRUiDensity.comfortable,
        ),
      );

      expect(
        tester.getSize(find.byType(TRPaneHeader)).height,
        greaterThan(standard),
      );
    });
  });
}
