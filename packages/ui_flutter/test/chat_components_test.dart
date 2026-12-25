import 'dart:ui'
    show PointerDeviceKind, Tristate, SemanticsAction, SemanticsRole;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:tinyrack_ui/src/internal/motion_boundary.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  testWidgets('the final notice keeps both neighbors on the preparation rail', (
    t,
  ) async {
    for (final w in [390.0, 1280.0]) {
      Future<List<Rect>> layout(Widget row) async {
        await t.pumpWidget(
          _app(
            MediaQuery(
              data: MediaQueryData(size: Size(w, 844)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [const Text('Above'), row, const Text('Below')],
              ),
            ),
          ),
        );
        return [
          t.getRect(find.text('Above')),
          t.getRect(find.byType(TRChatStatusRow)),
          t.getRect(find.text('Below')),
        ];
      }

      final before = await layout(
        const TRChatStatusRow.preparing(
          label: 'Working',
          statusLabel: 'Running',
        ),
      );
      expect(
        await layout(
          const TRChatStatusRow.notice(
            label: 'Stopped',
            status: TRChatToolStatus.denied,
            icon: LucideIcons.circleStop,
          ),
        ),
        before,
      );
      expect(
        t.getCenter(find.text('Stopped')).dy,
        closeTo(before[1].center.dy, 0.5),
      );
    }
  });
  testWidgets(
    'direct activity shares the adjacent rail without disclosure semantics',
    (t) async {
      var calls = 0;
      await t.pumpWidget(
        _app(
          Column(
            children: [
              TRChatToolDisclosure.action(
                icon: LucideIcons.file,
                label: 'Inspect',
                status: TRChatToolStatus.running,
                statusLabel: 'Running',
                onPressed: () => calls++,
              ),
              const TRChatToolDisclosure(
                icon: LucideIcons.file,
                label: 'Read',
                status: TRChatToolStatus.succeeded,
                statusLabel: 'Done',
                compact: true,
                details: Text('File'),
              ),
            ],
          ),
        ),
      );
      final rows = find.byType(TRChatToolDisclosure);
      final a = t.getRect(rows.first), b = t.getRect(rows.last);
      expect(a.bottom, b.top);
      expect(a.height, b.height);
      expectEqualGaps([
        t.getRect(find.text('Inspect')).left - a.left,
        t.getRect(find.text('Read')).left - b.left,
      ]);
      expect(find.text('Running'), findsNothing);
      expect(find.bySemanticsLabel('Inspect, Running'), findsOneWidget);
      await t.tap(rows.first);
      await t.pump();
      expect(calls, 1);
      expect(t.getRect(rows.last), b);
    },
  );
  testWidgets(
    'tool history keeps its subject on the label rail, not under the icon',
    (t) async {
      for (final direction in TextDirection.values) {
        for (final scale in [1.0, 2.0]) {
          await t.pumpWidget(
            _app(
              MediaQuery(
                data: MediaQueryData(
                  size: const Size(320, 800),
                  textScaler: TextScaler.linear(scale),
                ),
                child: Directionality(
                  textDirection: direction,
                  child: const SizedBox(
                    width: 320,
                    child: TRChatToolDisclosure(
                      icon: LucideIcons.file,
                      compact: true,
                      label: 'Read',
                      subject: 'README.md',
                      status: TRChatToolStatus.succeeded,
                      statusLabel: 'Done',
                      details: Text('File'),
                    ),
                  ),
                ),
              ),
            ),
          );
          final label = t.getRect(find.text('Read'));
          final subject = t.getRect(find.text('README.md'));
          expect(subject.top, greaterThanOrEqualTo(label.bottom));
          expect(subject.left, label.left);
          expect(subject.right, label.right);
          expect(
            find.bySemanticsLabel('Read, README.md, Done'),
            findsOneWidget,
          );
          expect(
            t.getRect(find.byType(TRChatToolDisclosure)).height,
            greaterThanOrEqualTo(TRControlMetrics.heightOf(TRUiSize.xl)),
          );
        }
      }
    },
  );

  testWidgets(
    'preparation and compact tool occupy identical rails without a fake action',
    (t) async {
      for (final width in [320.0, 800.0]) {
        for (final dir in TextDirection.values) {
          for (final scale in [1.0, 2.0]) {
            const title = '다음 동작 준비 중… Preparing the next action…';
            const trailing = '실행 중';
            Future<void> show(Widget row) async {
              await t.pumpWidget(
                _app(
                  MediaQuery(
                    data: MediaQueryData(
                      size: Size(width, 800),
                      textScaler: TextScaler.linear(scale),
                    ),
                    child: Directionality(
                      textDirection: dir,
                      child: SizedBox(
                        width: width,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('Above'),
                            row,
                            const Text('Below'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await t.pump();
            }

            List<Object> rails(String text, Finder row) => [
              t.getRect(find.text('Above')),
              t.getRect(row),
              t.getCenter(find.byType(TRSpinner)),
              t.getRect(find.text(text)),

              t.getRect(find.text('Below')),
            ];
            await show(
              const TRChatStatusRow.preparing(
                label: title,
                statusLabel: trailing,
              ),
            );
            final before = rails(title, find.byType(TRChatStatusRow));
            final semantics = t.getSemantics(
              find.bySemanticsLabel('$title, $trailing'),
            );
            expect(semantics.getSemanticsData().role, SemanticsRole.status);
            expect(
              semantics.getSemanticsData().hasAction(SemanticsAction.tap),
              isFalse,
            );
            await show(
              const TRChatToolDisclosure(
                compact: true,
                icon: LucideIcons.terminal,
                label: 'Run',
                status: TRChatToolStatus.running,
                statusLabel: trailing,
                details: Text('Details'),
              ),
            );
            expect(rails('Run', find.byType(TRChatToolDisclosure)), before);
            expect(
              t
                  .getSemantics(find.bySemanticsLabel('Run, $trailing'))
                  .getSemanticsData()
                  .hasAction(SemanticsAction.tap),
              isTrue,
            );
            expect(t.takeException(), isNull);
          }
        }
      }
    },
  );

  testWidgets(
    'running status aligns with adjacent small text at every density',
    (tester) async {
      for (final density in TRUiDensity.values) {
        for (final direction in TextDirection.values) {
          for (final scale in [1.0, 1.5]) {
            await tester.pumpWidget(
              _app(
                TRUiDensityScope(
                  density: density,
                  child: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: Directionality(
                      textDirection: direction,
                      child: const Row(
                        children: [
                          Expanded(
                            child: TRChatStatusRow(
                              label: '답변 작성 중…',
                              status: TRChatToolStatus.running,
                            ),
                          ),
                          TRText(
                            '실행 중',
                            variant: TRTextVariant.bodySm,
                            color: TRTextColor.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
            final label = find.text('답변 작성 중…');
            final state = find.text('실행 중');
            double baseline(Finder text) {
              final box = tester.renderObject<RenderBox>(text);
              return tester.getTopLeft(text).dy +
                  box.getDryBaseline(box.constraints, TextBaseline.alphabetic)!;
            }

            expectVerticallyCentered(
              tester.getRect(state),
              tester.getRect(label),
            );
            expect(tester.getSize(label).height, tester.getSize(state).height);
            expect(baseline(label), closeTo(baseline(state), .01));
          }
        }
      }
    },
  );

  testWidgets('activity keeps its icon and label rails through tool changes', (
    tester,
  ) async {
    for (final width in [390.0, 800.0]) {
      for (final direction in TextDirection.values) {
        for (final scale in [1.0, 1.5]) {
          final viewport = UniqueKey();
          Offset? anchor;
          for (final state in TRChatToolStatus.values) {
            final single = state == TRChatToolStatus.running;
            final glyph = single ? LucideIcons.terminal : LucideIcons.layers;
            await tester.pumpWidget(
              _app(
                MediaQuery(
                  key: viewport,
                  data: MediaQueryData(
                    size: Size(width, 800),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: Directionality(
                    textDirection: direction,
                    child: SizedBox(
                      width: width,
                      child: Column(
                        children: [
                          TRChatToolDisclosure(
                            compact: true,
                            icon: glyph,
                            label: 'Tools',
                            status: state,
                            statusLabel: 'State',
                            details: const Text('Details'),
                          ),
                          const TRChatStatusRow(
                            icon: LucideIcons.brain,
                            label: 'Thought',
                            status: TRChatToolStatus.succeeded,
                          ),
                          const TRChatResponse(
                            footer: TRChatStatusRow(
                              label: 'Review',
                              status: TRChatToolStatus.running,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
            final leading = single
                ? find.byType(TRSpinner).first
                : find.byIcon(glyph);
            expect(find.text('State'), single ? findsNothing : findsOneWidget);
            expect(find.byType(TRSpinner), findsNWidgets(single ? 2 : 1));
            final tool = tester.getCenter(leading);
            anchor ??= tool;
            expect(tool, anchor);
            for (final frame in [Duration.zero, TRMotion.fast]) {
              await tester.pump(frame);
              final gaps = <double>[];
              for (final (icon, label) in [
                (leading, 'Tools'),
                (find.byIcon(LucideIcons.brain), 'Thought'),
                (find.byType(TRSpinner).last, 'Review'),
              ]) {
                final center = tester.getCenter(icon);
                final rect = tester.getRect(find.text(label));
                expect(center.dx, tool.dx);
                expect(center.dy, closeTo(rect.center.dy, 0.5));
                gaps.add(
                  direction == TextDirection.ltr
                      ? rect.left - center.dx
                      : center.dx - rect.right,
                );
              }
              expectEqualGaps(gaps);
            }
          }
        }
      }
    }
  });

  testWidgets('chat rows share one leading rail and first-line alignment', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [
            TRChatMessageRow(
              icon: LucideIcons.bot,
              child: Text('First line\nSecond line'),
            ),
            TRChatMessageRow(
              icon: LucideIcons.wrench,
              child: Text('Tool activity'),
            ),
          ],
        ),
      ),
    );

    final icons = tester.widgetList<Icon>(find.byType(Icon)).toList();
    expect(icons, hasLength(2));
    expect(icons[0].size, icons[1].size);
    expect(
      tester.getTopLeft(find.text('First line\nSecond line')).dx,
      tester.getTopLeft(find.text('Tool activity')).dx,
    );
    final firstIcon = tester.getRect(find.byType(Icon).first);
    final firstText = tester.getRect(find.text('First line\nSecond line'));
    final firstLineHeight =
        TRTypography.body.fontSize! * TRTypography.body.height!;
    expect(
      firstIcon.center.dy,
      moreOrLessEquals(firstText.top + firstLineHeight / 2, epsilon: 0.5),
    );
  });

  testWidgets('message leading stays on the first line at large text scale', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: TRChatMessageRow(
            icon: LucideIcons.bot,
            child: Text('이미지를 보냈어요! 🖼️\n두 번째 줄'),
          ),
        ),
      ),
    );

    final icon = tester.getRect(find.byType(Icon));
    final text = tester.getRect(find.text('이미지를 보냈어요! 🖼️\n두 번째 줄'));
    final firstLineHeight =
        TRTypography.body.fontSize! * 2 * TRTypography.body.height!;
    expect(
      icon.center.dy,
      moreOrLessEquals(text.top + firstLineHeight / 2, epsilon: 0.5),
    );
  });

  testWidgets('message leading can center on a compound surface', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const TRChatMessageRow(
          icon: LucideIcons.image,
          alignment: TRChatMessageAlignment.center,
          child: SizedBox(
            key: ValueKey('compound-surface'),
            height: TRSpacing.fourExtraLarge,
          ),
        ),
      ),
    );

    expect(
      tester.getRect(find.byType(Icon)).center.dy,
      moreOrLessEquals(
        tester
            .getRect(find.byKey(const ValueKey('compound-surface')))
            .center
            .dy,
        epsilon: 0.5,
      ),
    );
  });

  testWidgets('message rail follows RTL while keeping first-line alignment', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Directionality(
          textDirection: TextDirection.rtl,
          child: TRChatMessageRow(
            icon: LucideIcons.bot,
            child: Text('画像を送りました。\n次の行'),
          ),
        ),
      ),
    );

    final icon = tester.getRect(find.byType(Icon));
    final text = tester.getRect(find.text('画像を送りました。\n次の行'));
    expect(icon.left, greaterThan(text.right));
    final firstLineHeight =
        TRTypography.body.fontSize! * TRTypography.body.height!;
    expect(
      icon.center.dy,
      moreOrLessEquals(text.top + firstLineHeight / 2, epsilon: 0.5),
    );
  });

  testWidgets('user bubble aligns to the inline end and constrains long text', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const SizedBox(
          key: ValueKey('chat-host'),
          width: TRMeasurements.measureXl,
          child: TRChatUserBubble(
            child: Text('A user-authored message that can wrap safely.'),
          ),
        ),
      ),
    );

    final host = tester.getRect(find.byKey(const ValueKey('chat-host')));
    final bubble = tester.getRect(
      find.descendant(
        of: find.byType(TRChatUserBubble),
        matching: find.byType(DecoratedBox),
      ),
    );
    expect(bubble.right, host.right);
    expect(bubble.width, lessThan(host.width));
  });

  testWidgets('wide bubbles respect both the parent and their readable limit', (
    tester,
  ) async {
    for (final width in [
      TRMeasurements.measureLg,
      TRMeasurements.overlayWidthMd + TRSpacing.large,
    ]) {
      await tester.pumpWidget(
        _app(
          SizedBox(
            width: width,
            child: const TRChatUserBubble(
              maxWidth: TRMeasurements.overlayWidthMd,
              child: SizedBox(width: double.infinity, height: TRSpacing.large),
            ),
          ),
        ),
      );
      final bubble = find.descendant(
        of: find.byType(TRChatUserBubble),
        matching: find.byType(DecoratedBox),
      );
      expect(
        tester.getSize(bubble).width,
        width.clamp(0, TRMeasurements.overlayWidthMd),
      );
    }
  });

  testWidgets(
    'tool pointer feedback never moves text, survives cancel and clears on exit',
    (tester) async {
      await tester.pumpWidget(
        _app(
          const TRChatToolDisclosure(
            icon: LucideIcons.terminal,
            label: 'Run',
            status: TRChatToolStatus.succeeded,
            compactSuccess: true,
            statusLabel: 'Done',
            details: Text('Details'),
          ),
        ),
      );
      final label = find.text('Run');
      final row = find.bySemanticsLabel('Run, Done');
      final box = find.descendant(
        of: row,
        matching: find.byType(AnimatedContainer),
      );
      final theme = tester.element(label).tinyrackTheme;
      final initial = tester.getRect(label);
      final bounds = tester.getRect(row);
      void check(Color color) {
        expect(
          (tester.widget<AnimatedContainer>(box).decoration! as BoxDecoration)
              .color,
          color,
        );
        expect(tester.getRect(label), initial);
        expect(tester.getRect(row), bounds);
      }

      expect(find.text('Done'), findsNothing);
      expect(find.byIcon(LucideIcons.check), findsOneWidget);
      check(Colors.transparent);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(initial.center);
      await tester.pumpAndSettle();
      check(theme.surfaceHover);
      await mouse.down(initial.center);
      await tester.pump();
      check(theme.surfacePressed);
      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      check(Colors.transparent);
      await mouse.cancel();
      await mouse.removePointer();
      await tester.pumpAndSettle();
      expect(find.text('Details'), findsNothing);
      final touch = await tester.startGesture(initial.center);
      await tester.pump();
      check(theme.surfacePressed);
      await touch.cancel();
      await tester.pumpAndSettle();
      check(Colors.transparent);
    },
  );

  testWidgets('tool disclosure keeps technical detail hidden until opened', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const TRChatToolDisclosure(
          icon: LucideIcons.fileText,
          label: 'Read file',
          status: TRChatToolStatus.succeeded,
          statusLabel: 'Done',
          details: Text('uid-123 /workspace/private.dart'),
        ),
      ),
    );

    expect(find.text('Read file'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.textContaining('uid-123'), findsNothing);

    await tester.tap(find.byType(TRChatToolDisclosure));
    await tester.pump();
    expect(find.textContaining('uid-123'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.textContaining('uid-123'), findsNothing);
  });

  testWidgets('controlled disclosure reports state and running semantics', (
    tester,
  ) async {
    var open = false;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => TRChatToolDisclosure(
            icon: LucideIcons.terminal,
            label: 'Run command',
            secondaryLabel: 'flutter test',
            status: TRChatToolStatus.running,
            statusLabel: 'Running',
            open: open,
            onOpenChange: (value) => setState(() => open = value),
            details: const Text('flutter test'),
          ),
        ),
      ),
    );

    expect(find.text('Run command flutter test'), findsOneWidget);
    expect(find.text('Running'), findsNothing);
    expect(find.byType(TRSpinner), findsNothing);
    expect(find.byType(ShaderMask), findsOneWidget);
    final semantics = tester.getSemantics(
      find.bySemanticsLabel('Run command, flutter test, Running'),
    );
    expect(semantics.flagsCollection.isButton, isTrue);
    expect(semantics.flagsCollection.isExpanded, Tristate.isFalse);
    expect(semantics.label, 'Run command, flutter test, Running');

    await tester.tap(find.byType(TRChatToolDisclosure));
    await tester.pump();
    expect(open, isTrue);
    expect(find.text('flutter test'), findsOneWidget);
  });

  testWidgets(
    'nested tool details stay accessible without moving the summary',
    (tester) async {
      await tester.pumpWidget(
        _app(
          const Align(
            alignment: Alignment.topLeft,
            child: TRChatToolDisclosure(
              icon: LucideIcons.layers,
              label: 'Two steps',
              status: TRChatToolStatus.succeeded,
              statusLabel: 'Done',
              details: TRChatToolDisclosure(
                icon: LucideIcons.terminal,
                label: 'Run command',
                status: TRChatToolStatus.succeeded,
                statusLabel: 'Done',
                details: Text('output'),
              ),
            ),
          ),
        ),
      );
      final summary = find.bySemanticsLabel('Two steps, Done');
      final before = tester.getRect(summary);
      await tester.tap(summary);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Run command, Done'));
      await tester.pumpAndSettle();
      expect(find.text('output'), findsOneWidget);
      expect(tester.getRect(summary), before);
    },
  );

  testWidgets('status row exposes a single accessible running label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const TRChatStatusRow(
          label: 'Running',
          status: TRChatToolStatus.running,
        ),
      ),
    );

    expect(find.text('Running'), findsOneWidget);
    expect(find.byType(ShaderMask), findsOneWidget);
    expect(find.bySemanticsLabel('Running'), findsOneWidget);
  });

  testWidgets('a running status spins its leading glyph', (tester) async {
    await tester.pumpWidget(
      _app(
        const TRChatStatusRow(
          label: 'Thinking',
          status: TRChatToolStatus.running,
        ),
      ),
    );

    // A static loader glyph beside moving text reads as stuck, so the
    // running glyph is a real spinner that advances between frames.
    expect(find.byType(TRSpinner), findsOneWidget);
    expect(find.byIcon(LucideIcons.loaderCircle), findsNothing);
    final boundary = find.descendant(
      of: find.byType(TRSpinner),
      matching: find.byType(TRMotionBoundary),
    );
    final first = tester
        .renderObject<RenderTRMotionBoundary>(boundary)
        .progress;
    await tester.pump(TRMotion.fast);
    final second = tester
        .renderObject<RenderTRMotionBoundary>(boundary)
        .progress;
    expect(second, isNot(first));
  });

  testWidgets('a caller icon replaces the running spinner', (tester) async {
    await tester.pumpWidget(
      _app(
        const TRChatStatusRow(
          label: 'Indexing',
          status: TRChatToolStatus.running,
          icon: LucideIcons.search,
        ),
      ),
    );

    expect(find.byType(TRSpinner), findsNothing);
    expect(find.byIcon(LucideIcons.search), findsOneWidget);
  });

  testWidgets('a status a reader can answer carries its own action', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      _app(
        TRChatStatusRow(
          label: 'Could not load',
          status: TRChatToolStatus.failed,
          actionLabel: 'Try again',
          onAction: () => pressed += 1,
        ),
      ),
    );

    // The status keeps its own accessible name, and the action is reachable
    // beside it rather than swallowed by the row's semantics container.
    expect(find.bySemanticsLabel('Could not load'), findsOneWidget);
    final action = find.widgetWithText(TRButton, 'Try again');
    expect(action, findsOneWidget);
    await tester.tap(action);
    await tester.pump();
    expect(pressed, 1);
  });

  testWidgets('a status with nothing to answer shows no action', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const TRChatStatusRow(
          label: 'Could not load',
          status: TRChatToolStatus.failed,
        ),
      ),
    );

    expect(find.byType(TRButton), findsNothing);
  });

  testWidgets('running shimmer advances and starts after an idle mount', (
    tester,
  ) async {
    var status = TRChatToolStatus.succeeded;
    await tester.pumpWidget(
      _app(
        StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              TRChatToolDisclosure(
                icon: LucideIcons.terminal,
                label: 'Shell',
                secondaryLabel: 'gh pr checks 216 --watch --interval 10',
                status: status,
                statusLabel: status == TRChatToolStatus.running
                    ? 'Running'
                    : 'Done',
                details: const SizedBox.shrink(),
              ),
              TextButton(
                onPressed: () => setState(
                  () => status = status == TRChatToolStatus.running
                      ? TRChatToolStatus.succeeded
                      : TRChatToolStatus.running,
                ),
                child: const Text('Toggle'),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(ShaderMask), findsNothing);

    await tester.tap(find.text('Toggle'));
    await tester.pump();
    final boundary = find.descendant(
      of: find.byType(TRChatToolDisclosure),
      matching: find.byType(TRMotionBoundary),
    );
    expect(boundary, findsOneWidget);
    final first = tester
        .renderObject<RenderTRMotionBoundary>(boundary)
        .progress;

    await tester.pump(TRMotion.fast);
    final second = tester
        .renderObject<RenderTRMotionBoundary>(boundary)
        .progress;
    expect(second, isNot(first));

    await tester.tap(find.text('Toggle'));
    await tester.pump();
    expect(find.byType(ShaderMask), findsNothing);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('running rows settle to static text with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: TRChatStatusRow(
            label: 'Running',
            status: TRChatToolStatus.running,
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(TRSpinner), findsNothing);
    expect(find.byType(ShaderMask), findsNothing);
    expect(find.byIcon(LucideIcons.loaderCircle), findsOneWidget);
    expect(find.text('Running'), findsOneWidget);
  });

  testWidgets('running labels truncate safely at scale in both directions', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(
        _app(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Directionality(
              textDirection: direction,
              child: const SizedBox(
                width: TRMeasurements.measureXs,
                child: TRChatToolDisclosure(
                  icon: LucideIcons.terminal,
                  label: 'Shell',
                  secondaryLabel:
                      'gh pr checks 216 --watch --interval 10 and more arguments',
                  status: TRChatToolStatus.running,
                  statusLabel: 'Running',
                  details: SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(ShaderMask), findsOneWidget);
    }
  });
}

Widget _app(Widget child) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(body: Center(child: child)),
);
