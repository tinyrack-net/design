import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';
import 'support/geometry.dart';

void main() {
  for (final width in [320.0, 390.0, 1280.0]) {
    testWidgets('header editing and clearing keep actions still at $width', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width, 700);
      addTearDown(t.view.reset);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final phone = width < 600;
      Future<void> show(bool search) async {
        await t.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.light(),
            home: Scaffold(
              body: TRUiDensityScope(
                controlSize: phone ? TRUiSize.xl : TRUiSize.lg,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: TRPaneHeader.standard(
                    title: search
                        ? TRPaneTitle.custom(
                            TRTextField(
                              appearance: TRFieldAppearance.ghost,
                              controller: controller,
                              textInputAction: TextInputAction.search,
                              trailingAction: controller.text.isEmpty
                                  ? null
                                  : TRFieldAction(
                                      label: 'Clear',
                                      icon: Icons.clear,
                                      onPressed: controller.clear,
                                    ),
                            ),
                          )
                        : const TRPaneTitle.text('Files'),
                    leading: TRPaneLeading.icon(
                      label: 'Back',
                      icon: Icons.arrow_back,
                      onPressed: () {},
                    ),
                    trailing: TRPaneTrailing.icons(
                      TRIconButton(
                        label: 'Search',
                        icon: const Icon(Icons.search),
                        onPressed: () {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
      }

      await show(false);
      List<Rect> bounds() => [
        for (final f in [
          find.byType(TRPaneHeader),
          find.byIcon(Icons.arrow_back),
          find.byIcon(Icons.search),
        ])
          t.getRect(f),
      ];
      final initial = bounds();
      final start = t.getTopLeft(find.text('Files')).dx;
      await show(true);
      expect(t.getTopLeft(find.byType(EditableText)).dx, start);
      expect(bounds(), initial);
      controller.text = 'Query';
      await show(true);
      expect(bounds(), initial);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('custom editor and standard actions share the same outer edge', (
    t,
  ) async {
    Rect? anchor;
    for (final custom in [false, true]) {
      await t.pumpWidget(
        MaterialApp(
          theme: TinyrackTheme.light(),
          home: Scaffold(
            body: TRUiDensityScope(
              density: TRUiDensity.comfortable,
              child: SizedBox(
                width: 390,
                child: TRPaneHeader.standard(
                  title: const TRPaneTitle.text('Page'),
                  leading: TRPaneLeading.icon(
                    label: 'Back',
                    icon: Icons.arrow_back,
                    onPressed: () {},
                  ),
                  trailing: custom
                      ? TRPaneTrailing.custom([
                          TRButton(
                            intent: TRIntent.primary,
                            onPressed: () {},
                            child: const Text('Save'),
                          ),
                        ])
                      : null,
                  paneActions: [
                    if (!custom)
                      TRPaneAction(
                        label: 'Save',
                        intent: TRIntent.primary,
                        onPressed: () {},
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      final save = t.getRect(find.widgetWithText(TRButton, 'Save'));
      anchor ??= save;
      expect(save, anchor);
      expect(390 - save.right, t.getRect(find.byType(TRIconButton)).left);
    }
  });
  for (final width in [320.0, 360.0, 390.0, 430.0, 768.0, 1280.0, 1920.0]) {
    for (final theme in [TinyrackTheme.light(), TinyrackTheme.dark()]) {
      testWidgets('one session rail $width ${theme.brightness}', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = Size(width, 700);
        addTearDown(t.view.reset);
        final phone = width < TRPaneHeader.compactWidth;
        for (final scale in [1.0, 1.3, 1.5, 2.0]) {
          for (final (name, save) in [
            ('프로젝트와 에이전트 설정', '저장'),
            ('Edit a long provider connection', 'Save'),
            ('プロバイダーの設定を編集', '保存'),
          ]) {
            List<Rect>? initial;
            for (final busy in [false, true]) {
              await t.pumpWidget(
                MaterialApp(
                  theme: theme,
                  home: Scaffold(
                    body: MediaQuery(
                      data: MediaQueryData(
                        size: Size(width, 700),
                        textScaler: TextScaler.linear(scale),
                      ),
                      child: TRUiDensityScope(
                        density: phone
                            ? TRUiDensity.comfortable
                            : TRUiDensity.standard,
                        controlSize: phone ? TRUiSize.xl : TRUiSize.lg,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: TRPaneHeader.standard(
                            title: TRPaneTitle.text(name),
                            leading: TRPaneLeading.icon(
                              label: 'Back',
                              icon: Icons.arrow_back,
                              onPressed: () {},
                            ),
                            paneActions: [
                              TRPaneAction(
                                label: save,
                                intent: TRIntent.primary,
                                loading: busy,
                                onPressed: () {},
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await t.pump();
              final header = find.byType(TRPaneHeader);
              final frame = t.getRect(header);
              final title = t.getRect(find.text(name));
              final back = t.getRect(find.byType(TRIconButton));
              final command = t.getRect(find.byType(TRButton).last);
              final rects = [frame, title, back, command];
              initial ??= rects;
              expect(rects, initial, reason: '$name $scale');
              expect(t.takeException(), isNull);
              expect(title.width, greaterThan(0));
              expect(title.left, greaterThanOrEqualTo(back.right));
              expect(title.right, lessThanOrEqualTo(command.left));
              expect(command.right, lessThanOrEqualTo(width));
              expect(t.widget<Text>(find.text(name)).maxLines, 1);
              for (final r in [back, title, command]) {
                expectVerticallyCentered(frame, r, tolerance: .5);
              }
              if (phone) {
                expect(back.width, greaterThanOrEqualTo(48));
                expect(command.height, greaterThanOrEqualTo(48));
              }
              expect(find.bySemanticsLabel(save), findsOneWidget);
            }
          }
        }
      });
    }
  }
  for (final direction in TextDirection.values) {
    testWidgets(
      'session surfaces keep a single flat identity over scrolling content $direction',
      (t) async {
        final controller = ScrollController();
        addTearDown(controller.dispose);
        await t.pumpWidget(
          MaterialApp(
            theme: TinyrackTheme.dark(),
            home: Scaffold(
              body: Directionality(
                textDirection: direction,
                child: TRFloatingPane(
                  keepTitle: true,
                  titleSurface: false,
                  scrollController: controller,
                  header: TRPaneHeader.standard(
                    title: const TRPaneTitle.text('Session'),
                    leading: TRPaneLeading.icon(
                      label: 'Back',
                      icon: Icons.arrow_back,
                      onPressed: () {},
                    ),
                    trailing: TRPaneTrailing.icons(
                      TRIconButton(
                        label: 'Find',
                        icon: const Icon(Icons.search),
                        appearance: TRAppearance.ghost,
                        onPressed: () {},
                      ),
                    ),
                  ),
                  body: Builder(
                    builder: (context) => ListView(
                      controller: controller,
                      padding: EdgeInsets.only(
                        top: TRFloatingPane.topInsetOf(context),
                      ),
                      children: const [Text('First'), SizedBox(height: 2400)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final header = find.byType(TRPaneHeader);
        final title = find.text('Session');
        final first = t.getRect(title);
        expect(t.getRect(find.text('First')).top, t.getRect(header).bottom);
        final gradient = find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).gradient is LinearGradient,
        );
        expect(gradient, findsOneWidget);
        expect(
          t.getRect(gradient).bottom,
          greaterThan(t.getRect(header).bottom),
        );
        expect(
          find.descendant(of: header, matching: find.byType(TRSeparator)),
          findsNothing,
        );
        for (final offset in [0.0, 20.0, 500.0, 0.0]) {
          controller.jumpTo(offset);
          await t.pumpAndSettle();
          expect(t.getRect(title), first);
          expectVerticallyCentered(t.getRect(header), first);
          expect(
            find.ancestor(of: title, matching: find.byType(Opacity)),
            findsNothing,
          );
          expect(
            find.byType(BackdropFilter),
            findsNWidgets(offset == 0 ? 0 : 2),
          );
        }
      },
    );
  }
}
