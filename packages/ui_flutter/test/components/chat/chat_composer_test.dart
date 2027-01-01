import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:flutter/rendering.dart'
    show DebugSemanticsDumpOrder, SemanticsNode;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import '../../support/geometry.dart';

/// Real fonts: the default test font gives a different line box, and the
/// geometry below is what a reader sees with the shipped font.
Future<void> _loadFonts() async {
  final sans = FontLoader('packages/tinyrack_ui/PretendardJPVariable')
    ..addFont(rootBundle.load('assets/fonts/PretendardJPVariable.ttf'));
  await sans.load();
}

Widget _app(Widget child) => MaterialApp(
  theme: TinyrackTheme.dark(),
  home: Scaffold(
    body: Center(child: SizedBox(width: 480, child: child)),
  ),
);

/// Hardware-keyboard platforms, where Enter sends.
final _desktop = TargetPlatformVariant.desktop();

Rect _frame(WidgetTester tester) => tester.getRect(
  find
      .descendant(
        of: find.byType(TRChatComposer),
        matching: find.byType(AnimatedContainer),
      )
      .first,
);

void main() {
  setUpAll(_loadFonts);
  testWidgets('send options preserve the draft until selected', (t) async {
    final input = TextEditingController(text: 'draft');
    addTearDown(input.dispose);
    final sent = <String>[];
    await t.pumpWidget(
      _app(
        TRChatComposer(
          adaptive: true,
          controller: input,
          onSend: sent.add,
          sendOptionsBuilder: (context, submit) => TextButton(
            onPressed: () => submit((text) => sent.add('alt:$text')),
            child: const Text('Alternative'),
          ),
        ),
      ),
    );
    final send = find.byType(TRIconButton);
    await t.longPress(send);
    await t.pumpAndSettle();
    expect(find.text('Alternative'), findsOneWidget);
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(input.text, 'draft');
    expect(sent, isEmpty);
    await t.tap(send, buttons: 2);
    await t.pumpAndSettle();
    await t.tap(find.text('Alternative'));
    await t.pumpAndSettle();
    expect(sent, ['alt:draft']);
    expect(input.text, isEmpty);
    input.text = 'next';
    await t.pumpAndSettle();
    await t.tap(send);
    await t.pumpAndSettle();
    expect(sent, ['alt:draft', 'next']);
    expect(find.text('Alternative'), findsNothing);
  });
  for (final direction in TextDirection.values) {
    testWidgets(
      'attachment rail clips, follows additions only and keeps the last remove target visible ($direction)',
      (t) async {
        final input = TextEditingController();
        addTearDown(input.dispose);
        int? removed;
        Future<void> show(int count) async {
          await t.pumpWidget(
            _app(
              Directionality(
                textDirection: direction,
                child: TRChatComposer(
                  controller: input,
                  onSend: (_) {},
                  attachments: [
                    for (var i = 0; i < count; i++)
                      TRChatAttachment(
                        name: 'file$i.pdf',
                        onRemove: () => removed = i,
                      ),
                  ],
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
        }

        await show(1);
        final height = _frame(t).height;
        await show(18);
        expect(_frame(t).height, height);
        final last = find.byType(TRChatAttachment).last;
        final badge = find.descendant(
          of: last,
          matching: find.byType(TRIconButton),
        );
        final frame = _frame(t);
        final rect = t.getRect(badge);
        expect(
          frame.contains(rect.topLeft) && frame.contains(rect.bottomRight),
          isTrue,
        );
        await t.tap(badge);
        expect(removed, 17);
        final rail = find
            .ancestor(of: last, matching: find.byType(SingleChildScrollView))
            .first;
        expect(
          t.widget<SingleChildScrollView>(rail).clipBehavior,
          isNot(Clip.none),
        );
        final start = t.getTopLeft(last);
        await t.drag(
          rail,
          Offset(direction == TextDirection.ltr ? 220 : -220, 0),
        );
        await t.pumpAndSettle();
        final offset = t.getTopLeft(last);
        expect(offset, isNot(start));
        await show(18);
        expect(t.getTopLeft(last), offset);
        await show(19);
        expect(t.getRect(badge), rect);
        await show(1);
        expect(frame.contains(t.getCenter(badge)), isTrue);
      },
    );
  }
  testWidgets('save uses the same primary target and yields to stop', (
    t,
  ) async {
    final input = TextEditingController(text: 'edited');
    addTearDown(input.dispose);
    String? saved;
    Future<void> show({bool edit = false, bool running = false}) async {
      await t.pumpWidget(
        _app(
          TRChatComposer(
            controller: input,
            sendIcon: edit ? LucideIcons.save : LucideIcons.arrowUp,
            sendLabel: edit ? 'Save' : 'Send',
            running: running,
            onStop: () {},
            onSend: (text) => saved = text,
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    await show();
    final target = t.getRect(find.byType(TRIconButton));
    expect(find.byIcon(LucideIcons.arrowUp), findsOneWidget);
    await show(edit: true);
    expect(t.getRect(find.byType(TRIconButton)), target);
    expectVerticallyCentered(target, t.getRect(find.byIcon(LucideIcons.save)));
    expect(find.bySemanticsLabel('Save'), findsOneWidget);
    await t.tap(find.byIcon(LucideIcons.save));
    expect(saved, 'edited');
    await show(edit: true, running: true);
    expect(find.byIcon(LucideIcons.save), findsNothing);
    expect(find.byIcon(LucideIcons.square), findsOneWidget);
  });
  testWidgets('forwards rich keyboard input and custom paste toolbar', (
    tester,
  ) async {
    final content = ContentInsertionConfiguration(onContentInserted: (_) {});
    Widget toolbar(BuildContext context, EditableTextState state) =>
        const SizedBox();
    await tester.pumpWidget(
      _app(
        TRChatComposer(
          onSend: (_) {},
          contentInsertionConfiguration: content,
          contextMenuBuilder: toolbar,
        ),
      ),
    );
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.contentInsertionConfiguration, same(content));
    expect(field.contextMenuBuilder, toolbar);
  });

  group('geometry', () {
    for (final size in TRUiSize.values) {
      for (final direction in TextDirection.values) {
        testWidgets('adaptive frame is concentric at $size $direction', (
          tester,
        ) async {
          await tester.pumpWidget(
            _app(
              Theme(
                data: TinyrackTheme.dark().copyWith(
                  visualDensity: direction == TextDirection.ltr
                      ? VisualDensity.compact
                      : VisualDensity.standard,
                ),
                child: Directionality(
                  textDirection: direction,
                  child: TRUiDensityScope(
                    controlSize: size,
                    child: TRChatComposer(
                      adaptive: true,
                      onSend: (_) {},
                      placeholder: 'Message',
                      leading: TRIconButton(
                        label: 'Add',
                        icon: const Icon(Icons.add),
                        onPressed: () {},
                      ),
                      accessory: const TRChatUsageMeter(
                        value: .2,
                        label: 'Context',
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          for (final text in ['', '한글', '한글\nsecond', '']) {
            await tester.enterText(find.byType(EditableText), text);
            await tester.pumpAndSettle();
            final frame = _frame(tester);
            final buttons = find.byType(TRIconButton);
            final add = tester.getRect(buttons.first);
            final send = tester.getRect(buttons.last);
            final meter = tester.getRect(find.byType(TRChatUsageMeter));
            final editor = tester.getRect(find.byType(EditableText));
            final ltr = direction == TextDirection.ltr;
            final multi = text.contains('\n');
            expectEqualGaps([
              (ltr ? add : send).left - frame.left,
              frame.right - (ltr ? send : add).right,
              frame.bottom - send.bottom,
              frame.bottom - add.bottom,
              frame.bottom - meter.bottom,
              if (!multi) send.top - frame.top,
              if (!multi) add.top - frame.top,
            ]);
            if (!multi) {
              expect(editor.center.dy, closeTo(frame.center.dy, .5));
              expectEqualGaps([
                ltr ? editor.left - add.right : add.left - editor.right,
                ltr ? meter.left - editor.right : editor.left - meter.right,
              ]);
            } else {
              expectEqualGaps([
                editor.left - frame.left,
                frame.right - editor.right,
              ]);
            }
            final box =
                tester
                        .widget<AnimatedContainer>(
                          find
                              .descendant(
                                of: find.byType(TRChatComposer),
                                matching: find.byType(AnimatedContainer),
                              )
                              .first,
                        )
                        .decoration!
                    as BoxDecoration;
            final radius = box.borderRadius!.resolve(direction).bottomLeft.x;
            expect(radius, closeTo(frame.bottom - send.center.dy, .01));
          }
        });
      }
    }
    testWidgets('large chat text clears the fixed buttons', (tester) async {
      await tester.pumpWidget(
        _app(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: TRChatComposer(
              adaptive: true,
              onSend: (_) {},
              placeholder: 'Message',
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(EditableText), '한글');
      await tester.pumpAndSettle();
      final frame = _frame(tester);
      final send = tester.getRect(find.byType(TRIconButton));
      expect(
        tester.getRect(find.byType(EditableText)).bottom,
        lessThan(send.top),
      );
      expectEqualGaps([frame.right - send.right, frame.bottom - send.bottom]);
    });
    testWidgets('icon select keeps a long title and search on one line', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRPaneHeader.standard(
            title: TRPaneTitle.text('Long title ' * 20),
            trailing: TRPaneTrailing.icons(
              const TRSelect<String>(
                iconTrigger: (icon: Icons.memory, label: 'Model'),
                defaultValue: 'a',
                items: [TRSelectItem(value: 'a', label: 'Long model name')],
              ),
              TRIconButton(
                label: 'Search',
                icon: const Icon(Icons.search),
                onPressed: () {},
              ),
            ),
          ),
        ),
      );
      final select = tester.getRect(find.byType(TRSelect<String>));
      final search = tester.getRect(find.byType(TRIconButton).last);
      expect(select.size, search.size);
      expect(select.center.dy, search.center.dy);
      expect(select.right, lessThanOrEqualTo(search.left));
      expect(find.text('Long model name'), findsNothing);
      expect(
        tester.widget<TRIconButton>(find.byType(TRIconButton).first).label,
        'Model: Long model name',
      );
      await tester.tap(find.byIcon(Icons.memory));
      await tester.pumpAndSettle();
      expect(find.text('Long model name'), findsOneWidget);
    });
    for (final direction in TextDirection.values) {
      testWidgets('dock keeps both actions clear of short drafts: $direction', (
        tester,
      ) async {
        final edit = find.byType(EditableText);
        final stop = find.byIcon(Icons.stop);
        final dock = GlobalKey();
        for (final mobile in [false, true]) {
          await tester.pumpWidget(
            _app(
              Directionality(
                textDirection: direction,
                child: Padding(
                  key: dock,
                  padding: TRChatComposer.dockInsets(mobile: mobile),
                  child: TRChatComposer(
                    adaptive: true,
                    onSend: (_) {},
                    accessory: const TRChatUsageMeter(
                      value: .3,
                      label: 'Context',
                    ),
                    secondaryAction: TRIconButton(
                      label: 'Stop',
                      icon: const Icon(Icons.stop),
                      onPressed: () {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final outer = tester.getRect(find.byKey(dock));
          final frame = _frame(tester);
          expect(frame.left - outer.left, greaterThan(TRSpacing.extraLarge));
          expect(outer.right - frame.right, frame.left - outer.left);
          expect(
            outer.bottom - frame.bottom,
            mobile ? TRSpacing.large : frame.left - outer.left,
          );
          await tester.enterText(edit, '가');
          await tester.pumpAndSettle();
          expect(_frame(tester), frame);
          expect(
            tester.getCenter(edit).dy,
            closeTo(tester.getCenter(stop).dy, 1),
          );
          expect(
            tester
                .getRect(edit)
                .overlaps(tester.getRect(find.byType(TRChatUsageMeter))),
            isFalse,
          );
          await tester.enterText(edit, '가' * 60);
          await tester.pumpAndSettle();
          expect(
            tester.getRect(edit).bottom,
            lessThan(tester.getRect(stop).top),
          );
          await tester.enterText(edit, '');
          await tester.pumpAndSettle();
        }
      });
      testWidgets(
        'adaptive draft lifts on wrap and reverses without losing IME: $direction',
        (tester) async {
          final controller = TextEditingController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            _app(
              Directionality(
                textDirection: direction,
                child: TRChatComposer(
                  adaptive: true,
                  controller: controller,
                  onSend: (_) {},
                  leading: TRIconButton(
                    label: 'Add',
                    icon: const Icon(Icons.add),
                    onPressed: () {},
                  ),
                  accessory: const TRChatUsageMeter(
                    value: .3,
                    label: 'Context',
                  ),
                ),
              ),
            ),
          );
          final edit = find.byType(EditableText);
          await tester.enterText(edit, '한글');
          await tester.pumpAndSettle();
          final original = tester.state(edit);
          final one = _frame(tester);
          final field = tester.getRect(edit);
          final add = tester.getRect(find.byIcon(Icons.add));
          expect(field.center.dy, closeTo(add.center.dy, 1));
          expect(field.overlaps(add), isFalse);
          final value = TextEditingValue(
            text: '한글' * 22,
            selection: const TextSelection.collapsed(offset: 44),
            composing: const TextRange(start: 43, end: 44),
          );
          controller.value = value;
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          final middle = _frame(tester);
          final rail = one.bottom - add.center.dy;
          expect(
            middle.bottom - tester.getCenter(find.byIcon(Icons.add)).dy,
            closeTo(rail, .01),
          );
          await tester.pumpAndSettle();
          expect(
            _frame(tester).bottom - tester.getCenter(find.byIcon(Icons.add)).dy,
            closeTo(rail, .01),
          );
          expect(middle.height, greaterThan(one.height));
          expect(middle.height, lessThan(_frame(tester).height));
          expect(tester.getRect(edit).width, greaterThan(field.width));
          expect(
            tester.getRect(edit).bottom,
            lessThan(tester.getRect(find.byIcon(Icons.add)).top),
          );
          expect(controller.value, value);
          expect(tester.state(edit), same(original));
          expect(tester.widget<EditableText>(edit).focusNode.hasFocus, isTrue);
          controller.text = 'a\nb';
          await tester.pumpAndSettle();
          expect(tester.getRect(edit).width, greaterThan(field.width));
          controller.clear();
          await tester.pumpAndSettle();
          expect(_frame(tester), one);
          expect(tester.state(edit), same(original));
        },
      );
    }
    testWidgets('round menu and model rest on transparent surfaces', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRChatComposer(
            leading: const TRMenu.icon(
              label: 'Attach',
              icon: Icon(Icons.add),
              menuChildren: [TRMenuItem(onPressed: null, child: Text('File'))],
            ),
            toolbar: const TRSelect<String>(
              appearance: TRFieldAppearance.ghost,
              defaultValue: 'model',
              items: [TRSelectItem(value: 'model', label: 'Selected model')],
            ),
            onSend: (_) {},
          ),
        ),
      );
      final send = tester.getRect(find.byType(TRIconButton));
      for (final control in [
        find.byType(TRMenu),
        find.byType(TRSelect<String>),
      ]) {
        final trigger = find.descendant(
          of: control,
          matching: find.byType(TextButton),
        );
        final rect = tester.getRect(trigger);
        expect(rect.center.dy, send.center.dy);
        expect(rect.height, send.height);
        final style = tester.widget<TextButton>(trigger).style!;
        expect(style.backgroundColor!.resolve({}), Colors.transparent);
        if (control.evaluate().single.widget is TRMenu) {
          // The menu paints the state layer separately from the button.
          final layer = tester.widget<AnimatedContainer>(
            find.descendant(
              of: trigger,
              matching: find.byType(AnimatedContainer),
            ),
          );
          expect(
            (layer.decoration! as BoxDecoration).color,
            Colors.transparent,
          );
        }
        for (final state in [
          WidgetState.hovered,
          WidgetState.pressed,
          WidgetState.focused,
        ]) {
          final shape = style.shape!.resolve({state})!;
          final path = shape.getOuterPath(rect);
          expect(
            path.contains(
              rect.topLeft + Offset(rect.height * .1, rect.height * .1),
            ),
            isFalse,
          );
          expect(path.contains(rect.center), isTrue);
        }
      }
      expect(tester.getSize(find.byType(TRMenu)).width, send.height);
      expect(
        tester.getSize(find.byType(TRSelect<String>)).width,
        greaterThan(send.height),
      );
    });
    testWidgets('only toolbar controls shrink, not the padded editor', (
      tester,
    ) async {
      for (final (size, smaller) in [
        (TRUiSize.lg, TRUiSize.md),
        (TRUiSize.xl, TRUiSize.lg),
      ]) {
        for (final direction in TextDirection.values) {
          await tester.pumpWidget(
            _app(
              Directionality(
                textDirection: direction,
                child: TRUiDensityScope(
                  density: size == TRUiSize.xl
                      ? TRUiDensity.comfortable
                      : TRUiDensity.standard,
                  controlSize: size,
                  child: TRChatComposer(
                    onSend: (_) {},
                    placeholder: 'Message',
                    leading: TRIconButton(
                      label: 'Attach',
                      icon: const Icon(Icons.add),
                      onPressed: () {},
                    ),
                    toolbar: TRButton(
                      onPressed: () {},
                      child: const Text('Model'),
                    ),
                    accessory: const TRChatUsageMeter(
                      value: .3,
                      label: 'Context',
                    ),
                  ),
                ),
              ),
            ),
          );
          for (final value in ['', '현재', 'first\nsecond']) {
            await tester.enterText(find.byType(EditableText), value);
            await tester.pumpAndSettle();
            final frame = _frame(tester);
            final editor = tester.getRect(find.byType(EditableText));
            final send = tester.getRect(find.byType(TRIconButton).last);
            final height = TRControlMetrics.heightOf(smaller);
            final field = tester.getRect(find.byType(TRTextField));
            expect(editor.top, greaterThan(field.top));
            final glyph = tester.getRect(find.byIcon(Icons.add));
            final ltr = direction == TextDirection.ltr;
            expect(
              ltr ? editor.left - glyph.left : glyph.right - editor.right,
              closeTo(glyph.width / 6, 1),
            );
            expect(
              ltr ? field.right - editor.right : editor.left - field.left,
              closeTo(TRControlMetrics.inlinePaddingOf(size), .01),
            );
            expect(editor.center.dy, closeTo(field.center.dy, 1));
            expect(
              field.height,
              greaterThanOrEqualTo(TRControlMetrics.heightOf(size)),
            );
            expect(
              field.top - frame.top,
              closeTo(frame.bottom - send.bottom - TRSpacing.extraSmall, .01),
            );
            expectEqualGaps([
              field.left - frame.left,
              frame.right - field.right,
              frame.bottom - send.bottom,
              direction == TextDirection.ltr
                  ? frame.right - send.right
                  : send.left - frame.left,
            ]);
            for (final control in [
              ...tester.widgetList(find.byType(TRIconButton)),
              tester.widget<TRButton>(find.widgetWithText(TRButton, 'Model')),
            ]) {
              final bounds = tester.getRect(find.byWidget(control));
              final face = tester.getRect(
                find
                    .descendant(
                      of: find.byWidget(control),
                      matching: find.byWidgetPredicate(
                        (w) =>
                            w is AnimatedContainer &&
                            w.decoration is BoxDecoration,
                      ),
                    )
                    .first,
              );
              expect(bounds.height, size == TRUiSize.xl ? 48 : height);
              expect(face.height, height);
              expect(face.center, bounds.center);
              expect(bounds.center.dy, send.center.dy);
              expect(bounds.top, greaterThan(editor.bottom));
            }
          }
        }
      }
    });
    testWidgets(
      'editor scrollbar spans the inner frame, not the toolbar or text padding',
      (tester) async {
        final controller = TextEditingController();
        addTearDown(controller.dispose);
        for (final direction in TextDirection.values) {
          await tester.pumpWidget(
            _app(
              Directionality(
                textDirection: direction,
                child: TRChatComposer(
                  controller: controller,
                  toolbar: const Text('Model'),
                  onSend: (_) {},
                ),
              ),
            ),
          );
          final thumb = find.byType(RawScrollbar);
          expect(thumb, findsOneWidget);
          final scrollbar = tester.widget<RawScrollbar>(thumb);
          final scroll = scrollbar.controller!;
          expect(scroll.position.maxScrollExtent, 0);
          controller.text = List.filled(24, 'message').join('\n');
          await tester.pumpAndSettle();
          final frame = _frame(tester);
          final rail = tester.getRect(thumb);
          final field = tester.getRect(find.byType(TRTextField));
          final send = tester.getRect(find.byType(TRIconButton));
          expectEqualGaps([rail.left - frame.left, frame.right - rail.right]);
          expect(rail.left, lessThan(field.left));
          expect(rail.right, greaterThan(field.right));
          // The thumb sits in the frame gutter, separated from the border
          // by its own width. The editor keeps its full content width.
          expect(scrollbar.crossAxisMargin, scrollbar.thickness);
          expect(
            scrollbar.crossAxisMargin + scrollbar.thickness!,
            closeTo(rail.right - field.right, .01),
          );
          expect(rail.top, field.top);
          expect(rail.bottom, send.top);
          expect(scroll.position.maxScrollExtent, greaterThan(0));
          scroll.jumpTo(scroll.position.maxScrollExtent);
          await tester.pump();
          expect(tester.getRect(thumb), rail);
          expect(tester.getRect(find.byType(TRIconButton)), send);
          controller.clear();
          await tester.pumpAndSettle();
        }
      },
    );
    testWidgets('toolbar stays inside frame and clear of Send', (tester) async {
      var tapped = false;
      for (final scope in [null, 'Workspace ' * 30]) {
        await tester.pumpWidget(
          _app(
            SizedBox(
              width: 290,
              child: TRChatComposer(
                onSend: (_) {},
                scope: scope,
                scopeIcon: Icons.folder,
                toolbar: TRButton(
                  onPressed: () => tapped = true,
                  child: Text(
                    'model ' * 20,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        );
        final button = tester.getRect(
          find.widgetWithText(TRButton, 'model ' * 20),
        );
        final send = tester.getRect(find.byType(TRIconButton));
        expect(button.right, lessThan(send.left));
        expect(button.center.dy, send.center.dy);
        expect(
          button.top,
          greaterThanOrEqualTo(
            tester.getBottomLeft(find.byType(TRTextField)).dy,
          ),
        );
        expect(_frame(tester).contains(button.bottomRight), isTrue);
        tapped = false;
        await tester.tap(find.widgetWithText(TRButton, 'model ' * 20));
        expect(tapped, isTrue);
      }
    });
    testWidgets('scope, focus and send/stop changes keep stable slots', (
      tester,
    ) async {
      Widget composer({bool running = false}) => _app(
        TRChatComposer(
          scope: running ? 'project / ' * 40 : 'All environments',
          scopeIcon: Icons.folder,
          running: running,
          showStopProgress: true,
          onStop: () {},
          onSend: (_) {},
        ),
      );
      await tester.pumpWidget(composer());
      final frame = _frame(tester);
      final button = tester.getRect(find.byType(TRIconButton));
      final field = tester.getRect(find.byType(TRTextField));
      expect(field.bottom, lessThanOrEqualTo(button.top));
      expect(
        frame.right - button.right,
        moreOrLessEquals(frame.bottom - button.bottom),
      );
      await tester.enterText(find.byType(EditableText), 'hello');
      await tester.pumpAndSettle();
      expect(_frame(tester), frame);
      await tester.pumpWidget(composer(running: true));
      await tester.pump(TRMotion.normal);
      await tester.pump();
      expect(tester.getRect(find.byType(TRSpinner)), button);
      expect(_frame(tester), frame);
      expect(tester.getRect(find.byType(TRIconButton)), button);
      expect(tester.getRect(find.byType(TRTextField)), field);
    });
    // Text-field height in flutter_test differs from real rendering (it is a
    // control token tall on web and desktop), so this checks the frame's
    // inset contract; the shared center line is verified in a browser.
    testWidgets('the frame insets the field and the button equally and the '
        'button sits on the last line of the field', (tester) async {
      await tester.pumpWidget(
        _app(TRChatComposer(onSend: (_) {}, placeholder: 'Message')),
      );
      final frame = _frame(tester);
      final button = tester.getRect(find.byType(TRIconButton));
      final field = tester.getRect(find.byType(TRTextField));

      final inset = frame.bottom - button.bottom;
      expect(inset, moreOrLessEquals(TRSpacing.small + 1));
      expect(frame.right - button.right, moreOrLessEquals(inset));
      expect(field.top - frame.top, moreOrLessEquals(inset));
      expect(frame.bottom - field.bottom, moreOrLessEquals(inset));
      expect(button.bottom, moreOrLessEquals(field.bottom));
    });

    testWidgets('extra lines grow the field and keep the button on the last '
        'line', (tester) async {
      final controller = TextEditingController();
      await tester.pumpWidget(
        _app(TRChatComposer(onSend: (_) {}, controller: controller)),
      );
      final single = _frame(tester);
      final singleInset =
          single.bottom - tester.getRect(find.byType(TRIconButton)).bottom;
      controller.text = 'one\ntwo\nthree';
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final growing = _frame(tester);
      expect(growing.height, greaterThan(single.height));
      expect(
        growing.bottom - tester.getRect(find.byType(TRIconButton)).bottom,
        moreOrLessEquals(singleInset),
      );
      await tester.pumpAndSettle();
      final multi = _frame(tester);
      expect(multi.height, greaterThan(growing.height));
      final button = tester.getRect(find.byType(TRIconButton));
      expect(multi.height, greaterThan(single.height));
      expect(multi.bottom - button.bottom, moreOrLessEquals(singleInset));
      expect(button.top - multi.top, greaterThan(singleInset));
    });
  });

  group('keyboard', () {
    testWidgets('touch send never interrupts the active text connection', (
      tester,
    ) async {
      final sent = <String>[];
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _app(TRChatComposer(focusNode: focus, onSend: sent.add)),
      );
      await tester.enterText(find.byType(EditableText), 'first');
      await tester.pumpAndSettle();
      tester.testTextInput.log.clear();
      final press = await tester.startGesture(
        tester.getCenter(find.byType(TRIconButton)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      expect(focus.hasFocus, isTrue);
      await press.up();
      await tester.pumpAndSettle();
      expect(sent, ['first']);
      expect(focus.hasFocus, isTrue);
      expect(
        tester.testTextInput.log.map((call) => call.method),
        isNot(contains('TextInput.clearClient')),
      );
      focus.unfocus();
      await tester.pumpAndSettle();
      tester.widget<EditableText>(find.byType(EditableText)).controller.text =
          'second';
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TRIconButton));
      await tester.pumpAndSettle();
      expect(sent, ['first', 'second']);
      expect(focus.hasFocus, isFalse);
    }, variant: TargetPlatformVariant.mobile());
    testWidgets('wrapping into the expanded editor keeps the semantics order', (
      tester,
    ) async {
      // Flutter web mirrors traversal order in the DOM; reordering the
      // focused text field there blurs it, and Enter stops sending.
      final semantics = tester.ensureSemantics();
      final sent = <String>[];
      await tester.pumpWidget(
        _app(
          TRChatComposer(
            adaptive: true,
            onSend: sent.add,
            leading: TRIconButton(
              label: 'Attach',
              icon: const Icon(Icons.add),
              onPressed: () {},
            ),
            accessory: const SizedBox.square(dimension: 24),
          ),
        ),
      );
      // The text field's position among the controls, in traversal order.
      List<String> order() {
        final out = <String>[];
        void visit(SemanticsNode node) {
          if (node.flagsCollection.isTextField) out.add('field');
          if (node.label == 'Attach') out.add('attach');
          for (final child in node.debugListChildrenInOrder(
            DebugSemanticsDumpOrder.traversalOrder,
          )) {
            visit(child);
          }
        }

        var root = tester.getSemantics(find.byType(TRChatComposer));
        while (root.parent != null) {
          root = root.parent!;
        }
        visit(root);
        return out;
      }

      await tester.enterText(find.byType(EditableText), 'short');
      await tester.pumpAndSettle();
      final collapsed = order();
      await tester.enterText(find.byType(EditableText), 'long draft ' * 12);
      await tester.pumpAndSettle();
      expect(order(), collapsed);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(sent, [('long draft ' * 12).trim()]);
      semantics.dispose();
    }, variant: _desktop);
    testWidgets('Enter sends the trimmed text and clears the field', (
      tester,
    ) async {
      final sent = <String>[];
      await tester.pumpWidget(_app(TRChatComposer(onSend: sent.add)));
      await tester.enterText(find.byType(EditableText), '  hello ');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(sent, ['hello']);
      expect(find.text('hello'), findsNothing);
    }, variant: _desktop);

    testWidgets('Shift+Enter inserts a newline and immediate Enter sends', (
      tester,
    ) async {
      final sent = <String>[];
      await tester.pumpWidget(
        _app(TRChatComposer(onSend: sent.add, sendWhileComposing: true)),
      );
      await tester.enterText(find.byType(EditableText), 'line one');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      final handled = await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      // Like the Windows embedder, deliver the configured action when the
      // framework leaves Enter to the platform text input client.
      if (!handled) {
        final action = TextInputAction.values.firstWhere(
          (a) =>
              a.toString() ==
              tester.testTextInput.setClientArgs!['inputAction'],
        );
        if (action == TextInputAction.newline) {
          tester.testTextInput.enterText('line one\n');
        }
        await tester.testTextInput.receiveAction(action);
      }
      expect(sent, isEmpty);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'line one\n',
      );
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(sent, ['line one']);
    }, variant: _desktop);

    testWidgets('Enter sends the unfinished composing character exactly once', (
      tester,
    ) async {
      final sent = <String>[];
      await tester.pumpWidget(
        _app(TRChatComposer(onSend: sent.add, sendWhileComposing: true)),
      );
      await tester.showKeyboard(find.byType(EditableText));
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '안녕ㅎ',
          selection: TextSelection.collapsed(offset: 3),
          composing: TextRange(start: 2, end: 3),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(sent, ['안녕ㅎ']);
      final value = tester
          .widget<EditableText>(find.byType(EditableText))
          .controller
          .value;
      expect(value.text, isEmpty);
      expect(value.composing, TextRange.empty);
    }, variant: _desktop);

    testWidgets('Enter while an input method is composing does not send', (
      tester,
    ) async {
      final sent = <String>[];
      await tester.pumpWidget(_app(TRChatComposer(onSend: sent.add)));
      await tester.showKeyboard(find.byType(EditableText));
      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: '안녕',
          selection: TextSelection.collapsed(offset: 2),
          composing: TextRange(start: 1, end: 2),
        ),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(sent, isEmpty);
    }, variant: _desktop);

    testWidgets(
      'on touch platforms Enter is a line break and the button '
      'sends',
      (tester) async {
        final sent = <String>[];
        await tester.pumpWidget(_app(TRChatComposer(onSend: sent.add)));
        await tester.enterText(find.byType(EditableText), 'hello');
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        expect(sent, isEmpty);
        await tester.tap(find.byType(TRIconButton));
        await tester.pump();
        expect(sent, ['hello']);
      },
      variant: const TargetPlatformVariant(<TargetPlatform>{
        TargetPlatform.android,
        TargetPlatform.iOS,
      }),
    );
  });

  group('running', () {
    testWidgets('blocks sending and offers stop when onStop is given', (
      tester,
    ) async {
      final sent = <String>[];
      var stopped = 0;
      await tester.pumpWidget(
        _app(
          TRChatComposer(
            onSend: sent.add,
            running: true,
            showStopProgress: true,
            onStop: () => stopped++,
          ),
        ),
      );
      await tester.enterText(find.byType(EditableText), 'next');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(sent, isEmpty);
      expect(find.bySemanticsLabel('Stop'), findsOneWidget);
      await tester.tap(find.byType(TRIconButton));
      expect(stopped, 1);
      // The draft survives so it can be sent after the reply.
      expect(find.text('next'), findsOneWidget);
    }, variant: _desktop);

    testWidgets('shows a busy send button without onStop', (tester) async {
      await tester.pumpWidget(
        _app(TRChatComposer(onSend: (_) {}, running: true)),
      );
      expect(find.byType(TRSpinner), findsOneWidget);
      expect(find.bySemanticsLabel('Stop'), findsNothing);
      expect(
        tester.getRect(find.byType(TRSpinner)),
        tester.getRect(find.byType(TRIconButton)),
      );
    });

    testWidgets('sendEnabled false keeps the field editable but blocks '
        'sending', (tester) async {
      final sent = <String>[];
      await tester.pumpWidget(
        _app(TRChatComposer(onSend: sent.add, sendEnabled: false)),
      );
      await tester.enterText(find.byType(EditableText), 'draft');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(sent, isEmpty);
      expect(find.text('draft'), findsOneWidget);
      expect(
        tester.widget<TRIconButton>(find.byType(TRIconButton)).onPressed,
        isNull,
      );

      await tester.pumpWidget(_app(TRChatComposer(onSend: sent.add)));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(sent, ['draft']);
    }, variant: _desktop);

    testWidgets('an empty or disabled composer cannot send', (tester) async {
      final sent = <String>[];
      await tester.pumpWidget(_app(TRChatComposer(onSend: sent.add)));
      await tester.enterText(find.byType(EditableText), '   ');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(sent, isEmpty);
      final button = tester.widget<TRIconButton>(find.byType(TRIconButton));
      expect(button.onPressed, isNull);
    }, variant: _desktop);
  });
}
