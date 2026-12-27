import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _app(Widget child) => MaterialApp(
  theme: TinyrackTheme.dark(),
  home: Scaffold(
    body: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 420, child: child),
        ),
      ),
    ),
  ),
);

void main() {
  for (final direction in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      testWidgets(
        'split decision owns two touching targets $direction $density',
        (t) async {
          int run = 0, extra = 0;
          await t.pumpWidget(
            _app(
              Directionality(
                textDirection: direction,
                child: TRUiDensityScope(
                  density: density,
                  child: TRChatRequestCard(
                    title: 'Run?',
                    icon: LucideIcons.play,
                    body: const TRCodeBlock(code: 'run', inset: true),
                    secondaryActions: [
                      TRButton(
                        appearance: TRAppearance.outline,
                        onPressed: () {},
                        child: const Text('No'),
                      ),
                    ],
                    actions: [
                      TRMenu.split(
                        trigger: const Text('Run'),
                        primaryAction: () => run++,
                        label: 'Options',
                        menuChildren: [
                          TRMenuItem(
                            onPressed: () => extra++,
                            child: const Text('Later'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          final halves = find.descendant(
            of: find.byType(TRMenu),
            matching: find.byType(TRButton),
          );
          final left = t.getRect(halves.first), right = t.getRect(halves.last);
          expect(left.expandToInclude(right), t.getRect(find.byType(TRMenu)));
          expect(
            left.width + right.width,
            t.getSize(find.byType(TRMenu)).width,
          );
          expect(left.height, right.height);
          expect(left.center.dy, t.getCenter(find.text('No')).dy);
          Finder face(Finder target) => find
              .descendant(of: target, matching: find.byType(AnimatedContainer))
              .first;
          final a = t.getRect(face(halves.first)),
              b = t.getRect(face(halves.last));
          expect(a.height, b.height);
          expect(a.top, b.top);
          expect(
            direction == TextDirection.ltr ? a.right : a.left,
            direction == TextDirection.ltr ? b.left : b.right,
          );
          final gesture = await t.startGesture(left.center);
          await t.pumpAndSettle();
          expect(t.getRect(face(halves.first)), a);
          await gesture.up();
          await t.pumpAndSettle();
          expect(run, 1);
          await t.tap(halves.last);
          await t.pumpAndSettle();
          expect(run, 1);
          expect(extra, 0);
          await t.tap(find.text('Later'));
          await t.pumpAndSettle();
          expect(extra, 1);
          expect(run, 1);
        },
      );
    }
  }
  for (final direction in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      testWidgets(
        'embedded request fields and action faces share rails $direction $density',
        (t) async {
          final focus = FocusNode();
          addTearDown(focus.dispose);
          await t.pumpWidget(
            _app(
              Directionality(
                textDirection: direction,
                child: TRUiDensityScope(
                  density: density,
                  child: TRChatRequestCard(
                    title: 'Sign in',
                    icon: LucideIcons.keyRound,
                    body: TRSettingsForm(
                      children: [
                        TRTextField(label: 'Email', focusNode: focus),
                        TRNavigationRow.toggle(
                          label: const Text('Notify'),
                          checked: true,
                          onChanged: (_) {},
                        ),
                      ],
                    ),
                    secondaryActions: [
                      TRButton(
                        appearance: TRAppearance.outline,
                        onPressed: () {},
                        child: const Text('Later'),
                      ),
                    ],
                    actions: [
                      TRButton(
                        intent: TRIntent.primary,
                        onPressed: () {},
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          final card = t.getRect(find.byType(TRChatRequestCard));
          final form = t.getRect(find.byType(TRSettingsForm));
          final title = t.getRect(find.text('Sign in'));
          final email = t.getRect(find.text('Email'));
          final toggle = t.getRect(find.text('Notify'));
          double start(Rect r) =>
              direction == TextDirection.ltr ? r.left : r.right;
          expect(start(email), start(title));
          expect(start(toggle), start(title));
          expect(form.left, card.left + TRControlMetrics.borderWidth);
          expect(form.right, card.right - TRControlMetrics.borderWidth);
          await t.tapAt(Offset(form.left + 1, email.center.dy));
          await t.pumpAndSettle();
          expect(focus.hasPrimaryFocus, isTrue);
          expect(t.getRect(find.text('Email')), email);
          Rect face(String label) => t.getRect(
            find
                .descendant(
                  of: find.widgetWithText(TRButton, label),
                  matching: find.byWidgetPredicate(
                    (w) =>
                        w is AnimatedContainer && w.decoration is BoxDecoration,
                  ),
                )
                .first,
          );
          expect(face('Later').height, face('Save').height);
          expect(face('Later').center.dy, face('Save').center.dy);
          expect(start(face('Later')), start(title));
          expect(
            direction == TextDirection.ltr
                ? card.right - face('Save').right
                : face('Save').left - card.left,
            (start(card) - start(face('Later'))).abs(),
          );
        },
      );
    }
  }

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
    final rail = frame.left + TRSpacing.large + TRControlMetrics.borderWidth;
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
    final inner = frame.deflate(TRSpacing.large + TRControlMetrics.borderWidth);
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
      TRControlMetrics.heightOf(TRUiSize.md),
    );
  });

  testWidgets('an answered request shares the rhythm of activity rows', (
    tester,
  ) async {
    TRChatToolDisclosure row(String label, {bool before = false}) =>
        TRChatToolDisclosure(
          compact: true,
          joinBefore: before,
          joinAfter: !before,
          icon: LucideIcons.terminal,
          label: label,
          status: TRChatToolStatus.succeeded,
          statusLabel: 'Done',
          details: const Text('Output'),
        );
    Future<void> show(String title) => tester.pumpWidget(
      _app(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            row('Before'),
            TRChatRequestCard(
              icon: LucideIcons.messageCircleQuestionMark,
              title: title,
              resolvedLabel: 'Yes',
            ),
            row('After', before: true),
          ],
        ),
      ),
    );
    await show('Go?');
    Rect at(String text) => tester.getRect(find.textContaining(text));
    expect(at('Go?').left, at('Before').left);
    expect(at('Go?').height, at('Before').height);
    expect(at('Go?').center.dy - at('Before').center.dy, closeTo(32, 0.5));
    expect(at('After').center.dy - at('Go?').center.dy, closeTo(32, 0.5));
    final above = at('Go?').top - at('Before').bottom;

    await show('Long question ' * 12);
    final long = at('Long question');
    expect(long.top - at('Before').bottom, lessThanOrEqualTo(above));
    expect(
      long.top - at('Before').bottom,
      closeTo(at('After').top - long.bottom, 0.5),
    );
    final icon = tester.getRect(
      find.byIcon(LucideIcons.messageCircleQuestionMark),
    );
    expect(icon.center.dy, closeTo(long.top + at('Before').height / 2, 1));
    expect(tester.takeException(), isNull);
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
