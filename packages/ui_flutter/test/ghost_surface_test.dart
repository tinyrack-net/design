import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

/// The painted face of a command. Its focus ring extends outside this rect.
Rect commandFace(WidgetTester t, Finder command) => t.getRect(
  find
      .descendant(
        of: command,
        matching: find.byWidgetPredicate(
          (w) =>
              w is CustomPaint &&
              '${w.foregroundPainter}'.contains('FocusRing'),
        ),
      )
      .first,
);

void main() {
  const ring = TRControlMetrics.focusWidth + TRControlMetrics.focusOffset;
  for (final dir in TextDirection.values) {
    for (final size in TRUiSize.values) {
      final rtl = dir == TextDirection.rtl;
      double start(Rect outer, Rect inner) =>
          rtl ? outer.right - inner.right : inner.left - outer.left;
      double end(Rect outer, Rect inner) =>
          rtl ? inner.left - outer.left : outer.right - inner.right;
      Widget app(Widget child) => MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: Directionality(
            textDirection: dir,
            child: TRUiDensityScope(controlSize: size, child: child),
          ),
        ),
      );
      TRButton ghost(String label, {VoidCallback? tap}) => TRButton(
        appearance: TRAppearance.ghost,
        onPressed: tap ?? () {},
        child: Text(label),
      );
      testWidgets(
        'settings frames reserve both edges before actions mount $dir $size',
        (t) async {
          for (final scale in [1.0, 1.4]) {
            Rect? reference;
            for (final action in <Widget?>[
              null,
              const TRSkeleton.iconAction(animate: false),
              const TRMenu.icon(
                icon: Icon(Icons.more_horiz),
                label: 'More',
                menuChildren: [Text('Option')],
              ),
              ghost('Disconnect'),
              const TRButton(
                appearance: TRAppearance.ghost,
                onPressed: null,
                child: Text('Disabled'),
              ),
            ]) {
              await t.pumpWidget(
                app(
                  MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                    child: TRSettingsForm(
                      children: [
                        TRNavigationRow.staticContent(
                          label: const Text('Login'),
                          trailing: action,
                        ),
                        TRNavigationRow.toggle(
                          label: const Text('Enabled'),
                          checked: action != null,
                          onChanged: (_) {},
                        ),
                        const SizedBox(
                          key: ValueKey('bounds'),
                          height: TRSpacing.medium,
                        ),
                      ],
                    ),
                  ),
                ),
              );
              await t.pumpAndSettle();
              final frame = t.getRect(find.byType(TRSettingsForm));
              final bounds = t.getRect(find.byKey(const ValueKey('bounds')));
              reference ??= bounds;
              // One gutter for every settings card, with or without actions.
              expect(start(frame, bounds), TRSpacing.large);
              expectEqualGaps([
                start(frame, reference),
                end(frame, reference),
                start(frame, bounds),
                end(frame, bounds),
                start(frame, t.getRect(find.text('Login'))),
                start(frame, t.getRect(find.text('Enabled'))),
                if (action is TRButton)
                  end(
                    frame,
                    t.getRect(
                      find.text(
                        action.onPressed == null ? 'Disabled' : 'Disconnect',
                      ),
                    ),
                  ),
              ]);
            }
          }
        },
      );
      testWidgets(
        'trailing actions keep sibling settings starts aligned $dir $size',
        (t) async {
          final icon = TRIconButton(
            label: 'Disconnect',
            icon: const Icon(Icons.link_off),
            appearance: TRAppearance.ghost,
            onPressed: () {},
          );
          await t.pumpWidget(
            app(
              Column(
                children: [
                  TRSettingsGroup(
                    children: [
                      TRNavigationRow(
                        label: const Text('Rename'),
                        onPressed: () {},
                      ),
                    ],
                  ),
                  TRSettingsForm(
                    children: [
                      TRNavigationRow.staticContent(
                        label: const Text('Login'),
                        description: const Text('Site'),
                        trailing: icon,
                      ),
                      const TRTextField(label: 'Field'),
                    ],
                  ),
                  TRSettingsGroup(
                    children: [
                      TRNavigationRow.staticContent(
                        label: const Text('Account'),
                        trailing: ghost('Disconnect'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
          final frame = t.getRect(find.byType(TRSettingsForm));
          final hit = t.getRect(find.byWidget(icon));
          void verify() {
            expectEqualGaps([
              for (final name in [
                'Rename',
                'Login',
                'Site',
                'Field',
                'Account',
              ])
                start(frame, t.getRect(find.text(name))),
            ]);
            expect(t.getRect(find.byWidget(icon)), hit);
            expect(hit.height, TRControlMetrics.heightOf(size));
            expect(
              end(frame, commandFace(t, find.byWidget(icon))),
              greaterThan(ring),
            );
          }

          verify();
          final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
          addTearDown(mouse.removePointer);
          await mouse.addPointer(location: hit.center);
          await t.pumpAndSettle();
          verify();
          await mouse.down(hit.center);
          await t.pump();
          verify();
          await mouse.up();
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pumpAndSettle();
          verify();
        },
      );
      testWidgets(
        'settings share the ink rail and clear the frame $dir $size',
        (t) async {
          var taps = 0;
          await t.pumpWidget(
            app(
              TRSettingsForm(
                children: [
                  const Text('Name'),
                  Semantics(
                    container: true,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: ghost('Add', tap: () => taps++),
                    ),
                  ),
                  TRNavigationRow.staticContent(
                    label: const Text('Session'),
                    trailing: ghost('Revoke'),
                  ),
                  TRNavigationRow.staticContent(
                    label: const Text('Device'),
                    trailing: TRIconButton(
                      label: 'More',
                      icon: const Icon(Icons.more_horiz),
                      appearance: TRAppearance.ghost,
                      onPressed: () {},
                    ),
                  ),
                ],
              ),
            ),
          );
          final frame = t.getRect(find.byType(TRSettingsForm));
          final add = find.widgetWithText(TRButton, 'Add');
          final hit = t.getRect(add);
          final revoke = t.getRect(find.widgetWithText(TRButton, 'Revoke'));
          final more = t.getRect(find.byType(TRIconButton));
          final row = t.getRect(find.byType(TRNavigationRow).last);
          expectEqualGaps([
            start(frame, t.getRect(find.text('Name'))),
            start(frame, t.getRect(find.text('Add'))),
            start(frame, t.getRect(find.text('Session'))),
            end(frame, t.getRect(find.text('Revoke'))),
            end(frame, t.getRect(find.byIcon(Icons.more_horiz))),
          ]);
          expect(start(frame, t.getRect(find.text('Name'))), TRSpacing.large);
          expect(end(frame, more), greaterThanOrEqualTo(0));
          for (final gap in [
            start(frame, hit),
            end(frame, revoke),
            end(frame, commandFace(t, find.byType(TRIconButton))),
            more.top - row.top,
            row.bottom - more.bottom,
          ]) {
            expect(gap, greaterThan(ring));
          }
          expect(hit.height, TRControlMetrics.heightOf(size));
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pumpAndSettle();
          expect(t.getRect(add), hit);
          final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
          addTearDown(mouse.removePointer);
          await mouse.addPointer(location: hit.center);
          await t.pumpAndSettle();
          expect(t.getRect(add), hit);
          await t.tapAt(
            Offset(rtl ? frame.right - 1 : frame.left + 1, hit.center.dy),
          );
          expect(taps, 0);
          await t.tapAt(
            Offset(rtl ? hit.right - 1 : hit.left + 1, hit.center.dy),
          );
          await t.pumpAndSettle();
          expect(taps, 1);
        },
      );
      testWidgets(
        'a menu skeleton and a mixed command list share rails $dir $size',
        (t) async {
          Future<Rect> first(bool loading) async {
            await t.pumpWidget(
              app(
                TRSettingsGroup(
                  children: [
                    TRNavigationRow.staticContent(
                      label: const Text('First'),
                      trailing: loading
                          ? const TRSkeleton.iconAction(animate: false)
                          : const TRMenu.icon(
                              icon: Icon(Icons.more_horiz),
                              label: 'More',
                              menuChildren: [Text('Option')],
                            ),
                    ),
                    if (!loading)
                      TRNavigationRow.staticContent(
                        label: const Text('Second'),
                        trailing: ghost('Revoke'),
                      ),
                  ],
                ),
              ),
            );
            await t.pumpAndSettle();
            return t.getRect(find.text('First'));
          }

          expect(await first(true), await first(false));
        },
      );
      for (final alert in [false, true]) {
        testWidgets(
          'dialog keeps ghost ink and focus inside $alert $dir $size',
          (t) async {
            final action = ghost('Done');
            const title = Text('Heading');
            await t.pumpWidget(
              app(
                alert
                    ? TRAlertDialog(title: title, actions: [action])
                    : TRDialog(
                        title: title,
                        actions: Wrap(children: [action]),
                      ),
              ),
            );
            final frame = t.getRect(
              find.byWidgetPredicate(
                (w) => w is Material && w.type == MaterialType.card,
              ),
            );
            expectEqualGaps([
              start(frame, t.getRect(find.text('Heading'))),
              end(frame, t.getRect(find.text('Done'))),
            ]);
            expect(
              end(frame, t.getRect(find.byWidget(action))),
              greaterThan(ring + TRControlMetrics.borderWidth),
            );
          },
        );
      }
      testWidgets(
        'documented card and overlay slots clear both edges $dir $size',
        (t) async {
          final actions = Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ghost('Reset'),
              TRButton(onPressed: () {}, child: const Text('Apply')),
            ],
          );
          await t.pumpWidget(
            app(
              TRCard(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Header'),
                    TRCardFooter(children: [ghost('Details')]),
                  ],
                ),
              ),
            ),
          );
          final card = t.getRect(find.byType(TRCard));
          expectEqualGaps([
            start(card, t.getRect(find.text('Header'))),
            start(card, t.getRect(find.text('Details'))),
          ]);
          for (final drawer in [true, false]) {
            await t.pumpWidget(
              app(
                drawer
                    ? TRDrawer(
                        title: const Text('Filters'),
                        content: const Text('Items'),
                        actions: actions,
                      )
                    : TRPopover(
                        defaultOpen: true,
                        trigger: const Text('Open'),
                        title: const Text('Filters'),
                        content: const Text('Items'),
                        actions: actions,
                      ),
              ),
            );
            await t.pumpAndSettle();
            double edge(Finder f) =>
                rtl ? t.getRect(f).right : t.getRect(f).left;
            expect(
              edge(find.text('Filters')),
              closeTo(edge(find.text('Reset')), .01),
            );
            expect(
              edge(find.text('Items')),
              closeTo(edge(find.text('Reset')), .01),
            );
          }
        },
      );
      testWidgets(
        'card footer and chat request keep inset action rails $dir $size',
        (t) async {
          await t.pumpWidget(
            app(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TRCard(
                    header: const Text('Files'),
                    child: TRCardFooter(children: [ghost('Browse')]),
                  ),
                  TRChatRequestCard(
                    icon: Icons.info,
                    title: 'Request',
                    secondaryActions: [ghost('Skip')],
                    actions: [
                      TRButton(onPressed: () {}, child: const Text('Allow')),
                    ],
                  ),
                ],
              ),
            ),
          );
          for (final (type, heading, action) in [
            (TRCard, 'Files', 'Browse'),
            (TRChatRequestCard, 'Request', 'Skip'),
          ]) {
            final frame = t.getRect(
              find
                  .descendant(
                    of: find.byType(type),
                    matching: find.byType(DecoratedBox),
                  )
                  .first,
            );
            final label = t.getRect(find.text(action));
            final hit = t.getRect(find.widgetWithText(TRButton, action));
            expectEqualGaps([
              start(frame, t.getRect(find.text(heading))),
              start(frame, label),
            ]);
            expect(
              start(frame, hit),
              greaterThan(ring + TRControlMetrics.borderWidth),
            );
          }
        },
      );
    }
  }
}
