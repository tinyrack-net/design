import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  for (final size in TRUiSize.values) {
    testWidgets('a $size leading icon takes the control icon size and gap', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: Center(
              child: TRButton(
                uiSize: size,
                leading: const Icon(LucideIcons.plus),
                onPressed: () {},
                child: const Text('Add'),
              ),
            ),
          ),
        ),
      );
      final icon = tester.getRect(find.byType(Icon));
      final label = tester.getRect(find.text('Add'));
      expect(icon.width, TRControlMetrics.iconSizeOf(size));
      expect(label.left - icon.right, TRControlMetrics.gapOf(size));
      expect(icon.center.dy, moreOrLessEquals(label.center.dy, epsilon: 0.5));
      expect(
        tester.getSize(find.byType(TRButton)).height,
        TRControlMetrics.heightOf(size),
      );
    });
  }
}
