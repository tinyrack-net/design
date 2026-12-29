import 'dart:typed_data';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import '../../support/geometry.dart';

Widget _app(Widget child, {double width = 390}) => MaterialApp(
  theme: TinyrackTheme.dark(),
  home: MediaQuery(
    data: MediaQueryData(size: Size(width, 800), disableAnimations: true),
    child: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: child),
      ),
    ),
  ),
);

Rect _frame(WidgetTester tester) => tester.getRect(
  find
      .descendant(
        of: find.byType(TRChatComposer),
        matching: find.byType(AnimatedContainer),
      )
      .first,
);

// A 1x1 transparent PNG.
final _png = Uint8List.fromList(const [
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0x00, 0x00, 0x00, 0x0d, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4, 0x89, 0x00, 0x00, 0x00,
  0x0a, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9c, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0d, 0x0a, 0x2d, 0xb4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4e, 0x44, 0xae, 0x42, 0x60, 0x82,
]);

void main() {
  testWidgets('nested tool feedback fits the disclosure clip on both sides', (
    t,
  ) async {
    for (final direction in TextDirection.values) {
      await t.pumpWidget(
        _app(
          Directionality(
            textDirection: direction,
            child: TRChatToolDisclosure(
              icon: LucideIcons.layers,
              label: 'Tools',
              compact: true,
              open: true,
              status: TRChatToolStatus.succeeded,
              statusLabel: 'Done',
              details: TRChatToolDisclosure.action(
                icon: LucideIcons.layers,
                label: 'Read',
                nested: true,
                status: TRChatToolStatus.succeeded,
                statusLabel: 'Done',
                onPressed: () {},
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final group = t.getRect(find.byType(TRChatToolDisclosure).first);
      final row = find.byType(TRChatToolDisclosure).last;
      final ink = find
          .descendant(of: row, matching: find.byType(AnimatedContainer))
          .first;
      final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer();
      final point = t.getCenter(row);
      await mouse.moveTo(point);
      for (final pressed in [false, true]) {
        if (pressed) await mouse.down(point);
        await t.pumpAndSettle();
        final rect = t.getRect(ink);
        expect(rect.left, greaterThanOrEqualTo(group.left));
        expect(rect.right, lessThanOrEqualTo(group.right));
        expectEqualGaps([
          t.getRect(row).left - rect.left,
          rect.right - t.getRect(row).right,
        ]);
      }
      await mouse.up();
      await mouse.removePointer();
    }
  });
  for (final direction in TextDirection.values) {
    testWidgets(
      'ghost ink follows both chat edges with full targets in $direction',
      (tester) async {
        for (final size in [TRUiSize.md, TRUiSize.xl]) {
          var taps = 0;
          Widget button(IconData icon) => TRIconButton(
            icon: Icon(icon),
            label: 'Copy',
            appearance: TRAppearance.ghost,
            uiSize: size,
            onPressed: () {
              taps++;
            },
          );
          await tester.pumpWidget(
            _app(
              Directionality(
                textDirection: direction,
                child: MediaQuery(
                  data: MediaQueryData(
                    textScaler: TextScaler.linear(
                      size == TRUiSize.xl ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const TRChatInset(
                        child: TRChatUserBubble(child: Text('Ask')),
                      ),
                      TRChatInset.actions(
                        user: true,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            button(LucideIcons.copy),
                            button(LucideIcons.pencil),
                          ],
                        ),
                      ),
                      TRChatResponse(
                        body: const TRChatInset(child: Text('Read')),
                        footer: TRChatInset.actions(
                          child: button(LucideIcons.gitBranch),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          final bubble = tester.getRect(
            find.descendant(
              of: find.byType(TRChatUserBubble),
              matching: find.byType(DecoratedBox),
            ),
          );
          final body = tester.getRect(find.text('Read'));
          final rtl = direction == TextDirection.rtl;
          for (final (icon, anchor, right) in [
            (LucideIcons.pencil, bubble, !rtl),
            (LucideIcons.gitBranch, body, rtl),
          ]) {
            final glyph = find.byIcon(icon);
            final ink = tester.getRect(glyph);
            final target = tester.getRect(
              find.ancestor(of: glyph, matching: find.byType(TRIconButton)),
            );
            expectVerticallyCentered(target, ink);
            expect(
              right ? ink.right : ink.left,
              right ? anchor.right : anchor.left,
            );
            expect(target.size, Size.square(TRControlMetrics.heightOf(size)));
            final press = await tester.startGesture(
              Offset(
                right ? target.right - 1 : target.left + 1,
                target.center.dy,
              ),
            );
            await tester.pump();
            expect(tester.getRect(glyph), ink);
            await press.up();
            await tester.pumpAndSettle();
          }
          expect(taps, 2);
        }
      },
    );
    testWidgets('bubble and response align to opposite edges in $direction', (
      tester,
    ) async {
      for (final scale in [1.0, 1.5]) {
        await tester.pumpWidget(
          _app(
            Directionality(
              textDirection: direction,
              child: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TRChatUserBubble(child: Text('Ask')),
                    TRChatResponse(body: Text('Read'), footer: Text('Done')),
                  ],
                ),
              ),
            ),
          ),
        );
        final bubble = tester.getRect(
          find.descendant(
            of: find.byType(TRChatUserBubble),
            matching: find.byType(DecoratedBox),
          ),
        );
        final ask = tester.getRect(find.text('Ask'));
        final body = tester.getRect(find.text('Read'));
        final footer = tester.getRect(find.text('Done'));
        final rail = tester.getRect(find.byType(TRChatResponse));
        expectEqualGaps([ask.left - bubble.left, bubble.right - ask.right]);
        expectEqualGaps([ask.top - bubble.top, bubble.bottom - ask.bottom]);
        expectNoSurfaceOverlap([bubble, body, footer]);
        final rtl = direction == TextDirection.rtl;
        expect(rtl ? bubble.left : bubble.right, rtl ? rail.left : rail.right);
        for (final part in [body, footer]) {
          expect(rtl ? part.right : part.left, rtl ? rail.right : rail.left);
        }
        expect(body.height, greaterThan(ask.height));
      }
    });
  }

  testWidgets('compact transcript keeps the same height across states', (
    tester,
  ) async {
    for (final status in TRChatToolStatus.values) {
      await tester.pumpWidget(
        _app(
          width: 800,
          TRChatToolDisclosure(
            icon: LucideIcons.layers,
            label: 'Read',
            status: status,
            statusLabel: 'Done',
            compact: true,
            details: const SizedBox(),
          ),
        ),
      );
      expect(tester.getSize(find.byType(TRChatToolDisclosure)).height, 44);
    }
  });
  group('TRChatComposer slots', () {
    testWidgets('leading, toolbar, accessory and send share one line, in '
        'order, inside the frame', (tester) async {
      await tester.pumpWidget(
        _app(
          TRChatComposer(
            onSend: (_) {},
            leading: TRIconButton(
              key: const ValueKey('attach'),
              label: 'Attach',
              appearance: TRAppearance.ghost,
              icon: const Icon(LucideIcons.plus),
              onPressed: () {},
            ),
            toolbar: const Text('model', key: ValueKey('model')),
            accessory: const TRChatUsageMeter(
              key: ValueKey('meter'),
              value: .4,
              label: 'Context 40%',
            ),
          ),
        ),
      );
      final frame = _frame(tester);
      final attach = tester.getRect(find.byKey(const ValueKey('attach')));
      final model = tester.getRect(find.byKey(const ValueKey('model')));
      final meter = tester.getRect(find.byKey(const ValueKey('meter')));
      final send = tester.getRect(find.bySemanticsLabel('Send'));
      expect(attach.right, lessThanOrEqualTo(model.left));
      expect(model.right, lessThanOrEqualTo(meter.left));
      expect(meter.right, lessThanOrEqualTo(send.left));
      for (final r in [attach, meter]) {
        expect(r.center.dy, moreOrLessEquals(send.center.dy, epsilon: .5));
      }
      expect(model.center.dy, moreOrLessEquals(send.center.dy, epsilon: .5));
      // Equal start and end insets: the attach button mirrors Send.
      expect(
        attach.left - frame.left,
        moreOrLessEquals(frame.right - send.right, epsilon: .5),
      );
      // The field's text starts at the same edge as the attach glyph area.
      expect(frame.contains(attach.topLeft), isTrue);
    });

    testWidgets('attachments sit above the field and empty sends follow '
        'canSendEmpty', (tester) async {
      String? sent;
      var removed = false;
      Widget build(bool canSendEmpty) => _app(
        TRChatComposer(
          onSend: (text) => sent = text,
          canSendEmpty: canSendEmpty,
          attachments: [
            TRChatAttachment(
              key: const ValueKey('shot'),
              name: 'shot.png',
              image: MemoryImage(_png),
              onRemove: () => removed = true,
            ),
            const TRChatAttachment(
              key: ValueKey('doc'),
              name: 'notes.txt',
              detail: '2 KB',
            ),
          ],
        ),
      );
      await tester.pumpWidget(build(false));
      final shot = tester.getRect(find.byKey(const ValueKey('shot')));
      final field = tester.getRect(find.byType(TRTextField));
      expect(shot.bottom, lessThanOrEqualTo(field.top));
      expect(shot.width, moreOrLessEquals(TRChatAttachment.extent));
      expect(shot.height, moreOrLessEquals(TRChatAttachment.extent));
      expect(_frame(tester).contains(shot.topLeft), isTrue);
      final doc = tester.getRect(find.byKey(const ValueKey('doc')));
      expect(doc.height, moreOrLessEquals(TRChatAttachment.extent));
      expect(doc.center.dy, moreOrLessEquals(shot.center.dy, epsilon: .5));

      await tester.tap(find.bySemanticsLabel('Remove'));
      expect(removed, isTrue);
      // Only the removable one offers the button.
      expect(find.bySemanticsLabel('Remove'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Send'));
      expect(sent, isNull);
      await tester.pumpWidget(build(true));
      await tester.tap(find.bySemanticsLabel('Send'));
      expect(sent, '');
    });

    testWidgets('uploading and failed attachments say so', (tester) async {
      await tester.pumpWidget(
        _app(
          TRChatComposer(
            onSend: (_) {},
            attachments: const [
              TRChatAttachment(name: 'a.pdf', uploading: true, progress: .5),
              TRChatAttachment(name: 'b.pdf', error: 'Too large'),
            ],
          ),
        ),
      );
      expect(find.byType(TRSpinner), findsOneWidget);
      final failed = tester.getSemantics(find.bySemanticsLabel('b.pdf').first);
      expect(failed.value, 'Too large');
    });
  });

  group('TRChatJumpButton', () {
    testWidgets('hidden, it neither paints nor takes taps', (tester) async {
      var taps = 0;
      Widget build(bool visible) => _app(
        Stack(
          children: [
            const SizedBox(height: 200),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: TRChatJumpButton(
                visible: visible,
                label: 'Jump to latest',
                onPressed: () => taps++,
              ),
            ),
          ],
        ),
      );
      await tester.pumpWidget(build(false));
      expect(find.bySemanticsLabel('Jump to latest'), findsNothing);
      await tester.tap(find.byType(TRIconButton), warnIfMissed: false);
      expect(taps, 0);

      await tester.pumpWidget(build(true));
      await tester.tap(find.bySemanticsLabel('Jump to latest'));
      expect(taps, 1);
      // Centred in its slot.
      final button = tester.getRect(find.byType(TRIconButton));
      final slot = tester.getRect(find.byType(TRChatJumpButton));
      expect(button.center.dx, moreOrLessEquals(slot.center.dx, epsilon: .5));
    });
  });

  group('TRChatUsageMeter', () {
    testWidgets('a tap opens details and the label is announced', (
      tester,
    ) async {
      var opened = 0;
      await tester.pumpWidget(
        _app(
          TRChatUsageMeter(
            value: .95,
            label: 'Context 95%',
            onPressed: () => opened++,
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Context 95%').first);
      expect(opened, 1);
      final meter = tester.widget<TRRadialMeter>(find.byType(TRRadialMeter));
      expect(meter.variant, TRStatusVariant.danger);
      expect(meter.value, moreOrLessEquals(95));
    });
  });

  group('TRChatConnectionDot', () {
    testWidgets('announces its state', (tester) async {
      await tester.pumpWidget(
        _app(
          const TRChatConnectionDot(
            state: TRChatConnection.disconnected,
            label: 'Offline',
          ),
        ),
      );
      expect(find.bySemanticsLabel('Offline'), findsOneWidget);
    });
  });
}
