import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: TinyrackTheme.dark(),
  home: Scaffold(
    body: MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 420, child: child),
      ),
    ),
  ),
);

void main() {
  testWidgets('short questions hug the content on the leading edge', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const TRChatRequestCard(
          icon: LucideIcons.keyRound,
          title: 'Tea or coffee?',
          body: Text('Tea'),
        ),
      ),
    );
    final frame = tester.getRect(
      find
          .descendant(
            of: find.byType(TRChatRequestCard),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect(frame.left, tester.getTopLeft(find.byType(TRChatRequestCard)).dx);
    expect(frame.width, lessThan(TRMeasurements.measureXl));
    expect(
      tester.getTopLeft(find.text('Tea')).dx,
      frame.left + TRSpacing.large,
    );
  });
  testWidgets(
    'response keeps its body and height when progress becomes an action',
    (tester) async {
      Widget response(Widget footer) =>
          _app(TRChatResponse(body: const Text('Answer'), footer: footer));
      await tester.pumpWidget(
        response(
          const TRChatStatusRow(
            label: 'Writing…',
            status: TRChatToolStatus.running,
          ),
        ),
      );
      final before = tester.getRect(find.byType(TRChatResponse));
      final body = tester.getRect(find.text('Answer'));
      await tester.pumpWidget(
        response(
          TRIconButton(
            icon: const Icon(LucideIcons.copy),
            uiSize: TRUiSize.sm,
            onPressed: () {},
            label: 'Copy',
          ),
        ),
      );
      expect(tester.getRect(find.byType(TRChatResponse)), before);
      expect(tester.getRect(find.text('Answer')), body);
      expect(
        tester.getCenter(find.byType(TRIconButton)).dy - body.bottom,
        TRSpacing.extraSmall + TRControlMetrics.heightOf(TRUiSize.md) / 2,
      );
    },
  );

  testWidgets('a pending request shows its content and actions', (
    tester,
  ) async {
    var approved = 0;
    await tester.pumpWidget(
      _app(
        TRChatRequestCard(
          icon: LucideIcons.shieldQuestion,
          title: 'Run a command?',
          description: 'rm -rf build on sandbox-1',
          body: const Text('details'),
          actions: [
            TRButton(onPressed: () {}, child: const Text('Deny')),
            TRButton(
              intent: TRIntent.primary,
              onPressed: () => approved++,
              child: const Text('Allow'),
            ),
          ],
        ),
      ),
    );
    expect(find.text('Run a command?'), findsOneWidget);
    expect(find.text('rm -rf build on sandbox-1'), findsOneWidget);
    expect(find.text('details'), findsOneWidget);
    await tester.tap(find.text('Allow'));
    expect(approved, 1);
  });

  testWidgets('a resolved request collapses to one line without actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        TRChatRequestCard(
          icon: LucideIcons.shieldQuestion,
          title: 'Run a command?',
          body: const Text('details'),
          resolvedLabel: 'Allowed',
          actions: [TRButton(onPressed: () {}, child: const Text('Allow'))],
        ),
      ),
    );
    expect(find.text('Run a command? · Allowed'), findsOneWidget);
    expect(find.text('details'), findsNothing);
    expect(find.text('Allow'), findsNothing);
    expect(
      tester.getSize(find.byType(TRChatRequestCard)).height,
      lessThan(TRControlMetrics.heightOf(TRUiSize.md)),
    );
  });

  testWidgets('actions wrap on a narrow card instead of overflowing', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 220,
          child: TRChatRequestCard(
            icon: LucideIcons.keyRound,
            title: 'Sign in to GitHub',
            actions: [
              TRButton(onPressed: () {}, child: const Text('Not now')),
              TRButton(
                onPressed: () {},
                child: const Text('Save and continue'),
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
