import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

Finder face(Finder button) => find
    .descendant(
      of: button,
      matching: find.byWidgetPredicate(
        (w) => w is AnimatedContainer && w.decoration is BoxDecoration,
      ),
    )
    .first;
Widget app(
  Widget child,
  TRUiSize size,
  TextDirection direction, {
  double scale = 1,
}) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(
    body: MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 800),
        textScaler: TextScaler.linear(scale),
      ),
      child: Directionality(
        textDirection: direction,
        child: TRUiDensityScope(
          controlSize: size,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 358, child: child),
          ),
        ),
      ),
    ),
  ),
);
void main() {
  for (final direction in TextDirection.values) {
    for (final size in TRUiSize.values) {
      testWidgets(
        'approval balances actual painted gaps and taps at both edges $size $direction',
        (t) async {
          var calls = 0;
          final action = TRButton(
            intent: TRIntent.primary,
            onPressed: () => calls++,
            child: const Text('Allow once'),
          );
          await t.pumpWidget(
            app(
              TRChatRequestCard(
                icon: Icons.info,
                title: 'Read?',
                body: const TRCodeBlock(code: 'README.md'),
                secondaryActions: [
                  TRButton(
                    appearance: TRAppearance.ghost,
                    onPressed: () {},
                    child: const Text('Deny'),
                  ),
                ],
                actions: [
                  action,
                  const TRMenu.icon(
                    label: 'More',
                    icon: Icon(Icons.expand_more),
                    menuChildren: [Text('More options')],
                  ),
                ],
              ),
              size,
              direction,
            ),
          );
          await t.pumpAndSettle();
          final hit = t.getRect(find.byWidget(action));
          final surface = t.getRect(face(find.byWidget(action)));
          final body = t.getRect(find.byType(TRCodeBlock));
          final card = t.getRect(find.byType(TRChatRequestCard));
          expect(hit.height, TRControlMetrics.heightOf(size));
          expect(surface.height, TRControlMetrics.heightOf(size.compactStep));
          expectVerticallyCentered(hit, surface);
          expectVerticallyCentered(surface, t.getRect(find.text('Allow once')));
          expectVerticallyCentered(surface, t.getRect(find.byType(TRMenu)));
          expectNoSurfaceOverlap([body, hit]);
          final deny = t.getRect(find.widgetWithText(TRButton, 'Deny'));
          final top =
              surface.top - (deny.top == hit.top ? body.bottom : deny.bottom);
          if (deny.top != hit.top) {
            expect(deny.top - body.bottom, TRSpacing.medium);
            expect(hit.top - deny.bottom, TRSpacing.small);
          }
          final bottom =
              card.bottom - TRControlMetrics.borderWidth - surface.bottom;
          if (deny.top == hit.top) {
            expectEqualGaps([top, bottom]);
          }
          expect(bottom, greaterThanOrEqualTo(TRSpacing.medium));
          expect(top, greaterThanOrEqualTo(TRSpacing.medium));
          for (final dy in [hit.top + 1, hit.bottom - 1]) {
            await t.tapAt(Offset(hit.center.dx, dy));
            await t.pumpAndSettle();
          }
          expect(calls, 2);
        },
      );
    }
    for (final style in TRAppearance.values) {
      testWidgets(
        'framed $style target, hover, focus, loading, press and larger type $direction',
        (t) async {
          var calls = 0;
          Widget view({double scale = 1, bool busy = false}) => app(
            TRCardFooter(
              children: [
                TRButton(
                  appearance: style,
                  loading: busy,
                  onPressed: () => calls++,
                  child: const Text('Save'),
                ),
              ],
            ),
            TRUiSize.xl,
            direction,
            scale: scale,
          );
          await t.pumpWidget(view());
          await t.pumpAndSettle();
          final button = find.byType(TRButton);
          final paint = face(button);
          final rect = t.getRect(paint);
          expect(rect.height, 40);
          expect(t.getSize(button).height, 48);
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pumpAndSettle();
          expect(t.getRect(paint), rect);
          final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
          await mouse.addPointer(location: rect.center);
          addTearDown(mouse.removePointer);
          await t.pumpAndSettle();
          expect(t.getRect(paint), rect);
          await mouse.down(rect.center);
          await t.pumpAndSettle();
          expect(t.getSize(paint), rect.size);
          await mouse.up();
          await t.pumpAndSettle();
          expect(calls, 1);
          await t.pumpWidget(view(busy: true));
          await t.pump();
          expect(t.getSize(paint).height, 40);
          await t.tap(button);
          expect(calls, 1);
          await t.pumpWidget(view(scale: 2));
          await t.pumpAndSettle();
          final text = t.getRect(find.text('Save'));
          final scaled = t.getRect(paint);
          expect(text.top, greaterThan(scaled.top));
          expect(text.bottom, lessThan(scaled.bottom));
        },
      );
    }
  }
  testWidgets('framed icon keeps a square surface and full semantics target', (
    t,
  ) async {
    var calls = 0;
    await t.pumpWidget(
      app(
        TRCardFooter(
          children: [
            TRIconButton(
              icon: const Icon(Icons.save),
              label: 'Save',
              onPressed: () => calls++,
            ),
          ],
        ),
        TRUiSize.xl,
        TextDirection.ltr,
      ),
    );
    await t.pumpAndSettle();
    final action = find.byType(TRIconButton);
    final target = t.getRect(action);
    final ink = t.getRect(face(action));
    expect(ink.size, const Size.square(40));
    expect(ink.center, target.center);
    expect(
      t.getSemantics(find.bySemanticsLabel('Save').last).rect.size,
      const Size.square(48),
    );
    await t.tapAt(target.centerLeft + const Offset(1, 0));
    expect(calls, 1);
  });
  testWidgets('only framed commands use the smaller face', (t) async {
    TRButton action(String s) => TRButton(onPressed: () {}, child: Text(s));
    for (final child in [
      TRCard(child: TRCardFooter(children: [action('Go')])),
      TRSettingsForm(children: [action('Go')]),
      TRDialog(title: const Text('Edit'), actions: action('Go')),
      TRAlertDialog(title: const Text('Confirm'), actions: [action('Go')]),
      TRDrawer(content: const Text('Filter'), actions: action('Go')),
    ]) {
      await t.pumpWidget(app(child, TRUiSize.xl, TextDirection.ltr));
      await t.pumpAndSettle();
      final command = find.widgetWithText(TRButton, 'Go');
      expect(t.getSize(command).height, 48);
      expect(
        t.getSize(face(command)).height,
        40,
        reason: child.runtimeType.toString(),
      );
    }
    await t.pumpWidget(app(action('Go'), TRUiSize.xl, TextDirection.ltr));
    expect(t.getSize(face(find.byType(TRButton))).height, 48);
  });
}
