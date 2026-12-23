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
  testWidgets('pending requests share one width and the text rail', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const TRChatRequestCard(
          icon: LucideIcons.keyRound,
          title: 'Tea or coffee?',
          eyebrow: 'example.com',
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
    // Short and long requests stack on one edge instead of hugging content.
    expect(frame.width, 420);
    final rail = frame.left + TRSpacing.large;
    expect(tester.getTopLeft(find.text('Tea')).dx, rail);
    expect(tester.getTopLeft(find.text('Tea or coffee?')).dx, rail);
    expect(tester.getTopLeft(find.byIcon(LucideIcons.keyRound)).dx, rail);
    // Context, heading, and body have separate spacing roles.
    final eyebrow = tester.getRect(find.text('example.com'));
    final title = tester.getRect(find.text('Tea or coffee?'));
    expect(title.top - eyebrow.bottom, TRSpacing.small);
    final body = tester.getRect(find.text('Tea'));
    expect(body.top - title.bottom, TRSpacing.large);
    expect(frame.bottom - body.bottom, eyebrow.top - frame.top);
    // The border paints inside the inset; it never shifts the content.
    expect(
      eyebrow.top - frame.top,
      TRSpacing.large + TRControlMetrics.borderWidth,
    );
  });

  testWidgets('the primary action sits at the trailing corner', (tester) async {
    await tester.pumpWidget(
      _app(
        TRChatRequestCard(
          icon: LucideIcons.keyRound,
          title: 'Sign in?',
          secondaryActions: [
            TRButton(onPressed: () {}, child: const Text('Not now')),
          ],
          actions: [
            TRButton(onPressed: () {}, child: const Text('Deny')),
            TRButton(onPressed: () {}, child: const Text('Allow')),
          ],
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
    final buttons = [
      for (final l in ['Not now', 'Deny', 'Allow'])
        tester.getRect(
          find.ancestor(of: find.text(l), matching: find.byType(TRButton)),
        ),
    ];
    final inner = frame.deflate(TRSpacing.large);
    expect(buttons[0].left, closeTo(inner.left, .01));
    expect(buttons[2].right, closeTo(inner.right, .01));
    expect(buttons[2].left - buttons[1].right, closeTo(TRSpacing.small, .01));
    expect(
      frame.bottom - buttons[2].bottom - TRSpacing.medium,
      closeTo(TRControlMetrics.borderWidth, .01),
    );
    for (final b in buttons) {
      expect(b.top, closeTo(buttons[0].top, .01));
    }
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
            uiSize: TRUiSize.md,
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
          eyebrow: 'sandbox-1',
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
    expect(find.text('sandbox-1'), findsOneWidget);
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
