import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

import 'support/geometry.dart';

const key = '{{vault.id}}';
const source = 'a${key}b';
void main() {
  late TextEditingController c;
  late List<String> changes;
  late List<TextRange> taps;
  setUp(() {
    c = TextEditingController(text: source);
    changes = [];
    taps = [];
  });
  tearDown(() => c.dispose());
  final input = find.byType(EditableText);
  Future<void> show(
    WidgetTester t, {
    String? error,
    bool enabled = true,
    TextDirection direction = TextDirection.ltr,
    double scale = 1,
    TRUiSize? size,
    bool row = false,
  }) async {
    final field = TRTemplateField(
      controller: c,
      label: 'Template',
      tokens: const {key: 'Account', '{{vault': 'Prefix'},
      secretTokens: const {key},
      enabled: enabled,
      errorText: error,
      onChanged: changes.add,
      onTokenTap: (token, range) {
        expect(token, key);
        taps.add(range);
      },
      trailingAction: TRFieldAction(
        icon: Icons.add,
        label: 'Insert',
        onPressed: () {},
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        theme: direction == TextDirection.ltr
            ? TinyrackTheme.light()
            : TinyrackTheme.dark(),
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Directionality(
              textDirection: direction,
              child: TRUiDensityScope(
                controlSize: size ?? TRUiSize.values.first,
                child: row
                    ? TRSettingsForm(children: [field])
                    : TRFlowColumn.fields(
                        children: [
                          field,
                          const TRTextField(label: 'Next'),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('lexer consumes escapes and unknown identifiers as plain text', (
    t,
  ) async {
    c.text = r'$$MODEL_ID $MODEL_IDsuffix $MODEL_ID';
    await t.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: TRTemplateField(
            controller: c,
            label: 'Field',
            tokens: const {r'$MODEL_ID': 'Model'},
            tokenPattern: RegExp(r'\$\$|\$\w+'),
            onChanged: changes.add,
          ),
        ),
      ),
    );
    expect(find.text('Model'), findsOneWidget);
  });
  testWidgets(
    'reference tap, keyboard activation, disabled and settings row semantics',
    (t) async {
      await show(t, row: true);
      expect(t.getSemantics(input).label, contains('Template'));
      expect(find.bySemanticsLabel('Account'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      await t.tap(find.text('Account'));
      await t.pumpAndSettle();
      expect(taps, [const TextRange(start: 1, end: 13)]);
      await t.showKeyboard(input);
      c.selection = const TextSelection.collapsed(offset: 1);
      await t.sendKeyEvent(LogicalKeyboardKey.f2);
      expect(taps, hasLength(2));
      await show(t, row: true, enabled: false);
      await t.tap(find.text('Account'), warnIfMissed: false);
      expect(taps, hasLength(2));
    },
  );
  testWidgets('arrow navigation and bidirectional deletion are atomic', (
    t,
  ) async {
    await show(t, row: true);
    await t.showKeyboard(input);
    c.selection = const TextSelection.collapsed(offset: 1);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    expect(c.selection.extentOffset, 13);
    await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    expect(c.selection.extentOffset, 1);
    await t.sendKeyEvent(LogicalKeyboardKey.delete);
    expect(c.text, 'ab');
    c.value = const TextEditingValue(
      text: source,
      selection: TextSelection.collapsed(offset: 13),
    );
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.backspace);
    expect(changes, ['ab', 'ab']);
    expect(c.selection.extentOffset, 1);
  });
  testWidgets('selection, cut and paste preserve original expressions', (
    t,
  ) async {
    String? clipboard;
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = call.arguments['text'] as String;
      }
      if (call.method == 'Clipboard.getData') return {'text': clipboard};
      return null;
    });
    await show(t, row: true);
    await t.showKeyboard(input);
    c.selection = const TextSelection(baseOffset: 7, extentOffset: 2);
    expect(c.selection.textInside(c.text), key);
    final state = t.state<EditableTextState>(input);
    state.cutSelection(SelectionChangedCause.toolbar);
    await t.pump();
    expect(clipboard, key);
    expect(c.text, 'ab');
    await state.pasteText(SelectionChangedCause.toolbar);
    await t.pump();
    expect(c.text, source);
    expect(changes, ['ab', source]);
  });
  testWidgets(
    'active composition stays literal and commits without losing text',
    (t) async {
      await show(t, row: true);
      await t.showKeyboard(input);
      const value = TextEditingValue(
        text: '한$key',
        selection: TextSelection.collapsed(offset: 13),
        composing: TextRange(start: 1, end: 13),
      );
      t.testTextInput.updateEditingValue(value);
      await t.pump();
      expect(c.value, value);
      expect(find.text('Account'), findsNothing);
      t.testTextInput.updateEditingValue(
        value.copyWith(composing: TextRange.empty),
      );
      await t.pump();
      expect(find.text('Account'), findsOneWidget);
      expect(c.text, value.text);
    },
  );
  for (final direction in TextDirection.values) {
    for (final size in TRUiSize.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          'feedback keeps neighboring rails $direction $size $scale',
          (t) async {
            Future<void> render([String? error]) => show(
              t,
              direction: direction,
              size: size,
              scale: scale,
              error: error,
            );
            await render();
            final action = t.getRect(find.byType(TRIconButton));
            final editor = t.getRect(input.first);
            final next = t.getRect(input.last);
            expectVerticallyCentered(action, editor);
            expectVerticallyCentered(
              editor,
              t.getRect(find.text('Account')),
              tolerance: 1,
            );
            if (direction == TextDirection.ltr) {
              expect(editor.left, next.left);
            } else {
              expect(editor.right, next.right);
            }
            expectNoSurfaceOverlap([editor, next]);
            await t.showKeyboard(input.first);
            await render('Invalid');
            expect(t.getRect(input.first), editor);
            expect(t.getRect(input.last), next);
            expect(t.getRect(find.byType(TRIconButton)), action);
          },
        );
      }
    }
  }
}
