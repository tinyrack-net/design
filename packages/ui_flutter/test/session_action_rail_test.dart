import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

Widget _app(
  List<TRPaneAction> actions, {
  double width = 720,
  TextDirection direction = TextDirection.ltr,
  bool document = false,
  bool phone = false,
  double scale = 1,
}) => MaterialApp(
  theme: phone ? TinyrackTheme.dark() : TinyrackTheme.light(),
  home: Scaffold(
    body: Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        width: width,
        child: Directionality(
          textDirection: direction,
          child: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 600),
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
            ),
            child: TRUiDensityScope(
              density: phone ? TRUiDensity.comfortable : TRUiDensity.standard,
              child: document
                  ? TRDocumentToolbar(
                      title: const Text('File'),
                      actions: actions,
                    )
                  : TRPaneHeader.standard(
                      divider: false,
                      title: const TRPaneTitle.text('Edit'),
                      leading: phone
                          ? TRPaneLeading.icon(
                              label: 'Back',
                              icon: Icons.arrow_back,
                              onPressed: () {},
                            )
                          : null,
                      paneActions: actions,
                    ),
            ),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets(
    'session keeps last command and moves earlier commands into a keyboard menu even on desktop',
    (t) async {
      var calls = 0;
      final actions = [
        TRPaneAction(
          label: 'Import',
          icon: Icons.upload,
          onPressed: () => calls++,
        ),
        TRPaneAction(
          label: 'Busy',
          loading: true,
          icon: Icons.edit,
          onPressed: () => calls++,
        ),
        TRPaneAction(
          label: 'Save',
          intent: TRIntent.primary,
          onPressed: () => calls++,
        ),
      ];
      await t.pumpWidget(_app(actions));
      expect(find.byType(TRMenu), findsOneWidget);
      expect(t.widget<TRSpinner>(find.byType(TRSpinner)).label, 'Busy');
      final save = t.widget<TRButton>(find.widgetWithText(TRButton, 'Save'));
      expect(save.intent, TRIntent.neutral);
      expect(save.appearance, TRAppearance.ghost);
      final pane = t.getRect(find.byType(TRPaneHeader));
      expectEqualGaps([
        t.getRect(find.text('Edit')).left - pane.left,
        pane.right - t.getRect(find.text('Save')).right,
      ]);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(
        t.widget<TRMenuItem>(find.widgetWithText(TRMenuItem, 'Busy')).onPressed,
        isNull,
      );
      await t.tap(find.text('Import'));
      await t.pumpAndSettle();
      expect(calls, 1);
      await t.pumpWidget(_app(actions, document: true));
      expect(find.byType(TRMenu), findsNothing);
      expect(find.text('Import'), findsOneWidget);
      final command = t.widget<TRButton>(find.widgetWithText(TRButton, 'Save'));
      expect(command.intent, TRIntent.primary);
      expect(command.appearance, TRAppearance.solid);
    },
  );
  testWidgets(
    'Save stays in place during loading and ignores repeat activation',
    (t) async {
      var saves = 0;
      Rect? initial;
      for (final busy in [false, true]) {
        await t.pumpWidget(
          _app(
            [
              TRPaneAction(
                label: 'Save',
                loading: busy,
                intent: TRIntent.primary,
                onPressed: () => saves++,
              ),
            ],
            phone: true,
            width: 320,
          ),
        );
        final target = find.widgetWithText(TRButton, 'Save');
        initial ??= t.getRect(target);
        expect(t.getRect(target), initial);
        expect(find.bySemanticsLabel('Save'), findsOneWidget);
        await t.tap(target);
        await t.pump();
        expect(saves, 1);
      }
    },
  );
  for (final direction in TextDirection.values) {
    testWidgets('neutral session glyphs keep mirrored targets $direction', (
      t,
    ) async {
      var calls = 0;
      await t.pumpWidget(
        _app(
          [
            TRPaneAction(
              label: 'Delete',
              icon: Icons.delete,
              intent: TRIntent.danger,
              onPressed: () {},
            ),
            TRPaneAction(
              label: 'Create',
              icon: Icons.add,
              intent: TRIntent.primary,
              onPressed: () => calls++,
            ),
          ],
          width: 320,
          phone: true,
          direction: direction,
        ),
      );
      final back = t.getRect(find.byIcon(Icons.arrow_back));
      final add = t.getRect(find.byIcon(Icons.add));
      final header = t.getRect(find.byType(TRPaneHeader));
      expectEqualGaps(
        direction == TextDirection.ltr
            ? [back.left - header.left, header.right - add.right]
            : [header.right - back.right, add.left - header.left],
      );
      for (final icon in [Icons.delete, Icons.add]) {
        final target = find.widgetWithIcon(TRIconButton, icon);
        final button = t.widget<TRIconButton>(target);
        expect(button.intent, TRIntent.neutral);
        expect(button.appearance, TRAppearance.ghost);
        expect(
          t.getSize(target),
          Size.square(TRControlMetrics.heightOf(TRUiSize.xl)),
        );
        expectVerticallyCentered(header, t.getRect(target));
      }
      expect(find.bySemanticsLabel('Create'), findsOneWidget);
      await t.tapAt(add.center);
      expect(calls, 1);
    });
    testWidgets(
      'long commands preserve title and loading geometry $direction',
      (t) async {
        final label = 'Save changes ' * 12;
        Rect? initial;
        for (final busy in [false, true]) {
          await t.pumpWidget(
            _app(
              [
                TRPaneAction(
                  label: 'Another long action ' * 5,
                  onPressed: () {},
                ),
                TRPaneAction(label: label, loading: busy, onPressed: () {}),
              ],
              width: 320,
              scale: 2,
              phone: true,
              direction: direction,
            ),
          );
          expect(t.takeException(), isNull);
          expect(find.byType(TRMenu), findsOneWidget);
          final button = t.getRect(find.byType(TRButton).last);
          initial ??= button;
          expect(button, initial);
          expect(
            t.getRect(find.text('Edit')).width,
            greaterThanOrEqualTo(TRMeasurements.measureXs),
          );
          expect(find.bySemanticsLabel(label), findsOneWidget);
          expectVerticallyCentered(
            t.getRect(find.byType(TRPaneHeader)),
            button,
          );
          if (!busy) {
            await t.tap(find.byType(TRMenu));
            await t.pumpAndSettle();
            expect(t.takeException(), isNull);
            await t.tap(find.text('Another long action ' * 5));
            await t.pumpAndSettle();
          }
        }
      },
    );
  }
}
