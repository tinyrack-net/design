import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  late BuildContext host;
  Widget app(bool reduced) => MaterialApp(
    theme: TinyrackTheme.light(),
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: TRFeedbackRegion(
          semanticLabel: 'Feedback',
          child: Builder(
            builder: (context) {
              host = context;
              return const SizedBox.expand();
            },
          ),
        ),
      ),
    ),
  );
  void enqueue() {
    TRSnackbar.show(
      host,
      message: 'Archived',
      actionLabel: 'Undo',
      onAction: () => fail('Unexpected action'),
    );
    TRToast.show(host, message: 'Failed', variant: TRStatusVariant.danger);
  }

  const second = Duration(seconds: 1);
  const tick = Duration(milliseconds: 1);
  final saved = find.text('Saved');
  final archived = find.text('Archived');
  final failed = find.text('Failed');

  testWidgets('reduced toast expires exactly at its reading deadline', (
    t,
  ) async {
    await t.pumpWidget(app(true));
    TRToast.show(host, message: 'Saved');
    await t.pump();
    await t.pump(second * 3 - tick);
    expect(saved, findsOneWidget);
    await t.pump(tick);
    expect(saved, findsNothing);
  });

  testWidgets(
    'reducing during entry completes it without replay or timer reset',
    (t) async {
      await t.pumpWidget(app(false));
      TRToast.show(host, message: 'Saved');
      await t.pump();
      await t.pump(const Duration(milliseconds: 40));
      final entering = t.getCenter(saved);
      await t.pumpWidget(app(true));
      final settled = t.getCenter(saved);
      expect(settled.dy, lessThan(entering.dy));
      await t.pumpWidget(app(false));
      expect(t.getCenter(saved), settled);
      await t.pumpWidget(app(true));
      await t.pump(const Duration(milliseconds: 2960));
      expect(saved, findsNothing);
    },
  );

  testWidgets('reducing during exit advances the queue only once', (t) async {
    await t.pumpWidget(app(false));
    enqueue();
    await t.pump();
    await t.pump(second);
    await t.pump(second * 5);
    await t.pump(const Duration(milliseconds: 40));
    expect(archived, findsOneWidget);
    await t.pumpWidget(app(true));
    expect(failed, findsOneWidget);
    await t.pump(second * 5 - tick);
    expect(failed, findsOneWidget);
    await t.pump(tick);
    expect(failed, findsNothing);
  });

  for (final focus in [false, true]) {
    testWidgets(
      'action ${focus ? 'focus' : 'hover'} pauses remaining time across motion changes',
      (t) async {
        await t.pumpWidget(app(true));
        enqueue();
        await t.pump();
        await t.pump(second * 2);
        final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
        if (focus) {
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
        } else {
          await mouse.addPointer(location: t.getCenter(archived));
        }
        await t.pump();
        await t.pumpWidget(app(false));
        await t.pump(second * 10);
        await t.pumpWidget(app(true));
        expect(archived, findsOneWidget);
        if (focus) {
          FocusManager.instance.primaryFocus!.unfocus();
        } else {
          await mouse.removePointer();
        }
        await t.pump();
        await t.pump(second * 4 - tick);
        expect(archived, findsOneWidget);
        await t.pump(tick);
        expect(failed, findsOneWidget);
        await t.pumpWidget(const SizedBox());
      },
    );
  }

  for (final dismiss in [false, true]) {
    for (final duringDrag in [false, true]) {
      testWidgets(
        'reduce during ${duringDrag ? 'drag' : 'settling'}: dismiss=$dismiss',
        (t) async {
          await t.pumpWidget(app(false));
          enqueue();
          await t.pumpAndSettle();
          final origin = t.getCenter(archived);
          final drag = await t.startGesture(origin);
          await drag.moveBy(const Offset(24, 0));
          await drag.moveBy(Offset(dismiss ? 210 : 50, 0));
          await t.pump();
          final moved = t.getCenter(archived);
          expect(moved.dx, greaterThan(origin.dx));
          if (duringDrag) {
            await t.pumpWidget(app(true));
            expect(t.getCenter(archived), moved);
            await drag.moveBy(const Offset(10, 0));
            await t.pump();
            expect(t.getCenter(archived).dx, moved.dx + 10);
          }
          await drag.up();
          await t.pump();
          if (!duringDrag) {
            await t.pump(const Duration(milliseconds: 16));
            expect(t.getCenter(archived), isNot(origin));
            await t.pumpWidget(app(true));
          }
          if (dismiss) {
            expect(failed, findsOneWidget);
          } else {
            expect(t.getCenter(archived), origin);
          }
          await t.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
