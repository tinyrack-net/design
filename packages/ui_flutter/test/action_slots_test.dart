import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

class _Copy extends StatelessWidget implements TRGhostIconSlot {
  const _Copy(this.size);
  final TRUiSize size;
  @override
  TRUiSize ghostIconSize(BuildContext context) => size;
  @override
  Widget build(BuildContext context) => TRIconButton(
    uiSize: ghostIconSize(context),
    label: 'Copy',
    appearance: TRAppearance.ghost,
    icon: const Icon(Icons.copy),
    onPressed: () {},
  );
}

void main() {
  for (final direction in TextDirection.values) {
    for (final size in TRUiSize.values) {
      testWidgets(
        'Ghost slot keeps adjacent switch and glyph fixed $direction $size',
        (t) async {
          const prior = ValueKey('switch');
          const slot = ValueKey('slot');
          Widget app(Widget action) => MaterialApp(
            theme: TinyrackTheme.dark(),
            home: Scaffold(
              body: Directionality(
                textDirection: direction,
                child: TRSettingsGroup(
                  children: [
                    TRNavigationRow.staticContent(
                      label: const Text('Device'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const TRSwitch(key: prior),
                          action,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          await t.pumpWidget(
            app(TRSkeleton.iconAction(key: slot, uiSize: size, animate: false)),
          );
          final before = t.getRect(find.byKey(prior));
          final box = t.getRect(find.byKey(slot));
          final glyph = t.getRect(
            find.descendant(
              of: find.byKey(slot),
              matching: find.byType(ClipRRect),
            ),
          );
          expect(glyph.center, box.center);
          await t.pumpWidget(
            app(
              TRMenu.icon(
                key: slot,
                uiSize: size,
                label: 'Menu',
                icon: const Icon(Icons.more_horiz),
                menuChildren: const [Text('Item')],
              ),
            ),
          );
          await t.pumpAndSettle();
          expect(t.getRect(find.byKey(prior)), before);
          expect(t.getRect(find.byKey(slot)), box);
          expect(t.getRect(find.byIcon(Icons.more_horiz)), glyph);
          await t.pumpWidget(app(_Copy(size)));
          await t.pumpAndSettle();
          expect(t.getRect(find.byIcon(Icons.copy)), glyph);
          await t.pumpWidget(
            MaterialApp(
              theme: TinyrackTheme.light(),
              home: Scaffold(
                body: Directionality(
                  textDirection: direction,
                  child: TRCodeBlock(
                    code: 'source',
                    footer: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: _Copy(size),
                    ),
                  ),
                ),
              ),
            ),
          );
          final frame = t.getRect(find.byType(TRCodeBlock));
          final copy = t.getRect(find.byIcon(Icons.copy));
          final viewport = t.getRect(find.byType(SingleChildScrollView));
          expectEqualGaps([
            viewport.left - frame.left,
            direction == TextDirection.ltr
                ? frame.right - copy.right
                : copy.left - frame.left,
          ]);
        },
      );
      testWidgets(
        'Code footer content aligns without narrowing viewport $direction $size',
        (t) async {
          Widget app(Widget? footer) => MaterialApp(
            theme: TinyrackTheme.light(),
            home: Scaffold(
              body: Directionality(
                textDirection: direction,
                child: TRUiDensityScope(
                  controlSize: size,
                  child: SizedBox(
                    width: 400,
                    child: TRCodeBlock(code: 'command', footer: footer),
                  ),
                ),
              ),
            ),
          );
          await t.pumpWidget(app(null));
          final viewport = t.getRect(find.byType(SingleChildScrollView));
          var taps = 0;
          await t.pumpWidget(
            app(
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TRButton(
                        uiSize: size == TRUiSize.md ? TRUiSize.lg : TRUiSize.md,
                        appearance: TRAppearance.ghost,
                        onPressed: () {},
                        child: const Text('More'),
                      ),
                    ),
                  ),
                  TRIconButton(
                    appearance: TRAppearance.ghost,
                    icon: const Icon(Icons.copy),
                    label: 'Copy',
                    onPressed: () => taps++,
                  ),
                ],
              ),
            ),
          );
          expect(t.getRect(find.byType(SingleChildScrollView)), viewport);
          final frame = t.getRect(find.byType(TRCodeBlock));
          final text = t.getRect(find.text('More'));
          final copy = t.getRect(find.byIcon(Icons.copy));
          final rtl = direction == TextDirection.rtl;
          expectEqualGaps([
            viewport.left - frame.left,
            (rtl ? copy : text).left - frame.left,
            frame.right - (rtl ? text : copy).right,
          ]);
          final hit = t.getRect(find.byType(TRIconButton));
          expect(hit.width, TRControlMetrics.heightOf(size));
          await t.tapAt(hit.centerRight - const Offset(1, 0));
          expect(taps, 1);
        },
      );
    }
  }
}
