import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

void main() {
  test('nested commands stop at md and indicators map by name', () {
    expect(TRUiSize.values.map((s) => s.compactStep), [
      TRUiSize.md,
      TRUiSize.md,
      TRUiSize.lg,
    ]);
    expect(TRUiSize.values.map((s) => s.visual), [
      TRVisualSize.md,
      TRVisualSize.lg,
      TRVisualSize.xl,
    ]);
  });
  for (final density in TRUiDensity.values) {
    testWidgets('small spinner does not shrink a secondary target $density', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: TRUiDensityScope(
              density: density,
              child: Builder(
                builder: (context) => TRIconButton(
                  label: 'Status',
                  uiSize: TRUiDensityScope.secondaryActionSize(context),
                  icon: const TRSpinner(uiSize: TRVisualSize.sm, value: .5),
                  onPressed: () {},
                ),
              ),
            ),
          ),
        ),
      );
      final target = t.getRect(find.byType(TRIconButton));
      final glyph = t.getRect(find.byType(TRSpinner));
      expect(
        target.size,
        Size.square(density == TRUiDensity.comfortable ? 48 : 32),
      );
      expect(glyph.size, const Size.square(12));
      expectVerticallyCentered(target, glyph);
      expectEqualGaps([glyph.left - target.left, target.right - glyph.right]);
    });
  }
  for (final size in TRVisualSize.values) {
    testWidgets('explicit ${size.name} preserves visual geometry', (
      tester,
    ) async {
      await tester.pumpWidget(
        _sample(
          size: size,
          density: TRUiDensity.comfortable,
          controlSize: size == TRVisualSize.lg ? TRUiSize.md : TRUiSize.lg,
        ),
      );
      _expectGeometry(tester, size, qrSize: size);
    });
  }

  testWidgets('density and control overrides resize visuals but not QR', (
    tester,
  ) async {
    await tester.pumpWidget(_sample());
    _expectGeometry(tester, TRVisualSize.md);

    await tester.pumpWidget(_sample(density: TRUiDensity.comfortable));
    _expectGeometry(tester, TRVisualSize.xl);

    await tester.pumpWidget(
      _sample(density: TRUiDensity.comfortable, controlSize: TRUiSize.lg),
    );
    _expectGeometry(tester, TRVisualSize.lg);
  });
}

Widget _sample({
  TRVisualSize? size,
  TRUiDensity density = TRUiDensity.standard,
  TRUiSize? controlSize,
}) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: TRUiDensityScope(
    density: density,
    controlSize: controlSize,
    child: Row(
      spacing: 8,
      children: [
        TRAvatar(uiSize: size, fallback: 'A'),
        TRBadge(uiSize: size, child: const SizedBox.square(dimension: 10)),
        TRSpinner(uiSize: size, value: 0.5),
        SizedBox(width: 80, child: TRProgress(uiSize: size, value: 50)),
        TRRadialMeter(uiSize: size, value: 50, semanticLabel: 'Usage'),
        if (size == null)
          const TRQrCode(data: 'sample', semanticLabel: 'Link')
        else
          TRQrCode(data: 'sample', semanticLabel: 'Link', uiSize: size),
      ],
    ),
  ),
);

void _expectGeometry(
  WidgetTester tester,
  TRVisualSize size, {
  TRVisualSize qrSize = TRVisualSize.md,
}) {
  final (avatar, badge, spinner, progress, meter) = switch (size) {
    TRVisualSize.sm => (28.0, const Size(20, 16), 12.0, 2.0, 14.0),
    TRVisualSize.md => (32.0, const Size(28, 18), 16.0, 4.0, 16.0),
    TRVisualSize.lg => (40.0, const Size(28, 20), 20.0, 8.0, 20.0),
    TRVisualSize.xl => (48.0, const Size(28, 28), 24.0, 12.0, 20.0),
  };
  final qr = switch (qrSize) {
    TRVisualSize.sm => 128.0,
    TRVisualSize.md => 192.0,
    TRVisualSize.lg => 256.0,
    TRVisualSize.xl => 384.0,
  };
  final expected = {
    TRAvatar: Size.square(avatar),
    TRBadge: badge,
    TRSpinner: Size.square(spinner),
    TRProgress: Size(80, progress),
    TRRadialMeter: Size.square(meter),
    TRQrCode: Size.square(qr),
  };
  final surfaces = <Rect>[];
  for (final entry in expected.entries) {
    final surface = tester.getRect(find.byType(entry.key));
    expect(surface.size, entry.value, reason: '${entry.key} at $size');
    if (surfaces.isNotEmpty) expectVerticallyCentered(surfaces.first, surface);
    surfaces.add(surface);
  }
  expectEqualGaps([
    for (var i = 1; i < surfaces.length; i++)
      surfaces[i].left - surfaces[i - 1].right,
  ]);
}
