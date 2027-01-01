import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  for (final density in TRUiDensity.values) {
    testWidgets('chat balances bubble clearance and reading scale: $density', (
      t,
    ) async {
      final touch = density == TRUiDensity.comfortable;
      await t.pumpWidget(
        _DensityHarness(
          density: density,
          child: const TRChatUserBubble(child: Text('Question')),
        ),
      );
      final text = find.text('Question');
      final context = t.element(text);
      final face = t.getRect(
        find
            .descendant(
              of: find.byType(TRChatUserBubble),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final label = t.getRect(text);
      expect(label.left - face.left, 20);
      expect(face.right - label.right, 20);
      expect(label.top - face.top, touch ? 16 : 14);
      expect(face.bottom - label.bottom, touch ? 16 : 14);
      expect(DefaultTextStyle.of(context).style.fontSize, touch ? 17 : 16);
      expect(TRChatTypography.bodyOf(context).fontSize, touch ? 17 : 16);
      expect(TRChatTypography.codeOf(context).fontSize, touch ? 15 : 14);
      await t.pumpWidget(
        _DensityHarness(
          density: density,
          child: const TRCodeBlock(code: 'answer()', wrap: true),
        ),
      );
      final block = find
          .descendant(
            of: find.byType(TRCodeBlock),
            matching: find.byType(RichText),
          )
          .first;
      expect(t.widget<RichText>(block).text.style?.fontSize, touch ? 15 : 14);
    });
  }
  testWidgets('comfortable UI density enlarges controls that omit uiSize', (
    tester,
  ) async {
    await tester.pumpWidget(
      _DensityHarness(
        density: TRUiDensity.comfortable,
        child: TRButton(onPressed: () {}, child: const Text('Deploy')),
      ),
    );

    expect(
      tester.getSize(find.byType(TRButton)).height,
      TRControlMetrics.heightOf(TRUiSize.xl),
    );
  });

  testWidgets(
    'explicit button size changes the face, not the comfortable target',
    (tester) async {
      await tester.pumpWidget(
        _DensityHarness(
          density: TRUiDensity.comfortable,
          child: TRButton(
            uiSize: TRUiSize.md,
            onPressed: () {},
            child: const Text('Deploy'),
          ),
        ),
      );

      expect(tester.getSize(find.byType(TRButton)).height, 48);
      final face = find.descendant(
        of: find.byType(TRButton),
        matching: find.byWidgetPredicate(
          (w) => w is AnimatedContainer && w.decoration != null,
        ),
      );
      expect(
        tester.getSize(face).height,
        TRControlMetrics.heightOf(TRUiSize.md),
      );
    },
  );

  testWidgets('the default density preserves medium control geometry', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: Center(
            child: TRButton(onPressed: () {}, child: const Text('Deploy')),
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(TRButton)).height,
      TRControlMetrics.heightOf(TRUiSize.md),
    );
  });

  testWidgets('density changes rebuild inherited controls', (tester) async {
    final density = ValueNotifier(TRUiDensity.standard);
    addTearDown(density.dispose);

    await tester.pumpWidget(
      ValueListenableBuilder<TRUiDensity>(
        valueListenable: density,
        builder: (context, value, child) => _DensityHarness(
          density: value,
          child: TRIconButton(
            label: 'Deploy',
            onPressed: () {},
            icon: const Icon(Icons.rocket_launch),
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(TRIconButton)).height,
      TRControlMetrics.heightOf(TRUiSize.md),
    );

    density.value = TRUiDensity.comfortable;
    await tester.pump();

    expect(
      tester.getSize(find.byType(TRIconButton)).height,
      TRControlMetrics.heightOf(TRUiSize.xl),
    );
  });

  testWidgets(
    'compact switch paint keeps a full touch target and even thumb insets',
    (tester) async {
      const thumb = ValueKey('thumb');
      var changes = 0;
      await tester.pumpWidget(
        _DensityHarness(
          density: TRUiDensity.comfortable,
          child: TRSwitch(thumbKey: thumb, onCheckedChange: (_) => changes++),
        ),
      );
      final target = find.byType(TRSwitch);
      final track = find
          .descendant(of: target, matching: find.byType(AnimatedContainer))
          .first;
      final hit = tester.getRect(target);
      expect(hit.size, const Size.square(48));
      for (final checked in [false, true]) {
        final paint = tester.getRect(track);
        final dot = tester.getRect(find.byKey(thumb));
        expect(paint.size, const Size(32, 20));
        expect(dot.size, const Size.square(16));
        expect(dot.top - paint.top, paint.bottom - dot.bottom);
        expect(
          checked ? paint.right - dot.right : dot.left - paint.left,
          dot.top - paint.top,
        );
        await tester.tapAt(hit.topLeft + const Offset(3, 3));
        await tester.pumpAndSettle();
      }
      expect(changes, 2);
      await tester.pumpWidget(
        const _DensityHarness(
          density: TRUiDensity.comfortable,
          child: TRSwitch(uiSize: TRUiSize.md),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(track), const Size(28, 18));
    },
  );

  testWidgets('comfortable density reaches field and selection controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      _DensityHarness(
        density: TRUiDensity.comfortable,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 240, child: TRTextField()),
            TRSelect<int>(items: const [TRSelectItem(value: 1, label: 'One')]),
            const TRCheckbox(),
            const TRRadioGroup(
              defaultValue: 'one',
              children: [TRRadio(value: 'one')],
            ),
            const TRToggle(child: Text('Pin')),
          ],
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(TRTextField)).height,
      greaterThan(TRControlMetrics.heightOf(TRUiSize.md)),
    );
    expect(
      tester.getSize(find.byType(TRSelect<int>)).height,
      TRControlMetrics.heightOf(TRUiSize.xl),
    );
    expect(tester.getSize(find.byType(TRCheckbox)), const Size.square(48));
    expect(tester.getSize(find.byType(TRRadio)), const Size.square(48));
    expect(
      tester.getSize(
        find.descendant(
          of: find.byType(TRRadio),
          matching: find.byType(AnimatedContainer),
        ),
      ),
      const Size.square(20),
    );
    expect(
      tester.getSize(find.byType(TRToggle)).height,
      TRControlMetrics.heightOf(TRUiSize.xl),
    );
  });

  testWidgets('comfortable density enlarges default display components', (
    tester,
  ) async {
    await tester.pumpWidget(
      const _DensityHarness(
        density: TRUiDensity.comfortable,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TRBadge(key: ValueKey('inherited'), child: Text('Ready')),
            TRBadge(
              key: ValueKey('explicit'),
              uiSize: TRVisualSize.md,
              child: Text('Ready'),
            ),
          ],
        ),
      ),
    );

    expect(
      tester.getSize(find.byKey(const ValueKey('inherited'))).height,
      greaterThan(
        tester.getSize(find.byKey(const ValueKey('explicit'))).height,
      ),
    );
  });

  testWidgets('comfortable density enlarges text and card padding', (
    tester,
  ) async {
    await tester.pumpWidget(
      const _DensityHarness(
        density: TRUiDensity.comfortable,
        child: TRCard(
          child: TRText('Readable', key: ValueKey('comfortable-text')),
        ),
      ),
    );

    final text = tester.widget<Text>(find.text('Readable'));
    expect(text.style?.fontSize, 18);
    final padding = tester.widget<Padding>(
      find.descendant(of: find.byType(TRCard), matching: find.byType(Padding)),
    );
    final resolved = padding.padding.resolve(TextDirection.ltr);
    expect(
      resolved.left,
      TRSpacing.of(tester.element(find.byType(TRCard))).lg +
          TRControlMetrics.borderWidth,
    );
    expect(resolved.top, greaterThan(resolved.left));
  });

  testWidgets('comfortable density advances every typography role', (
    tester,
  ) async {
    late Map<TRTextVariant, double?> sizes;
    await tester.pumpWidget(
      _DensityHarness(
        density: TRUiDensity.comfortable,
        child: Builder(
          builder: (context) {
            sizes = <TRTextVariant, double?>{
              for (final variant in TRTextVariant.values)
                variant: TRTypography.resolve(context, variant).fontSize,
            };
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(sizes[TRTextVariant.caption], 14);
    expect(sizes[TRTextVariant.label], 14);
    expect(sizes[TRTextVariant.bodySm], 16);
    expect(sizes[TRTextVariant.code], 16);
    expect(sizes[TRTextVariant.body], 18);
    expect(sizes[TRTextVariant.headingSm], 20);
    expect(sizes[TRTextVariant.headingMd], 30);
    expect(sizes[TRTextVariant.headingLg], 36);
    expect(sizes[TRTextVariant.display], 56);
    expect(sizes[TRTextVariant.displayLg], 56);
  });

  testWidgets('comfortable typography preserves system text scaling', (
    tester,
  ) async {
    await tester.pumpWidget(
      const _DensityHarness(
        density: TRUiDensity.comfortable,
        child: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: TRText('Scaled'),
        ),
      ),
    );

    final richText = tester.widget<RichText>(
      find.descendant(of: find.byType(TRText), matching: find.byType(RichText)),
    );
    expect(richText.textScaler.scale(18), 36);
  });

  testWidgets('explicit card padding overrides comfortable density', (
    tester,
  ) async {
    await tester.pumpWidget(
      const _DensityHarness(
        density: TRUiDensity.comfortable,
        child: TRCard(padding: TRCardPadding.sm, child: Text('Compact')),
      ),
    );

    final padding = tester.widget<Padding>(
      find.descendant(of: find.byType(TRCard), matching: find.byType(Padding)),
    );
    expect(
      padding.padding.resolve(TextDirection.ltr).left,
      TRSpacing.of(tester.element(find.byType(TRCard))).sm +
          TRControlMetrics.borderWidth,
    );
  });
}

class _DensityHarness extends StatelessWidget {
  const _DensityHarness({required this.density, required this.child});

  final TRUiDensity density;
  final Widget child;

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: TinyrackTheme.light(),
    home: TRUiDensityScope(
      density: density,
      child: Scaffold(body: Center(child: child)),
    ),
  );
}
