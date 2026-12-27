import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/src/internal/floating.dart';
import 'package:tinyrack_ui/src/internal/header_controls.dart';
import 'package:tinyrack_ui/src/internal/layer.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import '../../support/geometry.dart';

typedef _Frame = ({Color? fill, Color edge, double radius, bool shadow});

void main() {
  late BuildContext host;
  Widget app(
    Widget child, {
    bool dark = false,
    double scale = 1,
    TextDirection direction = TextDirection.ltr,
  }) => MaterialApp(
    theme: dark ? TinyrackTheme.dark() : TinyrackTheme.light(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(disableAnimations: true, textScaler: TextScaler.linear(scale)),
      child: Directionality(
        textDirection: direction,
        child: TRFeedbackRegion(semanticLabel: 'Feedback', child: child!),
      ),
    ),
    home: Scaffold(
      body: Builder(
        builder: (context) {
          host = context;
          return child;
        },
      ),
    ),
  );

  Finder layer(TRLayerBoundaryKind kind) =>
      find.byWidgetPredicate((w) => w is TRLayerBoundary && w.kind == kind);

  _Frame frame(WidgetTester t, Finder root) {
    final box = find.descendant(
      of: root,
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
                w.decoration is BoxDecoration &&
                (w.decoration! as BoxDecoration).border != null ||
            w is Material && w.shape is RoundedRectangleBorder,
      ),
    );
    final widget = t.widget(box.first);
    if (widget is Material) {
      final shape = widget.shape! as RoundedRectangleBorder;
      return (
        fill: widget.color,
        edge: shape.side.color,
        radius: (shape.borderRadius as BorderRadius).topLeft.x,
        shadow: false,
      );
    }
    final decoration = (widget as Container).decoration! as BoxDecoration;
    return (
      fill: decoration.color,
      edge: decoration.border!.top.color,
      radius: (decoration.borderRadius! as BorderRadius).topLeft.x,
      shadow: decoration.boxShadow != null,
    );
  }

  for (final dark in [false, true]) {
    testWidgets('each family shares one frame (dark: $dark)', (t) async {
      final frames = <String, _Frame>{};
      final colors = (dark ? TinyrackTheme.dark() : TinyrackTheme.light())
          .extension<TinyrackThemeData>()!;
      await t.pumpWidget(
        app(
          const TRPopover(
            defaultOpen: true,
            trigger: Text('Open'),
            content: Text('Body'),
          ),
          dark: dark,
        ),
      );
      await t.pumpAndSettle();
      frames['popover'] = frame(t, layer(TRLayerBoundaryKind.popover));
      await t.pumpWidget(
        app(
          const Column(
            children: [
              Expanded(child: TRDialog(title: Text('A'))),
              Expanded(child: TRAlertDialog(title: Text('B'))),
            ],
          ),
          dark: dark,
        ),
      );
      frames['dialog'] = frame(t, layer(TRLayerBoundaryKind.dialog));
      frames['alert'] = frame(t, layer(TRLayerBoundaryKind.alertDialog));
      TextStyle title(String text) =>
          DefaultTextStyle.of(t.element(find.text(text))).style;
      expect(title('A').fontWeight, title('B').fontWeight);
      expect(title('A').height, title('B').height);
      await t.pumpWidget(
        app(
          const Align(
            alignment: Alignment.bottomCenter,
            child: TRDrawer(title: Text('C'), content: Text('Body')),
          ),
          dark: dark,
        ),
      );
      frames['drawer'] = frame(t, layer(TRLayerBoundaryKind.drawer));
      await t.pumpWidget(app(const SizedBox.expand(), dark: dark));
      TRToast.show(host, message: 'Saved');
      await t.pump();
      frames['toast'] = frame(t, find.byType(TRFeedbackRegion));
      for (final MapEntry(:key, :value) in frames.entries) {
        expect(value.fill, colors.surfaceFloating, reason: key);
        expect(value.edge, colors.borderFloating, reason: key);
        final modal = const {'dialog', 'alert', 'drawer'}.contains(key);
        expect(value.radius, modal ? 14 : 10, reason: key);
        expect(value.shadow, !modal, reason: key);
      }
      if (dark) expect(colors.surfaceFloating, isNot(colors.surface));
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('a layer opened from a header keeps its own hierarchy', (
    t,
  ) async {
    Color? fill(String label) {
      final colors = t
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.widgetWithText(TRButton, label),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((w) => w.decoration)
          .whereType<BoxDecoration>()
          .map((d) => d.color)
          .whereType<Color>()
          .where((c) => c.a > 0);
      return colors.firstOrNull;
    }

    Widget apply() => TRButton(
      intent: TRIntent.primary,
      onPressed: () {},
      child: const Text('Apply'),
    );
    await t.pumpWidget(app(Center(child: apply())));
    final expected = fill('Apply');
    expect(expected, isNotNull);
    await t.pumpWidget(
      app(
        HeaderControls(
          child: TRPopover(
            defaultOpen: true,
            trigger: const Text('Open'),
            content: const Text('Body'),
            actions: apply(),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(fill('Apply'), expected);
  });

  testWidgets('quiet fills stay visible on a dark floating surface', (t) async {
    late TinyrackThemeData once, twice;
    Widget probe(ValueChanged<TinyrackThemeData> read) => Builder(
      builder: (context) {
        read(context.tinyrackTheme);
        return const SizedBox();
      },
    );
    await t.pumpWidget(
      app(
        TRDialog(
          content: Column(
            children: [
              probe((value) => once = value),
              TRLayerSurface(child: probe((value) => twice = value)),
            ],
          ),
        ),
        dark: true,
      ),
    );
    expect(once.surfaceMuted, isNot(once.surfaceFloating));
    expect(twice.surfaceMuted, once.surfaceMuted);
    // Resting, hover, selected and pressed rows must all differ.
    expect({
      once.surfaceFloating,
      once.surfaceMuted,
      once.surfaceHover,
      once.surfaceSelected,
      once.surfacePressed,
    }, hasLength(5));
    expect(twice.surfaceHover, once.surfaceHover);
    const resting = Color(0xff343735);
    expect(TRFloatingContent.controlEdgeOf(once, resting), once.borderStrong);
    final page = TinyrackTheme.dark().extension<TinyrackThemeData>()!;
    expect(TRFloatingContent.controlEdgeOf(page, resting), resting);
  });

  for (final direction in TextDirection.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('long feedback stays inside a phone ($direction, $scale)', (
        t,
      ) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(320, 640);
        addTearDown(t.view.reset);
        await t.pumpWidget(
          app(const SizedBox.expand(), scale: scale, direction: direction),
        );
        TRSnackbar.show(
          host,
          message: 'The update could not be downloaded from the server',
          actionLabel: 'Try again',
          variant: TRStatusVariant.danger,
          onAction: () {},
        );
        await t.pump();
        expect(t.takeException(), isNull);
        final icon = t.getRect(find.byType(Icon));
        final text = t.getRect(find.textContaining('The update'));
        final action = t.getRect(find.text('Try again'));
        for (final part in [icon, text, action]) {
          expect(part.left, greaterThanOrEqualTo(16));
          expect(part.right, lessThanOrEqualTo(304));
        }
        expect(icon.overlaps(text), isFalse);
        expect(action.overlaps(text), isFalse);
        await t.pumpWidget(const SizedBox());
      });
    }

    testWidgets('a sheet closes from its header ($direction)', (t) async {
      await t.pumpWidget(app(const SizedBox.expand(), direction: direction));
      showTRDrawer<void>(
        context: host,
        builder: (_) => TRDrawer(
          title: const Text('Filters'),
          content: const SizedBox(height: 80, width: double.infinity),
          actions: TRButton(onPressed: () {}, child: const Text('Apply')),
        ),
      );
      await t.pumpAndSettle();
      final sheet = t.getRect(layer(TRLayerBoundaryKind.drawer));
      final close = t.getRect(find.byType(TRIconButton));
      final title = t.getRect(find.text('Filters'));
      final apply = t.getRect(find.widgetWithText(TRButton, 'Apply'));
      final ltr = direction == TextDirection.ltr;
      final glyph = t.getRect(find.byType(Icon));
      expectEqualGaps(
        ltr
            ? [title.left - sheet.left, sheet.right - apply.right]
            : [sheet.right - title.right, apply.left - sheet.left],
      );
      final gap = ltr ? sheet.right - close.right : close.left - sheet.left;
      expect(gap, greaterThanOrEqualTo(4));
      expect(
        ltr ? sheet.right - glyph.right : glyph.left - sheet.left,
        inInclusiveRange(16, 20),
      );
      // The edge of the target is as tappable as its center.
      await t.tapAt(
        ltr
            ? close.centerRight - const Offset(1, 0)
            : close.centerLeft + const Offset(1, 0),
      );
      await t.pumpAndSettle();
      expect(find.text('Filters'), findsNothing);
    });
  }

  testWidgets('an adaptive panel swaps presentation with one contract', (
    t,
  ) async {
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final controller = TRPanelController();
    addTearDown(controller.dispose);
    var opened = 0, value = 0;
    late StateSetter update;
    final panel = StatefulBuilder(
      builder: (context, setState) {
        update = setState;
        return TRAdaptivePanel(
          controller: controller,
          onOpen: () => opened++,
          title: const Text('Panel'),
          triggerBuilder: (_, toggle) =>
              TRButton(onPressed: toggle, child: const Text('Open')),
          contentBuilder: (_) => Text('Value $value'),
          actionsBuilder: (_, close) =>
              TRButton(onPressed: close, child: const Text('Done')),
        );
      },
    );
    for (final (width, drawer) in [(390.0, true), (1000.0, false)]) {
      t.view.physicalSize = Size(width, 800);
      await t.pumpWidget(app(Center(child: panel)));
      await t.pumpAndSettle();
      final before = opened;
      await t.tap(find.text('Open'));
      await t.pumpAndSettle();
      expect(opened, before + 1);
      expect(controller.isOpen, isTrue);
      expect(find.byType(TRDrawer), drawer ? findsOneWidget : findsNothing);
      update(() => value++);
      await t.pumpAndSettle();
      expect(find.text('Value $value'), findsOneWidget);
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(controller.isOpen, isFalse);
      expect(find.text('Panel'), findsNothing);
    }
    // Resizing across the breakpoint moves the same panel to its other form
    // without starting a new draft.
    controller.open();
    await t.pumpAndSettle();
    final before = opened;
    for (final (width, drawer) in [
      (390.0, true),
      (1000.0, false),
      (390.0, true),
    ]) {
      t.view.physicalSize = Size(width, 800);
      await t.pumpAndSettle();
      expect(find.text('Panel'), findsOneWidget);
      expect(find.byType(TRDrawer), drawer ? findsOneWidget : findsNothing);
      expect(controller.isOpen, isTrue);
    }
    expect(opened, before);
    // Neither does removing the page that owns it.
    await t.pumpWidget(app(const SizedBox()));
    await t.pumpAndSettle();
    expect(find.byType(TRDrawer), findsNothing);
  });

  for (final width in [390.0, 1000.0]) {
    testWidgets('a locked panel only closes through its owner ($width)', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width, 800);
      addTearDown(t.view.reset);
      final controller = TRPanelController();
      addTearDown(controller.dispose);
      await t.pumpWidget(
        app(
          Center(
            child: TRAdaptivePanel(
              controller: controller,
              locked: true,
              contentScrolls: true,
              title: const Text('Panel'),
              triggerBuilder: (_, toggle) =>
                  TRButton(onPressed: toggle, child: const Text('Open')),
              contentBuilder: (_) => ListView(
                shrinkWrap: true,
                children: [
                  for (var i = 0; i < 60; i++)
                    SizedBox(height: 40, child: Text('$i')),
                ],
              ),
            ),
          ),
        ),
      );
      controller.open();
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.tapAt(const Offset(4, 4));
      await t.pumpAndSettle();
      expect(find.text('Panel'), findsOneWidget);
      controller.close();
      await t.pumpAndSettle();
      expect(find.text('Panel'), findsNothing);
      expect(controller.isOpen, isFalse);
    });

    testWidgets('unanchored details adapt too ($width)', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width, 800);
      addTearDown(t.view.reset);
      await t.pumpWidget(app(const SizedBox.expand()));
      final result = showTRPanel<int>(
        context: host,
        title: const Text('Details'),
        contentBuilder: (_) => const Text('Body'),
        actionsBuilder: (context) => TRButton(
          onPressed: () => Navigator.pop(context, 7),
          child: const Text('Done'),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.byType(TRDrawer),
        width < 600 ? findsOneWidget : findsNothing,
      );
      expect(
        find.byType(TRDialog),
        width < 600 ? findsNothing : findsOneWidget,
      );
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(await result, 7);
    });

    testWidgets('open details follow the window from $width', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width, 800);
      addTearDown(t.view.reset);
      await t.pumpWidget(app(const SizedBox.expand()));
      final result = showTRPanel<int>(
        context: host,
        size: TRDialogSize.large,
        title: const Text('Details'),
        contentBuilder: (_) => const Text('Body'),
        actionsBuilder: (context) => TRButton(
          onPressed: () => Navigator.pop(context, 7),
          child: const Text('Done'),
        ),
      );
      await t.pumpAndSettle();
      for (final next in [1280.0, 390.0, width]) {
        t.view.physicalSize = Size(next, 800);
        await t.pumpAndSettle();
        expect(
          find.byType(TRDrawer),
          next < 600 ? findsOneWidget : findsNothing,
        );
        expect(
          find.byType(TRDialog),
          next < 600 ? findsNothing : findsOneWidget,
        );
        expect(find.text('Body'), findsOneWidget);
        expect(t.takeException(), isNull);
      }
      await t.tap(find.text('Done'));
      await t.pumpAndSettle();
      expect(await result, 7);
    });
  }
}
