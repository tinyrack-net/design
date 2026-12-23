@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'package:web/web.dart' as web;

void main() {
  testWidgets('only enabled menu targets cancel the browser menu', (
    tester,
  ) async {
    final view = web.document.querySelector('flutter-view')!;
    bool allowsMenu(int x) => view.dispatchEvent(
      web.MouseEvent(
        'contextmenu',
        web.MouseEventInit(
          bubbles: true,
          cancelable: true,
          button: 2,
          clientX: x,
          clientY: 20,
        ),
      ),
    );
    for (final enabled in [false, true, false]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Align(
            alignment: Alignment.topLeft,
            child: TRContextMenu(
              enabled: enabled,
              menuChildren: [
                TRMenuItem(onPressed: () {}, child: const Text('Edit')),
              ],
              child: const SizedBox.square(dimension: 80),
            ),
          ),
        ),
      );
      expect(allowsMenu(20), !enabled);
      expect(allowsMenu(120), isTrue);
    }
  });
}
