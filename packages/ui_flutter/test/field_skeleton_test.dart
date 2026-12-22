import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  for (final settings in [false, true]) {
    for (final (density, size) in const [
      (TRUiDensity.standard, null),
      (TRUiDensity.comfortable, null),
      (TRUiDensity.standard, TRUiSize.lg),
    ]) {
      for (final direction in TextDirection.values) {
        testWidgets(
          'field skeleton settings=$settings $density $size $direction',
          (t) async {
            for (final scale in [1.0, 1.5, 2.0]) {
              for (final (lines, growing) in [
                (1, false),
                (2, false),
                (4, false),
                (3, true),
              ]) {
                Future<List<Rect>> measure(bool loading) async {
                  final rows = [
                    const Text('Before'),
                    if (loading && growing)
                      TRFieldSkeleton.input(
                        label: 'Name',
                        lines: lines,
                        helperText: 'Count',
                      )
                    else if (growing)
                      TRTextField(
                        label: 'Name',
                        minLines: lines,
                        maxLines: null,
                        helperText: 'Count',
                      )
                    else if (loading && lines == 1)
                      const TRFieldSkeleton(label: 'Name')
                    else if (loading)
                      TRFieldSkeleton(label: 'Name', lines: lines)
                    else if (lines == 1)
                      const TRTextField(label: 'Name')
                    else
                      TRTextarea(label: 'Name', minLines: lines),
                    const Text('After'),
                  ];
                  await t.pumpWidget(
                    MaterialApp(
                      theme: direction == TextDirection.ltr
                          ? TinyrackTheme.light()
                          : TinyrackTheme.dark(),
                      home: Scaffold(
                        body: MediaQuery(
                          data: MediaQueryData(
                            textScaler: TextScaler.linear(scale),
                          ),
                          child: Directionality(
                            textDirection: direction,
                            child: TRUiDensityScope(
                              density: density,
                              controlSize: size,
                              child: settings
                                  ? TRSettingsForm(children: rows)
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      spacing: TRSpacing.medium,
                                      children: rows,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                  if (loading) {
                    expect(find.byType(EditableText), findsNothing);
                    expect(find.byType(TextFormField), findsNothing);
                  }
                  final rects = [
                    t.getRect(find.text('Before')),
                    t.getRect(find.text('Name')),
                    t.getRect(
                      find.byType(loading ? TRSkeleton : AnimatedContainer),
                    ),
                    t.getRect(find.text('After')),
                  ];
                  expectNoSurfaceOverlap(rects);
                  return rects;
                }

                final placeholder = await measure(true);
                final loaded = await measure(false);
                expect(
                  placeholder,
                  loaded,
                  reason: 'scale=$scale lines=$lines',
                );
                expectEqualGaps([
                  for (final rects in [placeholder, loaded])
                    rects[2].top - rects[1].bottom,
                ]);
              }
            }
          },
        );
      }
    }
  }
}
