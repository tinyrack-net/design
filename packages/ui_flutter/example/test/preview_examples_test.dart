import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'package:tinyrack_ui_example/main.dart' as preview;
import 'package:tinyrack_ui_example/preview_examples.dart';

Widget _preview(String id) => MaterialApp(
  theme: TinyrackTheme.light(),
  home: Scaffold(
    body: Builder(
      builder: (context) =>
          previewExampleScenarios[id]!(context, const Locale('en')),
    ),
  ),
);

void main() {
  testWidgets('size examples show each supported size once', (tester) async {
    await tester.pumpWidget(_preview('button-sizes'));
    expect(
      tester.widgetList<TRButton>(find.byType(TRButton)).map((w) => w.uiSize),
      TRUiSize.values,
    );
    await tester.pumpWidget(_preview('badge-sizes'));
    expect(
      tester.widgetList<TRBadge>(find.byType(TRBadge)).map((w) => w.uiSize),
      TRVisualSize.values,
    );
  });

  testWidgets('playground reserves sm for visuals and accepts xl for both', (
    tester,
  ) async {
    final controller = TextEditingController();
    final otpController = TROtpFieldController();
    addTearDown(controller.dispose);
    addTearDown(otpController.dispose);
    Widget playground(String component, String size) => MaterialApp(
      theme: TinyrackTheme.light(),
      home: Scaffold(
        body: preview.PreviewComponent(
          args: {'uiSize': size},
          component: component,
          locale: 'en',
          measureKey: GlobalKey(),
          partKeys: {},
          textFieldController: controller,
          otpFieldController: otpController,
          onStateChanged: (_) {},
        ),
      ),
    );

    for (final size in TRVisualSize.values) {
      await tester.pumpWidget(playground('badge', size.name));
      expect(tester.widget<TRBadge>(find.byType(TRBadge)).uiSize, size);
      await tester.pumpWidget(playground('button', size.name));
      final button = tester.widget<TRButton>(find.byType(TRButton));
      expect(
        button.uiSize?.visual,
        size == TRVisualSize.sm ? TRVisualSize.md : size,
      );
    }
  });

  testWidgets('viewer frame example keeps the page in place while finding', (
    tester,
  ) async {
    await tester.pumpWidget(_preview('viewer-frame-pdf'));
    await tester.pumpAndSettle();
    final page = tester.getRect(find.text('Page 1'));
    final rail = tester.getRect(find.byType(TRViewerToolbar));
    await tester.tap(find.bySemanticsLabel('Find').last);
    await tester.pumpAndSettle();
    expect(find.byType(TRTextField), findsOneWidget);
    expect(tester.getRect(find.text('Page 1')), page);
    expect(tester.getRect(find.byType(TRViewerToolbar)), rail);
    await tester.tap(find.bySemanticsLabel('Next page'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 12'), findsOneWidget);
    expect(tester.getRect(find.byType(TRViewerToolbar)), rail);
  });

  testWidgets('pane header example renders localized comfortable chrome', (
    tester,
  ) async {
    await tester.pumpWidget(_preview('app-shell-pane-header'));
    await tester.pumpAndSettle();

    expect(find.byType(TRPaneHeader), findsOneWidget);
    expect(find.text('Projects'), findsOneWidget);
    expect(find.text('1 active project'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
    // The floating pane, unlike an inline header, owns the divider.
    expect(find.byType(TRFloatingPane), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(TRPaneHeader),
        matching: find.byType(TRSeparator),
      ),
      findsNothing,
    );
    expect(
      tester.getSize(find.widgetWithText(TRButton, 'Create')).height,
      TRControlMetrics.heightOf(TRUiSize.xl),
    );
  });

  testWidgets('otp field examples build every registered scenario', (
    tester,
  ) async {
    for (final id in const [
      'otp-field-sizes',
      'otp-field-states',
      'otp-field-validation',
      'otp-field-masked',
    ]) {
      await tester.pumpWidget(_preview(id));
      await tester.pumpAndSettle();
      expect(find.byType(TROtpField), findsWidgets, reason: id);
    }
  });

  testWidgets('otp validation example reports a short code on submit', (
    tester,
  ) async {
    await tester.pumpWidget(_preview('otp-field-validation'));
    await tester.enterText(find.byType(TextField), '123');
    await tester.pump();
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(find.text('A six-digit code is required.'), findsOneWidget);
    expect(find.text('Fix the code and try again.'), findsOneWidget);
  });

  testWidgets('otp masked example hides digits and clears on demand', (
    tester,
  ) async {
    await tester.pumpWidget(_preview('otp-field-masked'));
    await tester.pumpAndSettle();
    expect(find.text('•'), findsNWidgets(4));
    expect(find.text('4'), findsNothing);
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(find.text('•'), findsNothing);
  });

  testWidgets('otp field playground echoes the typed value back', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final otpController = TROtpFieldController();
    addTearDown(otpController.dispose);
    Map<String, Object?>? reported;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: preview.PreviewComponent(
            args: const {'length': 4, 'uiSize': 'md', 'value': ''},
            component: 'otp-field',
            locale: 'en',
            measureKey: GlobalKey(),
            partKeys: {},
            textFieldController: controller,
            otpFieldController: otpController,
            onStateChanged: (value) => reported = value,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), '20');
    await tester.pump();
    expect(reported?['args'], {'value': '20'});
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('checkbox group playground reports the next selected values', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final otpController = TROtpFieldController();
    addTearDown(otpController.dispose);
    Map<String, Object?>? reported;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: preview.PreviewComponent(
            args: const {
              'disabled': false,
              'label': 'Rack features',
              'readOnly': false,
              'selectedValues': ['metrics', 'backups'],
            },
            component: 'checkbox-group',
            locale: 'en',
            measureKey: GlobalKey(),
            partKeys: {},
            textFieldController: controller,
            otpFieldController: otpController,
            onStateChanged: (value) => reported = value,
          ),
        ),
      ),
    );

    expect(find.text('Rack features'), findsOneWidget);
    expect(find.text('Metrics'), findsOneWidget);
    await tester.tap(find.byType(TRCheckbox).first);
    await tester.pumpAndSettle();

    expect(reported, {
      'args': {
        'selectedValues': ['backups'],
      },
    });
  });

  testWidgets('checkbox group option example keeps interactive selection', (
    tester,
  ) async {
    await tester.pumpWidget(_preview('checkbox-group-options'));

    expect(find.text('✓'), findsOneWidget);
    await tester.tap(find.byType(TRCheckbox).at(1));
    await tester.pumpAndSettle();

    expect(find.text('✓'), findsNWidgets(2));
  });

  testWidgets('disabled checkbox group example blocks child activation', (
    tester,
  ) async {
    await tester.pumpWidget(_preview('checkbox-group-disabled'));

    final disabledGroup = find.byType(TRCheckboxGroup).last;
    final disabledCheckbox = find
        .descendant(of: disabledGroup, matching: find.byType(TRCheckbox))
        .first;
    expect(find.text('✓'), findsNWidgets(3));

    await tester.tap(disabledCheckbox);
    await tester.pumpAndSettle();

    expect(find.text('✓'), findsNWidgets(3));
  });

  testWidgets('toggle playground reports the next pressed value', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final otpController = TROtpFieldController();
    addTearDown(otpController.dispose);
    Map<String, Object?>? reported;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: preview.PreviewComponent(
            args: const {'disabled': false, 'pressed': false, 'uiSize': 'md'},
            component: 'toggle',
            locale: 'en',
            measureKey: GlobalKey(),
            partKeys: {},
            textFieldController: controller,
            otpFieldController: otpController,
            onStateChanged: (value) => reported = value,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Bold'));
    await tester.pumpAndSettle();

    expect(reported, {
      'pressed': true,
      'args': {'pressed': true},
    });
  });

  testWidgets('toggle group playground reports the next selected values', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final otpController = TROtpFieldController();
    addTearDown(otpController.dispose);
    Map<String, Object?>? reported;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: preview.PreviewComponent(
            args: const {
              'disabled': false,
              'disabledItem': false,
              'loopFocus': true,
              'multiple': false,
              'orientation': 'horizontal',
              'selectedValues': ['start'],
            },
            component: 'toggle-group',
            locale: 'en',
            measureKey: GlobalKey(),
            partKeys: {},
            textFieldController: controller,
            otpFieldController: otpController,
            onStateChanged: (value) => reported = value,
          ),
        ),
      ),
    );

    expect(find.text('Center'), findsOneWidget);
    await tester.tap(find.text('Center'));
    await tester.pumpAndSettle();

    expect(reported, {
      'pressed': true,
      'args': {
        'selectedValues': ['center'],
      },
    });
  });

  testWidgets('toggle group example keeps interactive selection', (
    tester,
  ) async {
    await tester.pumpWidget(_preview('toggle-group-controlled'));

    expect(find.text('Alignment: start'), findsOneWidget);
    await tester.tap(find.text('Center'));
    await tester.pumpAndSettle();

    expect(find.text('Alignment: center'), findsOneWidget);
  });

  testWidgets('toggle example keeps interactive pressed state', (tester) async {
    await tester.pumpWidget(_preview('toggle-controlled'));

    expect(find.text('Bold: off'), findsOneWidget);
    await tester.tap(find.text('Bold'));
    await tester.pumpAndSettle();

    expect(find.text('Bold: on'), findsOneWidget);
  });

  testWidgets('switch playground reports the next checked value', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final otpController = TROtpFieldController();
    addTearDown(otpController.dispose);
    Map<String, Object?>? reported;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: preview.PreviewComponent(
            args: const {
              'checked': false,
              'disabled': false,
              'invalid': false,
              'readOnly': false,
            },
            component: 'switch',
            locale: 'en',
            measureKey: GlobalKey(),
            partKeys: {},
            textFieldController: controller,
            otpFieldController: otpController,
            onStateChanged: (value) => reported = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TRSwitch));
    await tester.pumpAndSettle();

    expect(reported, {
      'pressed': true,
      'args': {'checked': true},
    });
  });

  testWidgets('switch example keeps interactive checked state', (tester) async {
    await tester.pumpWidget(_preview('switch-controlled'));

    expect(find.text('Automatic backups: off'), findsOneWidget);
    await tester.tap(find.byType(TRSwitch));
    await tester.pumpAndSettle();

    expect(find.text('Automatic backups: on'), findsOneWidget);
  });

  testWidgets('switch validation example clears once the setting is on', (
    tester,
  ) async {
    await tester.pumpWidget(_preview('switch-validation'));

    expect(find.text('Turn on monitoring to save this rack.'), findsOneWidget);
    await tester.tap(find.byType(TRSwitch));
    await tester.pumpAndSettle();

    expect(find.text('Turn on monitoring to save this rack.'), findsNothing);
  });

  testWidgets('radio playground reports the next checked value', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final otpController = TROtpFieldController();
    addTearDown(otpController.dispose);
    Map<String, Object?>? reported;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: preview.PreviewComponent(
            args: const {
              'checked': false,
              'disabled': false,
              'readOnly': false,
              'uiSize': 'md',
            },
            component: 'radio',
            locale: 'en',
            measureKey: GlobalKey(),
            partKeys: {},
            textFieldController: controller,
            otpFieldController: otpController,
            onStateChanged: (value) => reported = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TRRadio));
    await tester.pumpAndSettle();

    expect(reported, {
      'pressed': true,
      'args': {'checked': true},
    });
  });

  testWidgets('radio group playground reports the next selected value', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final otpController = TROtpFieldController();
    addTearDown(otpController.dispose);
    Map<String, Object?>? reported;
    await tester.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: preview.PreviewComponent(
            args: const {
              'disabled': false,
              'readOnly': false,
              'selectedValue': 'start',
            },
            component: 'radio-group',
            locale: 'en',
            measureKey: GlobalKey(),
            partKeys: {},
            textFieldController: controller,
            otpFieldController: otpController,
            onStateChanged: (value) => reported = value,
          ),
        ),
      ),
    );

    expect(find.text('End'), findsOneWidget);
    await tester.tap(find.text('End'));
    await tester.pumpAndSettle();

    expect(reported, {
      'pressed': true,
      'args': {'selectedValue': 'end'},
    });
  });

  testWidgets('radio group validation example reports a missing choice', (
    tester,
  ) async {
    await tester.pumpWidget(_preview('radio-group-validation'));

    expect(find.text('Choose a support plan to continue.'), findsNothing);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a support plan to continue.'), findsOneWidget);

    await tester.tap(find.text('Growth'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a support plan to continue.'), findsNothing);
  });

  testWidgets('radio group form example collects the selected value', (
    tester,
  ) async {
    await tester.pumpWidget(_preview('radio-group-form'));

    await tester.tap(find.text('Growth'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Collect form values'));
    await tester.pumpAndSettle();

    expect(find.text('Submitted: growth'), findsOneWidget);
  });
}
