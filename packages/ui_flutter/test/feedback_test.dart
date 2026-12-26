import 'dart:ui' show PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  late BuildContext host;
  var taps = 0;
  Widget app({double height = 80, double keyboard = 0, bool mobile = false}) =>
      MaterialApp(
        theme: mobile ? TinyrackTheme.dark() : TinyrackTheme.light(),
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              viewInsets: EdgeInsets.only(bottom: keyboard),
              textScaler: TextScaler.linear(mobile ? 1.8 : 1),
            ),
            child: Directionality(
              textDirection: mobile ? TextDirection.rtl : TextDirection.ltr,
              child: TRFeedbackRegion(
                semanticLabel: 'Feedback',
                child: Builder(
                  builder: (context) {
                    host = context;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => taps++,
                      child: Stack(
                        children: [
                          if (height > 0)
                            Positioned(
                              left: mobile ? 0 : 200,
                              right: 0,
                              bottom: keyboard,
                              height: height,
                              child: const TRFeedbackAnchor(
                                child: ColoredBox(color: Colors.blue),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
  final surface = find.byWidgetPredicate(
    (w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).boxShadow != null,
  );
  for (final mobile in [false, true]) {
    testWidgets('snackbar action label mirrors the message inset $mobile', (
      t,
    ) async {
      await t.pumpWidget(app(mobile: mobile));
      TRSnackbar.show(
        host,
        message: 'Saved',
        actionLabel: 'Undo',
        onAction: () {},
      );
      await t.pumpAndSettle();
      final card = t.getRect(surface);
      final message = t.getRect(find.text('Saved'));
      final action = t.getRect(find.text('Undo'));
      expectEqualGaps(
        mobile
            ? [card.right - message.right, action.left - card.left]
            : [message.left - card.left, card.right - action.right],
      );
      await t.pumpWidget(const SizedBox());
    });
  }
  for (final mobile in [false, true]) {
    testWidgets(
      'compact live toast follows resized composer, keyboard and safe fallback $mobile',
      (t) async {
        await t.binding.setSurfaceSize(Size(mobile ? 390 : 800, 700));
        addTearDown(() => t.binding.setSurfaceSize(null));
        taps = 0;
        await t.pumpWidget(app(mobile: mobile));
        TRToast.show(host, message: 'Saved', variant: TRStatusVariant.success);
        await t.pumpAndSettle();
        final first = t.getRect(surface);
        final target = t.getRect(find.byType(TRFeedbackAnchor));
        expect(first.center.dx, target.center.dx);
        expect(first.width, lessThan(250));
        expect(first.height, greaterThanOrEqualTo(44));
        expect(target.top - first.bottom, mobile ? 16 : 20);
        await t.tapAt(first.topLeft - const Offset(8, 8));
        expect(taps, 1);
        await t.pumpWidget(app(mobile: mobile, height: 140, keyboard: 200));
        await t.pumpAndSettle();
        expectEqualGaps([
          target.top - first.bottom,
          t.getRect(find.byType(TRFeedbackAnchor)).top -
              t.getRect(surface).bottom,
        ]);
        await t.pumpWidget(app(mobile: mobile, height: 0, keyboard: 200));
        await t.pumpAndSettle();
        expect(500 - t.getRect(surface).bottom, mobile ? 48 : 64);
        await t.pump(const Duration(seconds: 2));
        TRToast.show(host, message: 'Copied');
        await t.pumpAndSettle();
        expect(find.text('Saved'), findsNothing);
        await t.pump(const Duration(seconds: 2));
        expect(find.text('Copied'), findsOneWidget);
        await t.pump(const Duration(seconds: 2));
        await t.pumpAndSettle();
        expect(surface, findsNothing);
      },
    );
  }
  testWidgets(
    'an undo survives confirmations, dismisses once and yields to queued errors',
    (t) async {
      taps = 0;
      await t.pumpWidget(app());
      TRSnackbar.show(
        host,
        message: 'Archived',
        actionLabel: 'Undo',
        onAction: () => taps++,
      );
      TRToast.show(host, message: 'Copied');
      TRToast.show(host, message: 'Failed', variant: TRStatusVariant.danger);
      await t.pumpAndSettle();
      expect(find.text('Copied'), findsNothing);
      expect(find.text('Failed'), findsNothing);
      expect(
        t.getRect(find.byType(TRFeedbackAnchor)).top -
            t.getRect(surface).bottom,
        20,
      );
      await t.tap(find.text('Undo'));
      await t.pumpAndSettle();
      expect(taps, 1);
      expect(find.text('Undo'), findsNothing);
      // The problem is read first, but the confirmation is not lost.
      expect(find.text('Failed'), findsOneWidget);
      await t.tap(find.text('Failed'));
      await t.pumpAndSettle();
      expect(find.text('Copied'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('hover protects a snackbar; leaving restores expiry', (t) async {
    await t.pumpWidget(app());
    TRSnackbar.show(
      host,
      message: 'Archived',
      actionLabel: 'Undo',
      onAction: () {},
    );
    await t.pumpAndSettle();
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: t.getCenter(find.text('Undo')));
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 12));
    await t.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
    await mouse.moveTo(Offset.zero);
    await t.pumpAndSettle();
    await t.pump(const Duration(seconds: 12));
    await t.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
    await mouse.removePointer();
  });
  for (final accessible in [false, true]) {
    testWidgets(
      'archive expires across page replacement (accessible: $accessible)',
      (t) async {
        await t.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(accessibleNavigation: accessible),
              child: TRFeedbackRegion(semanticLabel: 'Feedback', child: child!),
            ),
            home: Builder(
              builder: (context) {
                host = context;
                return const TRFeedbackAnchor(child: SizedBox());
              },
            ),
          ),
        );
        TRSnackbar.show(
          host,
          message: 'Archived',
          actionLabel: 'Undo',
          onAction: () => fail('unexpected undo'),
        );
        await t.pumpAndSettle();
        Navigator.of(host).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Next')),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('Next'), findsOneWidget);
        expect(find.text('Undo'), findsOneWidget);
        await t.pump(Duration(seconds: accessible ? 21 : 7));
        await t.pumpAndSettle();
        expect(find.text('Undo'), findsNothing);
      },
    );
  }
  testWidgets('tap and horizontal drags dismiss without undo or pass-through', (
    t,
  ) async {
    taps = 0;
    await t.pumpWidget(app());
    TRToast.show(host, message: 'Saved');
    await t.pumpAndSettle();
    await t.tap(find.text('Saved'));
    await t.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
    for (final dx in [0.0, -300.0, 300.0]) {
      TRSnackbar.show(
        host,
        message: 'Archived',
        actionLabel: 'Undo',
        onAction: () => taps++,
      );
      await t.pumpAndSettle();
      if (dx == 0) {
        await t.tap(find.text('Archived'));
      } else {
        await t.drag(surface, Offset(dx, 0));
      }
      await t.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);
    }
    expect(taps, 0);
  });
}
