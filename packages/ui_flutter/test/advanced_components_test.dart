import 'dart:async';
import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:tinyrack_ui/src/generated/tokens.g.dart';
// ignore: implementation_imports
import 'package:tinyrack_ui/src/internal/layer.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  testWidgets(
    'toolbar distinguishes selected formatting from ordinary commands',
    (t) async {
      await t.pumpWidget(
        _app(
          TRToolbar(
            children: [
              TRToolbarButton(
                selected: true,
                onPressed: () {},
                child: const Text('B'),
              ),
              TRToolbarButton(
                selected: false,
                onPressed: () {},
                child: const Text('I'),
              ),
              TRToolbarButton(onPressed: () {}, child: const Text('S')),
            ],
          ),
        ),
      );
      final active = find.text('B'), command = find.text('S');
      expect(t.getRect(active).center.dy, t.getRect(command).center.dy);
      expect(
        t.getSemantics(active).flagsCollection.isSelected,
        Tristate.isTrue,
      );
      expect(
        t.getSemantics(find.text('I')).flagsCollection.isSelected,
        Tristate.isFalse,
      );
      expect(t.getSemantics(command).flagsCollection.isSelected, Tristate.none);
    },
  );
  group('anchored layers', () {
    testWidgets('popover controller opens, Escape closes, and focus restores', (
      tester,
    ) async {
      final controller = TRPopoverController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      await tester.pumpWidget(
        _app(
          Focus(
            focusNode: focusNode,
            child: TRPopover(
              controller: controller,
              trigger: const Text('Details'),
              content: const Text('Popover content'),
            ),
          ),
        ),
      );
      focusNode.requestFocus();
      await tester.pump();
      controller.open();
      await tester.pumpAndSettle();
      expect(find.text('Popover content'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Popover content'), findsNothing);
      expect(focusNode.hasFocus, isTrue);
    });

    testWidgets('tooltip honors provider hover delays', (tester) async {
      await tester.pumpWidget(
        _app(
          const TRTooltipProvider(
            openDelay: Duration(milliseconds: 200),
            child: TRTooltip(
              message: 'Refresh rack',
              width: 160,
              child: Text('Refresh'),
            ),
          ),
        ),
      );
      expect(tester.widget<TRTooltip>(find.byType(TRTooltip)).width, 160);
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(gesture.removePointer);
      await gesture.addPointer(location: Offset.zero);
      await gesture.moveTo(tester.getCenter(find.text('Refresh')));
      await tester.pump(const Duration(milliseconds: 199));
      expect(find.text('Refresh rack'), findsNothing);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();
      expect(find.text('Refresh rack'), findsOneWidget);
    });

    testWidgets('a focus tooltip keeps an open menubar menu when it closes', (
      tester,
    ) async {
      final triggerFocus = FocusNode(debugLabel: 'tooltip trigger');
      addTearDown(triggerFocus.dispose);
      await tester.pumpWidget(
        _app(
          TRTooltipProvider(
            openDelay: const Duration(milliseconds: 200),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TRMenubar(
                  menus: <TRMenubarMenu>[
                    TRMenubarMenu(
                      trigger: const Text('File'),
                      menuChildren: <Widget>[
                        TRMenuItem(
                          onPressed: () {},
                          child: const Text('New rack'),
                        ),
                      ],
                    ),
                  ],
                ),
                TRTooltip(
                  message: 'Pick a project',
                  // Keep the tooltip surface off the menubar so tapping a menu
                  // trigger is a real hit rather than an overlay-blocked tap.
                  placement: TRLayerPlacement.bottomCenter,
                  child: Focus(
                    focusNode: triggerFocus,
                    child: const Text('Project'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      triggerFocus.requestFocus();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.text('Pick a project'), findsOneWidget);

      await tester.tap(find.text('File'));
      await tester.pump();
      expect(find.text('New rack'), findsOneWidget);

      // The tooltip never took focus, so closing it must not pull focus back to
      // its trigger and make the menubar dismiss itself.
      await tester.pumpAndSettle();
      expect(find.text('New rack'), findsOneWidget);
      expect(triggerFocus.hasPrimaryFocus, isFalse);
      expect(find.text('Pick a project'), findsNothing);
    });

    testWidgets('tooltip can close while its trigger is being laid out', (
      tester,
    ) async {
      var open = true;
      late StateSetter update;

      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return TRTooltip.controlled(
                open: open,
                message: 'Current model',
                child: const Text('Model'),
              );
            },
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Current model'), findsOneWidget);

      update(() => open = false);
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Current model'), findsNothing);
    });

    testWidgets('tooltip closes when a pointer activates its trigger', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRTooltipProvider(
            openDelay: Duration.zero,
            closeDelay: Duration.zero,
            child: TRTooltip(
              message: 'Choose project',
              child: TextButton(
                onPressed: () {},
                child: const Text('Projects'),
              ),
            ),
          ),
        ),
      );
      final pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(pointer.removePointer);
      await pointer.addPointer(location: Offset.zero);
      await pointer.moveTo(tester.getCenter(find.text('Projects')));
      await tester.pumpAndSettle();
      expect(find.text('Choose project'), findsOneWidget);

      final triggerCenter = tester.getCenter(find.text('Projects'));
      await pointer.down(triggerCenter);
      await pointer.up();
      await tester.pumpAndSettle();

      expect(find.text('Choose project'), findsNothing);
    });

    testWidgets('pointer focus does not reopen a tooltip over its menu', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRTooltipProvider(
            openDelay: Duration.zero,
            closeDelay: Duration.zero,
            child: TRTooltip(
              message: 'Choose project',
              child: TRMenu(
                trigger: const Text('Projects'),
                menuChildren: <Widget>[
                  TRMenuItem(
                    onPressed: () {},
                    child: const Text('Project menu item'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Projects'));
      await tester.pumpAndSettle();

      expect(find.text('Project menu item'), findsOneWidget);
      expect(find.text('Choose project'), findsNothing);
    });

    testWidgets('tooltip closes when the keyboard activates its trigger', (
      tester,
    ) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await tester.pumpWidget(
        _app(
          TRTooltipProvider(
            openDelay: Duration.zero,
            closeDelay: Duration.zero,
            child: Builder(
              builder: (context) => TRTooltip(
                message: 'Choose project',
                child: TextButton(
                  focusNode: focusNode,
                  onPressed: () => showTRDialog<void>(
                    context: context,
                    requestFocus: false,
                    builder: (_) =>
                        const TRDialog(content: Text('Project dialog')),
                  ),
                  child: const Text('Projects'),
                ),
              ),
            ),
          ),
        ),
      );
      focusNode.requestFocus();
      await tester.pumpAndSettle();
      expect(find.text('Choose project'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.text('Project dialog'), findsOneWidget);
      expect(find.text('Choose project'), findsNothing);
    });

    testWidgets('controlled tooltip reports trigger activation', (
      tester,
    ) async {
      var open = true;
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => TRTooltip.controlled(
              open: open,
              message: 'Choose project',
              onOpenChange: (value) => setState(() => open = value),
              child: TextButton(
                onPressed: () {},
                child: const Text('Projects'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Choose project'), findsOneWidget);

      await tester.tap(find.text('Projects'));
      await tester.pumpAndSettle();

      expect(open, isFalse);
      expect(find.text('Choose project'), findsNothing);
    });

    testWidgets('long press still opens and closes a tooltip', (tester) async {
      await tester.pumpWidget(
        _app(
          const TRTooltipProvider(
            openDelay: Duration.zero,
            closeDelay: Duration.zero,
            child: TRTooltip(
              message: 'Choose project',
              child: Text('Projects'),
            ),
          ),
        ),
      );
      final pointer = await tester.startGesture(
        tester.getCenter(find.text('Projects')),
      );
      await tester.pump(kLongPressTimeout);
      await tester.pump();
      expect(find.text('Choose project'), findsOneWidget);

      await pointer.up();
      await tester.pumpAndSettle();
      expect(find.text('Choose project'), findsNothing);
    });

    testWidgets('preview card keeps its interactive surface open on hover', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const TRPreviewCard(
            openDelay: Duration.zero,
            closeDelay: Duration(milliseconds: 100),
            trigger: Text('Rack alpha'),
            content: Text('Healthy services'),
          ),
        ),
      );
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(gesture.removePointer);
      await gesture.addPointer(location: Offset.zero);
      await gesture.moveTo(tester.getCenter(find.text('Rack alpha')));
      await tester.pumpAndSettle();
      expect(find.text('Healthy services'), findsOneWidget);
      await gesture.moveTo(tester.getCenter(find.text('Healthy services')));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Healthy services'), findsOneWidget);
    });

    testWidgets('preview card stays open while its trigger keeps focus', (
      tester,
    ) async {
      final controller = TRPreviewCardController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      await tester.pumpWidget(
        _app(
          TRPreviewCard(
            controller: controller,
            openDelay: Duration.zero,
            closeDelay: const Duration(milliseconds: 100),
            trigger: TRIconButton(
              focusNode: focusNode,
              icon: const Icon(Icons.info_outline),
              label: 'Rack health',
              onPressed: () {},
            ),
            content: const Text('Healthy services'),
          ),
        ),
      );

      focusNode.requestFocus();
      controller.open();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 150));

      expect(focusNode.hasFocus, isTrue);
      expect(find.text('Healthy services'), findsOneWidget);
    });
  });

  group('typed inputs', () {
    testWidgets('autocomplete options inherit comfortable density', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRUiDensityScope(
            density: TRUiDensity.comfortable,
            child: TRAutocomplete<String>(
              items: [
                TRAutocompleteItem(value: 'alpha', label: 'Alpha'),
                TRAutocompleteItem(value: 'alpine', label: 'Alpine'),
              ],
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'al');
      await tester.pumpAndSettle();
      final option = find.widgetWithText(MenuItemButton, 'Alpha');
      expect(
        tester.getSize(option).height,
        TRControlMetrics.heightOf(TRUiSize.xl),
      );
      expect(
        tester
            .widget<MenuItemButton>(option)
            .style
            ?.textStyle
            ?.resolve({})
            ?.fontSize,
        TRControlMetrics.fontSizeOf(TRUiSize.xl),
      );
    });

    testWidgets('autocomplete keeps input focus while pointer hovers options', (
      tester,
    ) async {
      final controller = TRAutocompleteController<String>();
      var selectionCount = 0;
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          TRAutocomplete<String>(
            controller: controller,
            items: const [
              TRAutocompleteItem(value: 'alpha', label: 'Alpha'),
              TRAutocompleteItem(value: 'alpine', label: 'Alpine'),
            ],
            onSelected: (_) => selectionCount += 1,
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'al');
      await tester.pumpAndSettle();
      expect(find.text('Alpha'), findsOneWidget);

      final pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(pointer.removePointer);
      await pointer.addPointer(location: Offset.zero);
      await pointer.moveTo(tester.getCenter(find.text('Alpha')));
      await tester.pumpAndSettle();

      expect(controller.focusNode.hasFocus, isTrue);
      expect(find.text('Alpha'), findsOneWidget);
      await tester.tap(find.text('Alpha'));
      await tester.pumpAndSettle();
      expect(selectionCount, 1);
      expect(controller.value, 'alpha');
    });

    testWidgets(
      'autocomplete input re-tap keeps focus and outside tap dismisses options',
      (tester) async {
        final controller = TRAutocompleteController<String>();
        var focusLosses = 0;
        void trackFocus() {
          if (!controller.focusNode.hasFocus) focusLosses += 1;
        }

        controller.focusNode.addListener(trackFocus);
        addTearDown(() => controller.focusNode.removeListener(trackFocus));
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          _app(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(onPressed: () {}, child: const Text('Outside')),
                TRAutocomplete<String>(
                  controller: controller,
                  items: const [
                    TRAutocompleteItem(value: 'alpha', label: 'Alpha'),
                    TRAutocompleteItem(value: 'alpine', label: 'Alpine'),
                  ],
                ),
              ],
            ),
          ),
        );

        await tester.enterText(find.byType(TextFormField), 'al');
        await tester.pumpAndSettle();
        expect(find.text('Alpha'), findsOneWidget);

        await tester.tap(
          find.byType(TextFormField),
          kind: PointerDeviceKind.mouse,
        );
        await tester.pumpAndSettle();
        expect(focusLosses, 0);
        expect(controller.focusNode.hasFocus, isTrue);
        expect(find.text('Alpha'), findsOneWidget);

        await tester.tap(find.text('Outside'), kind: PointerDeviceKind.mouse);
        await tester.pumpAndSettle();
        expect(controller.focusNode.hasFocus, isFalse);
        expect(find.text('Alpha'), findsNothing);
      },
    );

    testWidgets('autocomplete highlights and selects options with arrow keys', (
      tester,
    ) async {
      final controller = TRAutocompleteController<String>();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          TRAutocomplete<String>(
            controller: controller,
            items: const [
              TRAutocompleteItem(value: 'alpha', label: 'Alpha'),
              TRAutocompleteItem(value: 'alpine', label: 'Alpine'),
            ],
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'al');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();

      final highlightedFinder = find.widgetWithText(MenuItemButton, 'Alpine');
      final highlighted = tester.widget<MenuItemButton>(highlightedFinder);
      final colors = TinyrackTheme.light().extension<TinyrackThemeData>()!;
      final background = highlighted.style!.backgroundBuilder!(
        tester.element(highlightedFinder),
        const {},
        null,
      );
      expect(
        ((background as AnimatedContainer).decoration! as BoxDecoration).color,
        colors.surfaceHover,
      );
      expect(
        highlighted.style?.side?.resolve(const {}),
        const BorderSide(
          color: Colors.transparent,
          width: TRGeneratedBorders.defaultWidth,
        ),
      );

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(controller.value, 'alpine');
      expect(controller.query, 'Alpine');
      expect(find.text('Alpha'), findsNothing);
    });

    testWidgets('autocomplete Escape and Tab follow React focus behavior', (
      tester,
    ) async {
      final controller = TRAutocompleteController<String>();
      final nextFocus = FocusNode();
      String? selected;
      addTearDown(controller.dispose);
      addTearDown(nextFocus.dispose);
      await tester.pumpWidget(
        _app(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TRAutocomplete<String>(
                controller: controller,
                items: const [
                  TRAutocompleteItem(value: 'alpha', label: 'Alpha'),
                  TRAutocompleteItem(value: 'alpine', label: 'Alpine'),
                ],
                onSelected: (value) => selected = value,
              ),
              TextButton(
                focusNode: nextFocus,
                onPressed: () {},
                child: const Text('Next control'),
              ),
            ],
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'al');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Alpha'), findsNothing);
      expect(controller.focusNode.hasFocus, isTrue);

      await tester.enterText(find.byType(TextFormField), 'alp');
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(nextFocus.hasFocus, isTrue);
      expect(find.text('Alpha'), findsNothing);
      expect(controller.query, 'alp');
      expect(selected, isNull);
    });

    testWidgets('autocomplete scrolls the keyboard highlight into view', (
      tester,
    ) async {
      final controller = TRAutocompleteController<int>();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          TRAutocomplete<int>(
            controller: controller,
            items: [
              for (var index = 0; index < 20; index += 1)
                TRAutocompleteItem(value: index, label: 'Item $index'),
            ],
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'Item');
      await tester.pumpAndSettle();
      for (var index = 0; index < 15; index += 1) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
      }
      await tester.pumpAndSettle();

      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).last,
      );
      expect(scrollable.position.pixels, greaterThan(0));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(controller.value, 15);
      expect(controller.query, 'Item 15');
    });

    testWidgets('autocomplete discards a stale asynchronous response', (
      tester,
    ) async {
      final oldRequest = Completer<Iterable<TRAutocompleteItem<String>>>();
      final newRequest = Completer<Iterable<TRAutocompleteItem<String>>>();
      await tester.pumpWidget(
        _app(
          TRAutocomplete<String>(
            optionsBuilder: (query) =>
                query == 'n' ? oldRequest.future : newRequest.future,
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'n');
      await tester.pump();
      await tester.enterText(find.byType(TextFormField), 'ne');
      newRequest.complete(const [
        TRAutocompleteItem(value: 'new', label: 'New result'),
      ]);
      await tester.pumpAndSettle();
      oldRequest.complete(const [
        TRAutocompleteItem(value: 'old', label: 'Old result'),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('New result'), findsOneWidget);
      expect(find.text('Old result'), findsNothing);
    });

    testWidgets('single and multi comboboxes update typed selections', (
      tester,
    ) async {
      String? single;
      List<String>? multiple;
      const items = [
        TRComboboxItem(value: 'stable', label: 'Stable'),
        TRComboboxItem(value: 'beta', label: 'Beta'),
      ];
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              TRCombobox<String>(
                items: items,
                onValueChange: (value) => single = value,
              ),
              TRMultiCombobox<String>(
                items: items,
                onValueChange: (value) => multiple = value,
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.byType(TextFormField).first);
      await tester.enterText(find.byType(TextFormField).first, 'Bet');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beta').last);
      await tester.pumpAndSettle();
      expect(single, 'beta');

      await tester.tap(find.byType(TextFormField).last);
      await tester.enterText(find.byType(TextFormField).last, 'Sta');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stable').last);
      await tester.pumpAndSettle();
      expect(multiple, ['stable']);
      expect(find.byType(InputChip), findsOneWidget);
    });

    testWidgets('number field formats by locale and supports keyboard steps', (
      tester,
    ) async {
      double? value;
      await tester.pumpWidget(
        _app(
          TRNumberField(
            defaultValue: 1234.5,
            numberFormat: NumberFormat.decimalPattern('de_DE'),
            onValueChange: (next) => value = next,
          ),
        ),
      );
      final field = find.byType(TextField).first;
      expect(
        tester.widget<TextField>(field).controller!.text,
        contains('1.234'),
      );
      await tester.tap(field);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(value, 1235.5);
    });

    testWidgets('number field supporting text spans the whole control', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const SizedBox(
            width: 400,
            child: TRNumberField(
              defaultValue: 7337,
              helperText:
                  'Choose a port from 1 to 65535. Applying restarts '
                  'the embedded daemon when it is running.',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The supporting text belongs to the number field, not to the numeric
      // input inside it: trapped at the input's width it wraps into a column
      // tall enough to push the steppers off the input's row.
      final decrement = tester.getRect(find.byType(TextButton).first);
      final increment = tester.getRect(find.byType(TextButton).last);
      final input = tester.getRect(find.byType(TextField));
      final supporting = tester.getRect(
        find.text(
          'Choose a port from 1 to 65535. Applying restarts the embedded '
          'daemon when it is running.',
        ),
      );

      expect(decrement.center.dy, closeTo(input.center.dy, 0.5));
      expect(increment.center.dy, closeTo(input.center.dy, 0.5));
      expect(supporting.left, closeTo(decrement.left, 0.5));
      expect(supporting.top, greaterThan(input.bottom));
      expect(supporting.width, greaterThan(input.width));
    });

    testWidgets('number field marks its input invalid without repeating the '
        'message', (tester) async {
      await tester.pumpWidget(
        _app(
          const TRNumberField(
            defaultValue: 70000,
            errorText: 'Enter a whole number from 1 to 65535.',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Enter a whole number from 1 to 65535.'),
        findsOneWidget,
      );
      final border = tester
          .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
          .map((container) => container.foregroundDecoration)
          .whereType<BoxDecoration>()
          .map((decoration) => decoration.border!.top.color);
      expect(border, contains(_colors.dangerBorder));
    });

    testWidgets('OTP paste is filtered, limited, and completes once full', (
      tester,
    ) async {
      String? completed;
      await tester.pumpWidget(
        _app(TROtpField(length: 4, onCompleted: (value) => completed = value)),
      );
      await tester.enterText(find.byType(TextField), '12a345');
      await tester.pump();
      expect(completed, '1234');
      expect(find.text('1'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('OTP uiSize scales slots along the control height scale', (
      tester,
    ) async {
      for (final (size, expected) in const [
        (TRUiSize.md, TRGeneratedControlMetrics.mdHeight),
        (TRUiSize.lg, TRGeneratedControlMetrics.lgHeight),
      ]) {
        // AnimatedContainer tweens its box, so settle before measuring.
        await tester.pumpWidget(_app(TROtpField(length: 4, uiSize: size)));
        await tester.pumpAndSettle();
        final slot = tester.getSize(find.byType(AnimatedContainer).first);
        expect(slot.width, expected);
        expect(slot.height, expected);
      }
    });

    testWidgets('OTP md sizing and gap stay at the pre-uiSize defaults', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const TROtpField(length: 4)));
      await tester.pump();
      expect(
        tester.getSize(find.byType(AnimatedContainer).first).width,
        TRGeneratedControlMetrics.mdHeight,
      );
      final gaps = tester
          .widgetList<SizedBox>(
            find.descendant(
              of: find.byType(TROtpField),
              matching: find.byType(SizedBox),
            ),
          )
          .where((box) => box.width == TRGeneratedControlMetrics.mdGap);
      expect(gaps.length, 3);
    });

    testWidgets('scalar and range sliders enforce values and minimum gap', (
      tester,
    ) async {
      double? scalar;
      RangeValues? range;
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              SizedBox(
                width: 320,
                child: TRSlider(
                  defaultValue: 40,
                  semanticLabel: 'Traffic',
                  onValueChange: (value) => scalar = value,
                ),
              ),
              SizedBox(
                width: 320,
                child: TRRangeSlider(
                  minGap: 20,
                  onValueChange: (value) => range = value,
                ),
              ),
              const TRSlider(vertical: true, enabled: false),
            ],
          ),
        ),
      );
      final semanticsHandle = tester.ensureSemantics();
      await tester.pump();
      final scalarSemantics = tester.getSemantics(find.byType(TRSlider).first);
      expect(scalarSemantics.value, '40');
      expect(scalarSemantics.decreasedValue, '39');
      expect(scalarSemantics.increasedValue, '41');
      expect(
        scalarSemantics.getSemanticsData().hasAction(SemanticsAction.increase),
        isTrue,
      );

      final scalarControl = find.descendant(
        of: find.byType(TRSlider).first,
        matching: find.byType(GestureDetector),
      );
      final scalarRect = tester.getRect(scalarControl);
      final scalarGesture = await tester.startGesture(
        Offset(scalarRect.left + scalarRect.width * 0.4, scalarRect.center.dy),
      );
      await scalarGesture.moveTo(
        Offset(scalarRect.left + scalarRect.width * 0.5, scalarRect.center.dy),
      );
      await scalarGesture.up();
      await tester.pump();
      expect(scalar, 50);

      final rangeControl = find.descendant(
        of: find.byType(TRRangeSlider),
        matching: find.byType(GestureDetector),
      );
      final rangeRect = tester.getRect(rangeControl);
      final gesture = await tester.startGesture(
        Offset(rangeRect.left + rangeRect.width * 0.25, rangeRect.center.dy),
      );
      await gesture.moveTo(
        Offset(rangeRect.left + rangeRect.width * 0.65, rangeRect.center.dy),
      );
      await gesture.up();
      await tester.pump();
      expect(range!.end - range!.start, greaterThanOrEqualTo(20));
      final verticalSize = tester.getSize(find.byType(TRSlider).last);
      expect(verticalSize.height, greaterThan(verticalSize.width));
      semanticsHandle.dispose();
    });

    testWidgets('range slider adjusts the driven thumb from the keyboard', (
      tester,
    ) async {
      RangeValues? range;
      final semanticsHandle = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          SizedBox(
            width: 320,
            child: TRRangeSlider(
              defaultValue: const RangeValues(20, 80),
              minGap: 20,
              onValueChange: (value) => range = value,
              semanticLabel: 'Maintenance window',
              step: 5,
            ),
          ),
        ),
      );
      final control = find.descendant(
        of: find.byType(TRRangeSlider),
        matching: find.byType(GestureDetector),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      final semantics = tester.getSemantics(find.byType(TRRangeSlider));
      expect(semantics.value, '20–80');
      expect(semantics.increasedValue, '25–80');
      expect(semantics.decreasedValue, '15–80');
      expect(
        semantics.getSemanticsData().hasAction(SemanticsAction.increase),
        isTrue,
      );

      // Arrow keys drive the start thumb until a pan hands over to the end one.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(range, const RangeValues(25, 80));

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(range, const RangeValues(20, 80));

      final rect = tester.getRect(control);
      final gesture = await tester.startGesture(
        Offset(rect.left + rect.width * 0.8, rect.center.dy),
      );
      await gesture.up();
      await tester.pump();

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(range, const RangeValues(20, 85));

      // The driven thumb absorbs the minimum gap instead of pushing the other.
      for (var press = 0; press < 20; press += 1) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pump();
      }
      expect(range, const RangeValues(20, 40));

      semanticsHandle.dispose();
    });

    testWidgets('slider form field shows and clears its validation error', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      double? saved;
      await tester.pumpWidget(
        _app(
          SizedBox(
            width: 320,
            child: Form(
              key: formKey,
              child: TRSliderFormField(
                autovalidateMode: AutovalidateMode.onUserInteraction,
                initialValue: 30,
                label: 'Reserved capacity',
                onSaved: (value) => saved = value,
                validator: (value) =>
                    (value ?? 0) < 60 ? 'Reserve at least 60%.' : null,
              ),
            ),
          ),
        ),
      );
      expect(find.text('Reserve at least 60%.'), findsNothing);

      expect(formKey.currentState?.validate(), isFalse);
      await tester.pump();
      expect(find.text('Reserve at least 60%.'), findsOneWidget);

      // Dragging past the threshold clears the message and lets save() run.
      final control = find.descendant(
        of: find.byType(TRSlider),
        matching: find.byType(GestureDetector),
      );
      final rect = tester.getRect(control);
      final gesture = await tester.startGesture(
        Offset(rect.left + rect.width * 0.8, rect.center.dy),
      );
      await gesture.up();
      await tester.pump();
      expect(find.text('Reserve at least 60%.'), findsNothing);

      expect(formKey.currentState?.validate(), isTrue);
      formKey.currentState?.save();
      expect(saved, 80);
    });

    testWidgets('slider sizes follow the shared control scale', (tester) async {
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              for (final uiSize in TRUiSize.values)
                SizedBox(
                  key: ValueKey(uiSize),
                  width: 320,
                  child: TRSlider(defaultValue: 40, uiSize: uiSize),
                ),
            ],
          ),
        ),
      );
      double controlHeight(TRUiSize uiSize) => tester
          .getSize(
            find.descendant(
              of: find.byKey(ValueKey(uiSize)),
              matching: find.byType(GestureDetector),
            ),
          )
          .height;

      expect(controlHeight(TRUiSize.md), TRGeneratedControlMetrics.mdHeight);
      expect(controlHeight(TRUiSize.lg), TRGeneratedControlMetrics.lgHeight);
      expect(controlHeight(TRUiSize.xl), TRGeneratedControlMetrics.xlHeight);
    });
  });

  group('forms and navigation', () {
    testWidgets('TRForm collects read-only values and omits disabled values', (
      tester,
    ) async {
      final formKey = GlobalKey<TRFormState>();
      final rack = TextEditingController(text: 'alpha');
      final secret = TextEditingController(text: 'hidden');
      addTearDown(rack.dispose);
      addTearDown(secret.dispose);
      await tester.pumpWidget(
        _app(
          TRForm(
            key: formKey,
            child: Column(
              children: [
                TRTextField(name: 'rack', controller: rack, readOnly: true),
                TRTextField(name: 'secret', controller: secret, enabled: false),
              ],
            ),
          ),
        ),
      );
      expect(formKey.currentState!.values.toMap(), {'rack': 'alpha'});
    });

    testWidgets('tree and file navigation expand and select leaves', (
      tester,
    ) async {
      String? selected;
      await tester.pumpWidget(
        _app(
          TRTreeNav<String>(
            onValueChange: (value) => selected = value,
            items: const [
              TRTreeNavGroup(
                value: 'group',
                label: Text('Group'),
                children: [TRTreeNavLeaf(value: 'leaf', label: Text('Leaf'))],
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('Group'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('Leaf')).dx -
            tester.getTopLeft(find.text('Group')).dx,
        moreOrLessEquals(21),
      );
      await tester.tap(find.text('Leaf'));
      expect(selected, 'leaf');
    });

    testWidgets('tree navigation lays out group and leaf descriptions', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(240, 400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          const SizedBox(
            width: 200,
            child: TRTreeNav<String>(
              items: [
                TRTreeNavGroup(
                  value: 'group',
                  label: Text('Workspace'),
                  description: Text('Remote host · /repositories/workspace'),
                  initiallyExpanded: true,
                  children: [
                    TRTreeNavLeaf(
                      value: 'leaf',
                      label: Text('main'),
                      description: Text('/repositories/workspace'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .getTopLeft(find.text('Remote host · /repositories/workspace'))
            .dy,
        greaterThan(tester.getTopLeft(find.text('Workspace')).dy),
      );
      expect(
        tester.getTopLeft(find.text('/repositories/workspace')).dy,
        greaterThan(tester.getTopLeft(find.text('main')).dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('app shell switches between desktop and mobile navigation', (
      tester,
    ) async {
      final controller = TRAppShellController();
      addTearDown(controller.dispose);
      await tester.binding.setSurfaceSize(const Size(1200, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _app(
          TRAppShell(
            breakpoint: TRAppShellBreakpoint.sm,
            controller: controller,
            sidebar: const TRAppShellSidebar(
              child: Text('Responsive navigation'),
            ),
            main: const TRAppShellMain(child: Text('Page')),
          ),
        ),
      );
      expect(find.text('Responsive navigation'), findsOneWidget);
      await tester.binding.setSurfaceSize(const Size(390, 700));
      controller.openMobileNavigation();
      await tester.pumpAndSettle();
      expect(find.text('Responsive navigation'), findsOneWidget);
    });
  });

  group('system and menu compositions', () {
    testWidgets('alert dialog keeps form actions above the software keyboard', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(400, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const actionKey = ValueKey('keyboard-dialog-action');
      await tester.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: const Size(400, 600),
              viewInsets: const EdgeInsets.only(bottom: 240),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TRButton(
                onPressed: () => showTRAlertDialog<void>(
                  context: context,
                  builder: (_) => TRAlertDialog(
                    title: const Text('Keyboard alert'),
                    content: const Column(
                      children: [
                        SizedBox(height: 400),
                        TRTextField(label: 'Last alert field'),
                      ],
                    ),
                    actions: [
                      TRButton(
                        key: actionKey,
                        onPressed: null,
                        child: Text('Save'),
                      ),
                    ],
                  ),
                ),
                child: const Text('Open keyboard alert'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open keyboard alert'));
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byKey(actionKey)).bottom,
        lessThanOrEqualTo(360),
      );
      await tester.showKeyboard(find.byType(TextField));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(TextField)).bottom,
        lessThanOrEqualTo(360),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('alert dialog ignores backdrop and returns a typed result', (
      tester,
    ) async {
      bool? result;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TRButton(
              onPressed: () async {
                result = await showTRAlertDialog<bool>(
                  context: context,
                  builder: (context) => TRAlertDialog(
                    title: const Text('Delete?'),
                    actions: [
                      TRButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Confirm'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(2, 2));
      await tester.pumpAndSettle();
      expect(find.text('Delete?'), findsOneWidget);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(result, isTrue);
    });

    testWidgets(
      'alert dialog actions preserve the button contract and restore focus',
      (tester) async {
        final triggerFocusNode = FocusNode();
        addTearDown(triggerFocusNode.dispose);
        const referenceKey = ValueKey('reference-button');
        const actionKey = ValueKey('dialog-action');

        await tester.pumpWidget(
          _app(
            Builder(
              builder: (context) => Column(
                children: [
                  TRButton(
                    key: referenceKey,
                    appearance: TRAppearance.outline,
                    onPressed: () {},
                    child: const Text('Confirm'),
                  ),
                  TRButton(
                    focusNode: triggerFocusNode,
                    onPressed: () => showTRAlertDialog<void>(
                      context: context,
                      builder: (dialogContext) => TRAlertDialog(
                        title: const Text('Delete?'),
                        actions: [
                          TRButton(
                            key: actionKey,
                            appearance: TRAppearance.outline,
                            onPressed: () => Navigator.pop(dialogContext),
                            child: const Text('Confirm'),
                          ),
                        ],
                      ),
                    ),
                    child: const Text('Open'),
                  ),
                ],
              ),
            ),
          ),
        );
        triggerFocusNode.requestFocus();
        await tester.pump();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        final referenceRect = tester.getRect(find.byKey(referenceKey));
        final actionRect = tester.getRect(find.byKey(actionKey));
        expect(actionRect.size, referenceRect.size);
        final referenceLabelRect = tester.getRect(
          find.descendant(
            of: find.byKey(referenceKey),
            matching: find.text('Confirm'),
          ),
        );
        final actionLabelRect = tester.getRect(
          find.descendant(
            of: find.byKey(actionKey),
            matching: find.text('Confirm'),
          ),
        );
        expect(
          actionLabelRect.center - actionRect.center,
          referenceLabelRect.center - referenceRect.center,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('Delete?'), findsNothing);
        expect(triggerFocusNode.hasFocus, isTrue);

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Delete?'), findsNothing);
        expect(triggerFocusNode.hasFocus, isTrue);
      },
    );

    testWidgets('alert dialog wraps actions and keeps disabled actions inert', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(300, 420));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const cancelKey = ValueKey('cancel-action');
      const deleteKey = ValueKey('delete-action');

      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TRButton(
              onPressed: () => showTRAlertDialog<void>(
                context: context,
                builder: (dialogContext) => TRAlertDialog(
                  title: const Text('Delete?'),
                  actions: [
                    const TRButton(
                      key: cancelKey,
                      appearance: TRAppearance.outline,
                      onPressed: null,
                      child: Text('Keep this rack'),
                    ),
                    TRButton(
                      key: deleteKey,
                      intent: TRIntent.danger,
                      onPressed: () => Navigator.pop(dialogContext),
                      child: const Text('Delete permanently'),
                    ),
                  ],
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.byKey(deleteKey)).dy,
        greaterThan(tester.getTopLeft(find.byKey(cancelKey)).dy),
      );
      await tester.tap(find.byKey(cancelKey));
      await tester.pumpAndSettle();
      expect(find.text('Delete?'), findsOneWidget);
      await tester.tap(find.byKey(deleteKey));
      await tester.pumpAndSettle();
      expect(find.text('Delete?'), findsNothing);
    });

    testWidgets('drawer route supports four placements and typed results', (
      tester,
    ) async {
      String? result;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TRButton(
              onPressed: () async {
                result = await showTRDrawer<String>(
                  context: context,
                  placement: TRDrawerPlacement.end,
                  builder: (context) => TRDrawer(
                    placement: TRDrawerPlacement.end,
                    content: TRButton(
                      onPressed: () => Navigator.pop(context, 'done'),
                      child: const Text('Done'),
                    ),
                  ),
                );
              },
              child: const Text('Open drawer'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open drawer'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(result, 'done');
    });

    testWidgets(
      'bottom drawer fits content and only scrolls when the viewport is short',
      (tester) async {
        Future<Size> pumpDrawer(
          Size viewport, {
          double contentHeight = 120,
        }) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = viewport;
          await tester.pumpWidget(
            _app(
              Align(
                alignment: Alignment.bottomCenter,
                child: TRDrawer(
                  title: const Text('Deploy settings'),
                  description: const Text('Review the target.'),
                  actions: const Text('Deploy'),
                  content: SizedBox(
                    key: const ValueKey('drawer-content'),
                    height: contentHeight,
                    child: const Text('Channel: Stable'),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          return tester.getSize(find.byType(TRDrawer));
        }

        addTearDown(tester.view.reset);

        final medium = await pumpDrawer(const Size(600, 400));
        final tall = await pumpDrawer(const Size(600, 600));
        expect(tall.height, medium.height);
        expect(tall.height, lessThan(500));

        final short = await pumpDrawer(
          const Size(600, 260),
          contentHeight: 600,
        );
        expect(short.height, 260);
        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        expect(scrollable.position.maxScrollExtent, greaterThan(0));
      },
    );

    testWidgets('drawer preserves explicit snaps and side sizing', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(800, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      int? snappedIndex;

      await tester.pumpWidget(
        _app(
          Align(
            alignment: Alignment.bottomCenter,
            child: TRDrawer(
              snapPoints: const <double>[0.5, 1],
              onSnapChanged: (index) => snappedIndex = index,
              content: const Text('Snapped content'),
            ),
          ),
        ),
      );
      expect(tester.getSize(find.byType(TRDrawer)), const Size(800, 300));
      await tester.drag(
        find.byKey(const ValueKey('tr-drawer-drag-handle')),
        const Offset(0, -250),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(TRDrawer)), const Size(800, 600));
      expect(snappedIndex, 1);

      await tester.pumpWidget(
        _app(
          Align(
            alignment: Alignment.centerLeft,
            child: TRDrawer(
              placement: TRDrawerPlacement.start,
              content: const Text('Side content'),
            ),
          ),
        ),
      );
      final sideSize = tester.getSize(find.byType(TRDrawer));
      expect(sideSize.height, 600);
      expect(sideSize.width, lessThan(800));
    });

    testWidgets('content-sized drawer keeps actions above the keyboard', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 500);
      tester.view.viewInsets = const FakeViewPadding(bottom: 160);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        _app(
          Align(
            alignment: Alignment.bottomCenter,
            child: TRDrawer(
              title: const Text('Edit deployment'),
              actions: const Text('Save'),
              content: SizedBox(
                height: 600,
                child: const Text('Long settings form'),
              ),
            ),
          ),
        ),
      );

      expect(
        tester.getBottomRight(find.text('Save')).dy,
        lessThanOrEqualTo(340),
      );
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.maxScrollExtent, greaterThan(0));
    });

    testWidgets(
      'notification queue caps, updates, and dismisses notifications',
      (tester) async {
        final controller = TRNotificationController(maxVisible: 2);
        await tester.pumpWidget(
          _app(
            TRNotificationRegion(
              controller: controller,
              child: const Text('Page'),
            ),
          ),
        );
        controller.show(const TRNotificationData(title: Text('One')));
        final handle = controller.show(
          const TRNotificationData(title: Text('Two')),
        );
        controller.show(const TRNotificationData(title: Text('Three')));
        // A dropped card stays mounted until its exit finishes, so settling is
        // what separates "evicted" from "still leaving".
        await tester.pumpAndSettle();
        expect(find.text('One'), findsNothing);
        expect(find.text('Three'), findsOneWidget);
        handle.update(const TRNotificationData(title: Text('Updated')));
        await tester.pumpAndSettle();
        expect(find.text('Updated'), findsOneWidget);
        controller.dismissAll();
        await tester.pumpAndSettle();
        expect(find.text('Updated'), findsNothing);
        // Disposed here rather than through addTearDown: the binding checks for
        // pending timers before tear-down callbacks run.
        controller.dispose();
      },
    );

    testWidgets('context menu, menubar, toolbar, and scroll area compose', (
      tester,
    ) async {
      final contextMenuController = MenuController();
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              TRContextMenu(
                controller: contextMenuController,
                menuChildren: [
                  TRMenuItem(
                    onPressed: () {},
                    child: const Text('Context action'),
                  ),
                ],
                child: const SizedBox(
                  width: 100,
                  height: 40,
                  child: Text('Target'),
                ),
              ),
              TRMenubar(
                menus: [
                  TRMenubarMenu(
                    trigger: const Text('File'),
                    menuChildren: [
                      TRMenuItem(onPressed: () {}, child: const Text('New')),
                    ],
                  ),
                ],
              ),
              TRToolbar(
                children: [
                  TRToolbarButton(onPressed: () {}, child: const Text('Save')),
                ],
              ),
              const SizedBox(
                height: 60,
                child: TRScrollArea(child: Text('Scrollable content')),
              ),
            ],
          ),
        ),
      );
      await tester.tapAt(
        tester.getCenter(find.text('Target')),
        buttons: kSecondaryMouseButton,
      );
      await tester.pumpAndSettle();
      expect(find.text('Context action'), findsOneWidget);
      contextMenuController.close();
      await tester.pumpAndSettle();
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      expect(find.text('New'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      expect(find.text('Scrollable content'), findsOneWidget);
    });

    testWidgets('menubar has no outer border and keeps compact geometry', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRMenubar(
            menus: [
              TRMenubarMenu(
                trigger: const Text('File'),
                menuChildren: [
                  TRMenuItem(onPressed: () {}, child: const Text('New')),
                ],
              ),
            ],
          ),
        ),
      );

      final menuBar = tester.widget<MenuBar>(find.byType(MenuBar));
      final shape =
          menuBar.style?.shape?.resolve({})! as RoundedRectangleBorder;
      expect(shape.side.style, BorderStyle.none);
      expect(
        tester.getSize(find.byType(MenuBar)).height,
        TRGeneratedControlMetrics.mdHeight + TRGeneratedSpacing.xs * 2,
      );
    });

    testWidgets('menubar popup rows inherit comfortable density', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRUiDensityScope(
            density: TRUiDensity.comfortable,
            child: TRMenubar(
              uiSize: TRUiSize.md,
              menus: [
                TRMenubarMenu(
                  trigger: const Text('File'),
                  menuChildren: [
                    TRMenuItem(onPressed: () {}, child: const Text('New')),
                  ],
                ),
              ],
            ),
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(SubmenuButton)).height,
        TRControlMetrics.heightOf(TRUiSize.md),
      );
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();
      final item = find.widgetWithText(MenuItemButton, 'New');
      expect(
        tester.getSize(item).height,
        TRControlMetrics.heightOf(TRUiSize.xl),
      );
      expect(
        tester
            .widget<MenuItemButton>(item)
            .style
            ?.textStyle
            ?.resolve({})
            ?.fontSize,
        TRControlMetrics.fontSizeOf(TRUiSize.xl),
      );
    });

    testWidgets('menubar trigger keeps no focus ring, even while its menu is '
        'open', (tester) async {
      await tester.pumpWidget(
        _app(
          TRMenubar(
            menus: [
              TRMenubarMenu(
                trigger: const Text('File'),
                menuChildren: [
                  TRMenuItem(onPressed: () {}, child: const Text('New')),
                ],
              ),
            ],
          ),
        ),
      );

      final side = tester
          .widget<SubmenuButton>(find.byType(SubmenuButton))
          .style!
          .side!;
      final resting = side.resolve(<WidgetState>{})!;
      expect(resting.color, Colors.transparent);
      expect(resting.width, TRGeneratedBorders.defaultWidth);

      // The trigger holds WidgetState.focused while its menu is open, so a ring
      // keyed on focus would paint on the open trigger; the web keeps it bare
      // because focus lives in the popup.
      final focused = side.resolve(<WidgetState>{WidgetState.focused})!;
      expect(focused.color, Colors.transparent);
      expect(focused.width, TRGeneratedBorders.defaultWidth);
    });

    testWidgets('menubar sizes the bar and its triggers to its uiSize', (
      tester,
    ) async {
      for (final size in TRUiSize.values) {
        await tester.pumpWidget(
          _app(
            TRMenubar(
              uiSize: size,
              menus: [
                TRMenubarMenu(
                  trigger: const Text('File'),
                  menuChildren: [
                    TRMenuItem(onPressed: () {}, child: const Text('New')),
                  ],
                ),
              ],
            ),
          ),
        );

        expect(
          tester.getSize(find.byType(MenuBar)).height,
          TRControlMetrics.heightOf(size) + TRGeneratedSpacing.xs * 2,
        );
        expect(
          tester.getSize(find.byType(SubmenuButton)).height,
          TRControlMetrics.heightOf(size),
        );
      }
    });

    testWidgets('menubar menu overrides the size the bar resolves', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRMenubar(
            uiSize: TRUiSize.lg,
            menus: [
              TRMenubarMenu(
                uiSize: TRUiSize.md,
                trigger: const Text('File'),
                menuChildren: [
                  TRMenuItem(onPressed: () {}, child: const Text('New')),
                ],
              ),
            ],
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(SubmenuButton)).height,
        TRControlMetrics.heightOf(TRUiSize.md),
      );
    });

    testWidgets('menubar menu panel adds no chrome around its layer', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRMenubar(
            menus: [
              TRMenubarMenu(
                trigger: const Text('File'),
                menuChildren: [
                  TRMenuItem(onPressed: () {}, child: const Text('New')),
                ],
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();

      final layer = find.byType(TRLayerBoundary);
      final panel = find
          .ancestor(of: layer, matching: find.byType(Material))
          .first;
      expect(tester.getRect(panel), tester.getRect(layer));
      expect(tester.widget<Material>(panel).color, Colors.transparent);
      expect(tester.widget<Material>(panel).elevation, 0);
    });

    testWidgets('menubar menu panel opens below the bar without covering it', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          TRMenubar(
            menus: [
              TRMenubarMenu(
                trigger: const Text('File'),
                menuChildren: [
                  TRMenuItem(onPressed: () {}, child: const Text('New')),
                ],
              ),
              TRMenubarMenu(
                trigger: const Text('View'),
                menuChildren: [
                  TRMenuItem(onPressed: () {}, child: const Text('Zoom')),
                ],
              ),
            ],
          ),
        ),
      );
      final bar = tester.getRect(find.byType(MenuBar));
      final trigger = tester.getRect(
        find.widgetWithText(SubmenuButton, 'File'),
      );
      await tester.tap(find.text('File'));
      await tester.pumpAndSettle();

      final panel = tester.getRect(find.byType(TRLayerBoundary));
      expect(panel.top, bar.bottom);
      expect(panel.left, trigger.left);
      expect(tester.getRect(find.text('View')).overlaps(panel), isFalse);
    });

    testWidgets('menubar opens three nested layers', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final deployFocus = FocusNode();
      final regionFocus = FocusNode();
      final asiaPacificFocus = FocusNode();
      final seoulFocus = FocusNode();
      addTearDown(deployFocus.dispose);
      addTearDown(regionFocus.dispose);
      addTearDown(asiaPacificFocus.dispose);
      addTearDown(seoulFocus.dispose);
      await tester.pumpWidget(
        _app(
          TRMenubar(
            semanticLabel: 'Deployment menu',
            menus: [
              TRMenubarMenu(
                focusNode: deployFocus,
                trigger: const Text('Deploy'),
                menuChildren: [
                  TRMenuSubmenu(
                    focusNode: regionFocus,
                    menuChildren: [
                      TRMenuSubmenu(
                        focusNode: asiaPacificFocus,
                        menuChildren: [
                          TRMenuItem(
                            focusNode: seoulFocus,
                            onPressed: () {},
                            child: const Text('Seoul'),
                          ),
                        ],
                        child: const Text('Asia Pacific'),
                      ),
                    ],
                    child: const Text('Region'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      await tester.tap(find.text('Deploy'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Region'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Asia Pacific'));
      await tester.pumpAndSettle();
      expect(find.text('Seoul'), findsOneWidget);
      seoulFocus.requestFocus();
      await tester.pump();
      expect(seoulFocus.hasFocus, isTrue);
      expect(find.byType(TRLayerBoundary), findsNWidgets(3));
      final regionLayer = tester.getRect(
        find
            .ancestor(
              of: find.text('Region'),
              matching: find.byType(TRLayerBoundary),
            )
            .first,
      );
      final asiaPacificLayer = tester.getRect(
        find
            .ancestor(
              of: find.text('Asia Pacific'),
              matching: find.byType(TRLayerBoundary),
            )
            .first,
      );
      final seoulLayer = tester.getRect(
        find
            .ancestor(
              of: find.text('Seoul'),
              matching: find.byType(TRLayerBoundary),
            )
            .first,
      );
      expect(
        asiaPacificLayer.left,
        closeTo(
          regionLayer.right -
              TRGeneratedSpacing.xs -
              TRGeneratedBorders.defaultWidth,
          0.01,
        ),
      );
      expect(
        seoulLayer.left,
        closeTo(
          asiaPacificLayer.right -
              TRGeneratedSpacing.xs -
              TRGeneratedBorders.defaultWidth,
          0.01,
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Seoul'), findsNothing);
      expect(find.text('Asia Pacific'), findsNothing);
    });
  });
}

Widget _app(Widget child, {Locale locale = const Locale('en')}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: locale,
  supportedLocales: [locale],
  theme: TinyrackTheme.light(),
  home: Scaffold(body: Center(child: child)),
);

TinyrackThemeData get _colors =>
    TinyrackTheme.light().extension<TinyrackThemeData>()!;
