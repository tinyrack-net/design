import 'package:flutter/rendering.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  for (final entry in <String, Widget Function(VoidCallback?, Widget)>{
    'button': (tap, label) => TRButton(onPressed: tap, child: label),
    'outline': (tap, label) => TRButton(
      appearance: TRAppearance.outline,
      onPressed: tap,
      child: label,
    ),
    'ghost': (tap, label) =>
        TRButton(appearance: TRAppearance.ghost, onPressed: tap, child: label),
    'toggle': (tap, label) => TRToggle(
      disabled: tap == null,
      onPressedChange: (_) => tap?.call(),
      child: label,
    ),
    'disclosure': (tap, label) => TRCollapsible(
      trigger: label,
      content: const SizedBox.shrink(),
      disabled: tap == null,
      onOpenChange: (_) => tap?.call(),
    ),
    'link': (tap, label) => TRLink(onTap: tap, child: label),
    'press target': (tap, label) => TRPressTarget(
      onTap: tap,
      child: Padding(padding: const EdgeInsets.all(12), child: label),
    ),
    'navigation': (tap, label) =>
        TRNavigationRow(enabled: tap != null, onPressed: tap, label: label),
  }.entries) {
    testWidgets('${entry.key} isolates action labels from ambient selection', (
      tester,
    ) async {
      final mouse = TestGesture(
        dispatcher: tester.sendEventToBinding,
        device: 42,
        kind: PointerDeviceKind.mouse,
      );
      await mouse.addPointer();
      addTearDown(mouse.removePointer);
      String? selected;
      var taps = 0;
      Future<void> show(bool enabled) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            home: Scaffold(
              body: SelectionArea(
                onSelectionChanged: (value) => selected = value?.plainText,
                child: Column(
                  children: [
                    entry.value(
                      enabled ? () => taps++ : null,
                      const TRText.inherit('Action label'),
                    ),
                    const Text('Selectable paragraph'),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show(true);
      final label = tester.getRect(find.text('Action label'));
      MouseCursor? cursor() =>
          RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(42);
      await mouse.moveTo(label.center);
      await tester.pumpAndSettle();
      expect(cursor(), SystemMouseCursors.click);
      if (entry.key != 'link') {
        await mouse.moveTo(label.centerLeft - const Offset(3, 0));
        await tester.pumpAndSettle();
        expect(cursor(), SystemMouseCursors.click);
      }
      await mouse.down(label.center);
      await mouse.up();
      await tester.pumpAndSettle();
      expect(taps, 1);
      Future<void> drag(Rect rect) async {
        await mouse.down(rect.centerLeft + const Offset(2, 0));
        await mouse.moveTo(rect.center);
        await mouse.moveTo(rect.centerRight - const Offset(2, 0));
        await mouse.up();
        await tester.pumpAndSettle();
      }

      await drag(label);
      expect(selected ?? '', isEmpty);
      await mouse.moveTo(label.center);
      await show(false);
      expect(cursor(), SystemMouseCursors.basic);
      final body = tester.getRect(find.text('Selectable paragraph'));
      await mouse.moveTo(body.center);
      await tester.pumpAndSettle();
      expect(cursor(), SystemMouseCursors.text);
      await drag(body);
      expect(selected, contains('paragraph'));
    });
  }
}
