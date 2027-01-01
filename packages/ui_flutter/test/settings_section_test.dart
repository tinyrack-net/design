import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

void main() {
  for (final direction in TextDirection.values) {
    for (final density in TRUiDensity.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          'settings labels share the card edge $direction $density $scale',
          (t) async {
            const labels = [
              '메시지 대기열',
              'Account connections · unofficial',
              'プロバイダー',
            ];
            Future<void> show(bool loading) async {
              await t.pumpWidget(
                MaterialApp(
                  theme: density == TRUiDensity.standard
                      ? TinyrackTheme.light()
                      : TinyrackTheme.dark(),
                  home: Scaffold(
                    body: Directionality(
                      textDirection: direction,
                      child: MediaQuery(
                        data: MediaQueryData(
                          textScaler: TextScaler.linear(scale),
                        ),
                        child: TRUiDensityScope(
                          density: density,
                          child: SingleChildScrollView(
                            child: SizedBox(
                              width: 320,
                              child: TRFlowColumn.pageGroups(
                                children: [
                                  for (final label in labels)
                                    TRSettingsSection(
                                      title: label,
                                      trailing: label == labels.last
                                          ? TRIconButton(
                                              label: 'Add',
                                              icon: const Icon(Icons.add),
                                              onPressed: () {},
                                            )
                                          : null,
                                      child: TRSettingsForm(
                                        children: [
                                          if (loading)
                                            const TRDisclosureRow.placeholder(
                                              label: Text('Name'),
                                            )
                                          else
                                            TRNavigationRow(
                                              label: const Text('Name'),
                                              leading: label == labels.first
                                                  ? null
                                                  : const Icon(Icons.person),
                                              onPressed: () {},
                                            ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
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

            List<Rect> check() {
              final results = <Rect>[];
              Rect? previous;
              for (final (i, label) in labels.indexed) {
                final caption = find.text(label);
                final rect = t.getRect(caption);
                final card = t.getRect(find.byType(TRSettingsForm).at(i));
                final section = t.getRect(find.byType(TRSettingsSection).at(i));
                final style = t.widget<Text>(caption).style!;
                final mobile = density == TRUiDensity.comfortable;
                expect(style.fontSize, mobile ? 14 : 13);
                expect(style.fontWeight, FontWeight.w600);
                expect(style.color, t.element(caption).tinyrackTheme.textMuted);
                expect(t.getSemantics(caption), isSemantics(isHeader: true));
                expect(
                  direction == TextDirection.ltr ? rect.left : rect.right,
                  direction == TextDirection.ltr ? card.left : card.right,
                );
                if (i == 0 && scale == 1) expect(rect.height, mobile ? 20 : 18);
                if (i == 2) {
                  final button = t.getRect(find.byType(TRIconButton));
                  expect(
                    card.top -
                        (button.bottom > rect.bottom
                            ? button.bottom
                            : rect.bottom),
                    TRSpacing.of(t.element(caption)).sm,
                  );
                } else {
                  expect(
                    card.top - rect.bottom,
                    TRSpacing.of(t.element(caption)).sm,
                  );
                }
                if (previous != null) {
                  expect(
                    section.top - previous.bottom,
                    TRSpacing.of(t.element(caption)).xl,
                  );
                }
                results.addAll([rect, card]);
                previous = card;
              }
              return results;
            }

            await show(true);
            final initial = check();
            await show(false);
            expect(check(), initial);
          },
        );
      }
    }
  }
  testWidgets('lazy heading owns the same single gap after description', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: TinyrackTheme.light(),
        home: Scaffold(
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: const [
              TRSettingsSection.heading(
                title: 'Title',
                description: 'Description',
              ),
              TRSettingsGroup(
                children: [TRNavigationRow.staticContent(label: Text('Name'))],
              ),
            ],
          ),
        ),
      ),
    );
    final card = t.getRect(find.byType(TRSettingsGroup));
    expect(card.top - t.getRect(find.text('Description')).bottom, 8);
    expect(t.getRect(find.text('Title')).left, card.left);
  });
}
