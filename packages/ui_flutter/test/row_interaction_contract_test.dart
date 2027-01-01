import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/src/generated/tokens.g.dart';
import 'package:tinyrack_ui/src/internal/inline_focus.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

Future<TestGesture> _mouse(WidgetTester t) async {
  final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: Offset.zero);
  addTearDown(mouse.removePointer);
  return mouse;
}

bool _hits(WidgetTester t, Finder target, Offset point) => t
    .hitTestOnBinding(point)
    .path
    .any((entry) => entry.target == t.renderObject(target));

Finder _paint(String label, {bool edge = false}) => find
    .ancestor(
      of: find.text(label),
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.position ==
                (edge
                    ? DecorationPosition.foreground
                    : DecorationPosition.background) &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).borderRadius != null,
      ),
    )
    .first;

void _chrome(
  WidgetTester t,
  String label,
  Color fill, [
  Color edge = Colors.transparent,
]) {
  final background = _paint(label);
  final foreground = _paint(label, edge: true);
  expect(t.getRect(background), t.getRect(foreground));
  BoxDecoration box(Finder f) =>
      t.widget<DecoratedBox>(f).decoration as BoxDecoration;
  expect(box(background).color, fill, reason: '$label fill');
  expect(box(foreground).border!.top.color, edge, reason: '$label edge');
}

void main() {
  for (final state in ['enabled', 'disabled', 'loading']) {
    testWidgets('one Tab reaches the next actionable settings row: $state', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: TRSettingsForm(
              children: [
                const TRTextField(label: 'Title'),
                if (state == 'loading')
                  const TRSelect<int>.loading(
                    label: 'Role',
                    loadingLabel: 'Loading',
                  )
                else
                  TRSelect<int>.controlled(
                    label: 'Role',
                    value: 1,
                    enabled: state == 'enabled',
                    items: const [TRSelectItem(value: 1, label: 'Read')],
                  ),
                TRNavigationRow(label: const Text('Next'), onPressed: () {}),
              ],
            ),
          ),
        ),
      );
      await t.tap(find.text('Title'));
      await t.pump();
      expect(
        t
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasPrimaryFocus,
        isTrue,
      );
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      final c = t.element(find.text('Next')).tinyrackTheme;
      final owner = FocusManager.instance.primaryFocus?.context
          ?.describeOwnershipChain('primary focus');
      if (state == 'enabled') {
        expect(
          t
              .widget<TextButton>(find.byType(TextButton))
              .focusNode!
              .hasPrimaryFocus,
          isTrue,
          reason: owner.toString(),
        );
        final material = find
            .descendant(
              of: find.byType(TextButton),
              matching: find.byType(Material),
            )
            .first;
        expect(
          (t.widget<Material>(material).shape! as OutlinedBorder).side.color,
          c.focus,
        );
      } else {
        expect(
          Focus.of(t.element(find.text('Next'))).hasFocus,
          isTrue,
          reason: owner.toString(),
        );
        _chrome(t, 'Next', c.surfaceHover, c.focus);
      }
    });
  }

  for (final density in TRUiDensity.values) {
    for (final direction in TextDirection.values) {
      for (final scale in [1.0, 1.4]) {
        for (final card in [true, false]) {
          _rowContracts(density, direction, scale, card: card);
        }
      }
    }
  }
}

void _rowContracts(
  TRUiDensity density,
  TextDirection direction,
  double scale, {
  required bool card,
}) {
  final dark = scale > 1;
  final variant = '$density $direction $scale';
  final ltr = direction == TextDirection.ltr;
  double start(Rect r) => ltr ? r.left : r.right;
  Widget host(Widget child) => MaterialApp(
    theme: dark ? TinyrackTheme.dark() : TinyrackTheme.light(),
    home: Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: 390,
          child: Directionality(
            textDirection: direction,
            child: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: TRUiDensityScope(density: density, child: child),
            ),
          ),
        ),
      ),
    ),
  );

  final kind = card ? 'list card' : 'settings';
  if (!card) {
    testWidgets('expanded field surfaces share both rails $variant', (t) async {
      await t.pumpWidget(
        host(
          TRCollapsible(
            defaultOpen: true,
            trigger: const Text('Details'),
            content: TRDividedRows(
              children: [
                const TRTextField(label: 'URL'),
                TRSelect<int>.controlled(
                  label: 'Protocol',
                  value: 1,
                  items: const [TRSelectItem(value: 1, label: 'Chat')],
                  onValueChange: (_) {},
                ),
                const TRTextField(label: 'Token', obscureText: true),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final choice = find
          .descendant(
            of: find.byType(TextButton),
            matching: find.byType(Material),
          )
          .first;
      final frame = t.getRect(_paint('Details'));
      final a = t.getRect(_paint('URL')),
          b = t.getRect(choice),
          c = t.getRect(_paint('Token'));
      for (final r in [a, b, c]) {
        expect(r.left, frame.left);
        expect(r.right, frame.right);
      }
      final label = t.getRect(find.text('Protocol'));
      expect(start(label), start(t.getRect(find.text('URL'))));
      expect(start(label), start(t.getRect(find.text('Details'))));
      final mouse = await _mouse(t);
      final colors = t.element(choice).tinyrackTheme;
      for (final point in [
        label.center,
        b.center,
        t.getCenter(find.text('Chat')),
        b.centerLeft + const Offset(1, 0),
        b.centerRight - const Offset(1, 0),
      ]) {
        await mouse.moveTo(point);
        await t.pumpAndSettle();
        final material = t.widget<Material>(choice);
        expect(material.color, colors.surfaceHover);
        expect(
          (material.shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.zero,
        );
        expect(_hits(t, find.byType(TextButton), point), isTrue);
        _chrome(t, 'URL', Colors.transparent);
        _chrome(t, 'Token', Colors.transparent);
      }
      await t.tap(find.text('Protocol'));
      await t.pumpAndSettle();
      expect(find.widgetWithText(MenuItemButton, 'Chat'), findsOneWidget);
    });
  }
  final group = find.byType(card ? TRListCard : TRSettingsForm);
  Widget rows(List<Widget> children) => host(
    card ? TRListCard(children: children) : TRSettingsForm(children: children),
  );
  testWidgets('$kind text and choice share the same density $variant', (
    t,
  ) async {
    await t.pumpWidget(
      rows([
        const TRTextField(label: 'URL', initialValue: 'example.test'),
        TRSelect<int>.controlled(
          label: 'Mode',
          value: 1,
          items: const [TRSelectItem(value: 1, label: 'Chat')],
          onValueChange: (_) {},
        ),
        const TRTextField(
          label: 'Key',
          obscureText: true,
          helperText: 'Keep saved key',
        ),
        const TRTextField(label: 'Name', errorText: 'Required'),
        const TRTextField(placeholder: 'Filter'),
        TRNavigationRow(label: const Text('Next'), onPressed: () {}),
      ]),
    );
    await t.pumpAndSettle();
    Rect row(String name) => t.getRect(_paint(name));
    final url = row('URL'), key = row('Key'), error = row('Name');
    final select = t.getRect(find.byType(TextButton));
    final plain =
        row('Next').top - error.bottom - 2 * TRControlMetrics.borderWidth;
    expect(url.height, greaterThanOrEqualTo(48));
    expect(plain, greaterThanOrEqualTo(48));
    if (scale == 1) {
      expect(url.height, select.height);
      expect(plain, 48);
    }
    final support = t.getRect(find.text('Keep saved key'));
    expect(
      key.height,
      lessThanOrEqualTo(url.height + support.height + TRSpacing.extraSmall),
    );
    expect(error.height, key.height);
    expectNoSurfaceOverlap([url, select, key, error, row('Next')]);
    await t.tap(find.text('URL'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(EditableText).first, 'https://example.test/');
    await t.pumpAndSettle();
    expect(row('URL'), url);
    expect(row('Key'), key);
  });
  void tile(WidgetTester t, List<Rect> surfaces, {int? disclosureAt}) {
    final frame = t.getRect(group);
    final rules = find.descendant(
      of: group,
      matching: card
          ? find.byType(TRSeparator)
          : find.byWidgetPredicate(
              (w) =>
                  w is ColoredBox &&
                  w.child is SizedBox &&
                  (w.child as SizedBox).height == TRControlMetrics.borderWidth,
            ),
    );
    expectNoSurfaceOverlap(surfaces);
    if (!card && disclosureAt != null) {
      // Rules tile contiguous fields only. Check both boundaries of the
      // disclosure against the actual surfaces and the parent frame.
      expect(rules, findsOneWidget);
      expect(disclosureAt, 2);
      expectFullBleed(
        Rect.fromLTRB(frame.left, frame.top, frame.right, surfaces[1].bottom),
        surfaces.take(2).toList(),
        [t.getRect(rules.first)],
      );
      for (var i = disclosureAt; i < surfaces.length; i++) {
        expect(surfaces[i].left, frame.left);
        expect(surfaces[i].right, frame.right);
        expect(
          surfaces[i].top - surfaces[i - 1].bottom,
          TRSpacing.of(t.element(group)).sm,
        );
      }
      expect(surfaces.last.bottom, frame.bottom);
      return;
    }
    expectFullBleed(
      card ? frame.deflate(TRControlMetrics.borderWidth) : frame,
      surfaces,
      [
        for (var i = 0; i < rules.evaluate().length; i++)
          t.getRect(rules.at(i)),
      ],
    );
  }

  testWidgets(
    '$kind selected, disabled and disclosure hit boundaries $variant',
    (t) async {
      var calls = 0;
      await t.pumpWidget(
        rows([
          TRNavigationRow(
            label: const Text('Active'),
            selected: true,
            onPressed: () => calls++,
          ),
          TRNavigationRow(
            label: const Text('Locked'),
            enabled: false,
            onPressed: () => fail('disabled row activated'),
          ),
          const TRDisclosureRow(label: Text('Group'), content: Text('Detail')),
        ]),
      );
      final c = t.element(group).tinyrackTheme;
      final labels = ['Active', 'Locked', 'Group'];
      List<Rect> bounds() => [for (final s in labels) t.getRect(_paint(s))];
      final original = bounds();
      final mouse = await _mouse(t);
      Future<void> check(
        Color active, {
        bool focus = false,
        bool disclosure = false,
      }) async {
        await t.pumpAndSettle();
        expect(bounds(), original);
        tile(t, bounds(), disclosureAt: 2);
        for (final (i, label) in labels.indexed) {
          final text = t.getRect(find.text(label));
          expectVerticallyCentered(original[i], text);
          expect(start(text), start(t.getRect(find.text('Active'))));
        }
        _chrome(t, 'Active', active, focus ? c.focus : Colors.transparent);
        _chrome(t, 'Locked', Colors.transparent);
        _chrome(
          t,
          'Group',
          disclosure ? c.surfaceHover : Colors.transparent,
          disclosure ? c.focus : Colors.transparent,
        );
      }

      // Settings cards are already muted; a hover fill disappears on them.
      final resting = card ? c.surfaceHover : c.surfaceSelected;
      await check(resting);
      final point = original.first.bottomCenter - const Offset(0, 1);
      expect(_hits(t, _paint('Active'), point), isTrue);
      expect(_hits(t, _paint('Active'), original[1].topCenter), isFalse);
      await mouse.moveTo(point);
      await check(c.surfaceSelected);
      await mouse.down(point);
      await check(c.surfacePressed);
      await mouse.up();
      await check(c.surfaceSelected);
      expect(calls, 1);
      final disabled = original[1].centerRight - const Offset(1, 0);
      await mouse.moveTo(disabled);
      await mouse.down(disabled);
      await check(resting);
      await mouse.up();
      await mouse.moveTo(Offset.zero);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await check(resting, focus: true);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(calls, 2);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await check(resting, disclosure: true);
      await t.sendKeyEvent(LogicalKeyboardKey.space);
      await t.pumpAndSettle();
      expect(
        t.getRect(find.text('Detail')).top,
        greaterThanOrEqualTo(original.last.bottom),
      );
      expect(bounds(), original);
      expect(
        _hits(t, _paint('Group'), t.getCenter(find.text('Detail'))),
        isFalse,
      );
    },
  );

  testWidgets(
    '$kind inert loading and disabled rows keep loaded rails $variant',
    (t) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      final mouse = await _mouse(t);
      List<Rect>? baseline;
      for (final state in ['loading', 'disabled', 'ready']) {
        final loading = state == 'loading', enabled = state == 'ready';
        await t.pumpWidget(
          rows([
            if (loading)
              const TRFieldSkeleton(label: 'Title')
            else
              TRTextField(label: 'Title', focusNode: focus, enabled: enabled),
            if (loading)
              const TRSelect<int>.loading(
                label: 'Mode',
                loadingLabel: 'Loading',
                inlineValue: true,
              )
            else
              TRSelect<int>.controlled(
                label: 'Mode',
                inlineValue: true,
                enabled: enabled,
                value: 1,
                items: const [TRSelectItem(value: 1, label: 'Auto')],
              ),
            if (loading)
              const TRDisclosureRow.placeholder(label: Text('Details'))
            else
              TRDisclosureRow(
                label: const Text('Details'),
                enabled: enabled,
                content: const Text('Body'),
              ),
            TRNavigationRow(label: const Text('Next'), onPressed: () {}),
          ]),
        );
        await t.pump();
        final button = find.byType(TextButton);
        final choice = find
            .descendant(of: button, matching: find.byType(Material))
            .first;
        List<Rect> measure() => [
          for (final label in ['Title', 'Mode', 'Details', 'Next'])
            t.getRect(find.text(label)),
          t.getRect(choice),
          t.getRect(_paint('Details')),
          t.getRect(_paint('Next')),
        ];
        baseline ??= measure();
        expect(measure(), baseline, reason: state);
        if (!loading) {
          tile(t, [
            t.getRect(_paint('Title')),
            ...measure().skip(4),
          ], disclosureAt: 2);
        }
        if (enabled) break;
        if (loading) {
          expect(find.byType(EditableText), findsNothing);
          expect(_hits(t, button, t.getCenter(button)), isFalse);
        }
        for (final point in [
          baseline.first.center,
          baseline[4].center,
          baseline[5].center,
        ]) {
          await mouse.moveTo(point);
          await mouse.down(point);
          await t.pump();
          await t.pump(const Duration(milliseconds: 250));
          expect(measure(), baseline);
          expect(t.widget<Material>(choice).color, Colors.transparent);
          _chrome(t, 'Details', Colors.transparent);
          if (!loading) _chrome(t, 'Title', Colors.transparent);
          await mouse.up();
          await t.pump();
          await t.pump(const Duration(milliseconds: 250));
          expect(focus.hasFocus, isFalse);
          expect(find.byType(MenuItemButton), findsNothing);
          expect(find.text('Body'), findsNothing);
        }
        await mouse.moveTo(Offset.zero);
      }
    },
  );
  testWidgets(
    '$kind inline More limits hover, press and keyboard ring to its ink $variant',
    (t) async {
      final changes = <bool>[];
      await t.pumpWidget(
        rows([
          const TRDisclosureButton(
            label: Text('Locked'),
            enabled: false,
            content: Text('Hidden'),
          ),
          TRDisclosureButton(
            label: const Text('More'),
            content: const Text('Extra'),
            onOpenChange: changes.add,
          ),
          TRNavigationRow(label: const Text('Next'), onPressed: () {}),
        ]),
      );
      final c = t.element(group).tinyrackTheme;
      final label = find.text('More');
      final ink = find.ancestor(
        of: label,
        matching: find.byWidgetPredicate(
          (w) =>
              w is CustomPaint && w.foregroundPainter is InlineFocusRingPainter,
        ),
      );
      final opacity = find
          .ancestor(of: label, matching: find.byType(Opacity))
          .first;
      final hit = find
          .ancestor(of: label, matching: find.byType(MouseRegion))
          .first;
      final target = t.getRect(hit),
          paint = t.getRect(ink),
          peer = t.getRect(_paint('Next'));
      expectVerticallyCentered(target, paint);
      expectNoSurfaceOverlap([t.getRect(find.text('Locked')), target, peer]);
      expect(start(paint), start(t.getRect(find.text('Next'))));
      final arrow = ltr
          ? paint.centerRight - const Offset(2, 0)
          : paint.centerLeft + const Offset(2, 0);
      final blank = Offset(
        ltr ? peer.right - 20 : peer.left + 20,
        target.center.dy,
      );
      expect(_hits(t, hit, arrow), isTrue);
      expect(_hits(t, hit, blank), isFalse);
      Future<void> check(
        Color color, {
        bool pressed = false,
        bool focused = false,
        bool open = false,
      }) async {
        await t.pumpAndSettle();
        expect(t.getRect(hit), target);
        expect(t.getRect(ink), paint);
        expect(DefaultTextStyle.of(t.element(label)).style.color, color);
        expect(
          t.widget<Opacity>(opacity).opacity,
          pressed ? TRGeneratedOpacity.hover : 1,
        );
        final ring =
            t.widget<CustomPaint>(ink).foregroundPainter!
                as InlineFocusRingPainter;
        expect(ring.visible, focused);
        expect(ring.color, c.focus);
        _chrome(t, 'Next', Colors.transparent);
        if (open) {
          final detail = t.getRect(find.text('Extra'));
          expect(start(detail), start(paint));
          expectNoSurfaceOverlap([target, detail, t.getRect(_paint('Next'))]);
        } else {
          expect(t.getRect(_paint('Next')), peer);
        }
      }

      await t.tap(find.text('Locked'));
      await t.tapAt(blank);
      await check(c.textMuted);
      expect(find.text('Hidden'), findsNothing);
      expect(changes, isEmpty);
      final mouse = await _mouse(t);
      await mouse.moveTo(arrow);
      await check(c.text);
      await mouse.down(arrow);
      await check(c.text, pressed: true);
      await mouse.up();
      await mouse.moveTo(Offset.zero);
      await check(c.text, open: true);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await check(c.text, focused: true, open: true);
      await t.sendKeyDownEvent(LogicalKeyboardKey.space);
      await check(c.text, pressed: true, focused: true, open: true);
      expect(changes, [true]);
      await t.sendKeyUpEvent(LogicalKeyboardKey.space);
      await check(c.text, focused: true);
      expect(changes, [true, false]);
    },
  );
  for (final invalid in [false, true]) {
    testWidgets(
      '$kind editor and choice paint to their hit edges invalid=$invalid $variant',
      (t) async {
        final focus = FocusNode();
        addTearDown(focus.dispose);
        final error = invalid ? 'Invalid' : null;
        int? picked;
        await t.pumpWidget(
          rows([
            TRTextField(label: 'Name', focusNode: focus, errorText: error),
            TRSelect<int>.controlled(
              label: 'Role',
              inlineValue: true,
              errorText: error,
              value: 1,
              items: const [
                TRSelectItem(value: 1, label: 'Read'),
                TRSelectItem(value: 2, label: 'Edit'),
              ],
              onValueChange: (v) => picked = v,
            ),
          ]),
        );
        final c = t.element(group).tinyrackTheme;
        final choice = find
            .descendant(
              of: find.byType(TextButton),
              matching: find.byType(Material),
            )
            .first;
        final editor = _paint('Name');
        final a = t.getRect(editor), b = t.getRect(choice);
        final idle = invalid ? c.dangerBorder : Colors.transparent;
        final ring = invalid
            ? c.dangerForeground
            : dark
            ? c.textMuted
            : c.focus;
        final editing =
            (dark ? TRGeneratedColors.dark : TRGeneratedColors.light)
                .surfaceEditing;
        final name = t.getRect(find.text('Name')),
            role = t.getRect(find.text('Role'));
        expect(start(name), start(role));
        if (invalid) {
          for (final message in t.widgetList<Text>(find.text('Invalid'))) {
            expect(message.style!.color, c.dangerForeground);
          }
          expect(find.text('Invalid'), findsNWidgets(2));
        }
        Future<void> check(
          Color inputFill,
          Color choiceFill, {
          bool inputFocus = false,
          bool choiceFocus = false,
        }) async {
          await t.pumpAndSettle();
          final surfaces = [t.getRect(editor), t.getRect(choice)];
          expect(surfaces, [a, b]);
          tile(t, surfaces);
          expect(t.getRect(find.text('Name')), name);
          expect(t.getRect(find.text('Role')), role);
          _chrome(t, 'Name', inputFill, inputFocus ? ring : idle);
          final material = t.widget<Material>(choice);
          expect(material.color, choiceFill);
          expect(
            (material.shape! as OutlinedBorder).side.color,
            choiceFocus ? ring : idle,
          );
        }

        const flat = Colors.transparent;
        final hover = invalid ? flat : c.surfaceHover;
        await check(flat, flat);
        final mouse = await _mouse(t);
        final gutter = a.centerLeft + const Offset(1, 0);
        final edge = b.centerRight - const Offset(1, 0);
        expect(_hits(t, editor, gutter), isTrue);
        expect(_hits(t, find.byType(TextButton), edge), isTrue);
        expect(
          _hits(
            t,
            find.byType(TextButton),
            a.bottomCenter - const Offset(0, 1),
          ),
          isFalse,
        );
        await mouse.moveTo(gutter);
        await check(hover, flat);
        await mouse.down(gutter);
        await check(hover, flat);
        await mouse.up();
        await check(editing, flat, inputFocus: invalid);
        expect(focus.hasPrimaryFocus, isTrue);
        await mouse.moveTo(Offset.zero);
        Future<void> traverseTo(FocusNode target) async {
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pumpAndSettle();
          expect(target.hasPrimaryFocus, isTrue);
        }

        await traverseTo(
          t.widget<TextButton>(find.byType(TextButton)).focusNode!,
        );
        await check(flat, c.surface, choiceFocus: true);
        await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await traverseTo(focus);
        await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await check(editing, flat, inputFocus: true);
        focus.unfocus();
        await t.pumpAndSettle();
        await mouse.moveTo(edge);
        await check(flat, hover);
        await mouse.down(edge);
        await check(flat, c.surfacePressed);
        await mouse.up();
        await t.pumpAndSettle();
        expect(t.widget<Material>(choice).color, c.surfaceSelected);
        expect(t.getRect(choice), b);
        await t.tap(find.widgetWithText(MenuItemButton, 'Edit'));
        await t.pumpAndSettle();
        expect(picked, 2);
      },
    );
  }
}
