import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

/// A settings-style list/detail flow composed the way the README documents:
/// the layout is state-free and the history lives in a Navigator's pages.
///
/// Compact: the list is the root page and a category is pushed over it.
/// Medium and wider: the list is the navigation pane and the content
/// Navigator shows the selected category (or a placeholder).
class _Flow extends StatefulWidget {
  const _Flow({required this.navigatorKey});

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  State<_Flow> createState() => _FlowState();
}

class _FlowState extends State<_Flow> {
  final _history = <String>[];

  void open(String category) => setState(() {
    _history
      ..clear()
      ..add(category);
  });

  Widget _list() => TRNavigationPane(
    children: [
      for (final c in const ['general', 'devices'])
        TRNavigationRow(
          label: Text('row:$c'),
          selected: _history.lastOrNull == c,
          onPressed: () => open(c),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) => TRAdaptiveNavigationLayout(
    navigationPane: _list(),
    contentPane: Builder(
      builder: (context) {
        final compact =
            TRAdaptiveLayoutScope.of(context).widthClass ==
            TRAdaptiveWidthClass.compact;
        // A nested Navigator only receives system Back through
        // NavigatorPopHandler; the root route would otherwise take it.
        return NavigatorPopHandler(
          onPopWithResult: (_) => widget.navigatorKey.currentState?.maybePop(),
          child: Navigator(
            key: widget.navigatorKey,
            pages: [
              MaterialPage<void>(
                key: const ValueKey('root'),
                child: compact ? _list() : const Text('placeholder'),
              ),
              for (final c in _history)
                MaterialPage<void>(key: ValueKey(c), child: _Detail(c)),
            ],
            onDidRemovePage: (page) => setState(
              () => _history.remove((page.key! as ValueKey<String>).value),
            ),
          ),
        );
      },
    ),
  );
}

class _Detail extends StatefulWidget {
  const _Detail(this.category);

  final String category;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  var count = 0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text('detail:${widget.category}'),
      TRButton(
        onPressed: () => setState(() => count++),
        child: Text('count:$count'),
      ),
    ],
  );
}

Future<GlobalKey<NavigatorState>> _pump(
  WidgetTester tester, {
  required double width,
  TargetPlatform platform = TargetPlatform.linux,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 700);
  addTearDown(tester.view.reset);
  final key = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    MaterialApp(
      theme: TinyrackTheme.light().copyWith(platform: platform),
      home: Scaffold(body: _Flow(navigatorKey: key)),
    ),
  );
  await tester.pumpAndSettle();
  return key;
}

void main() {
  testWidgets('compact pushes a detail over the list with motion and pops '
      'back to the list', (tester) async {
    final navigator = await _pump(tester, width: 390);
    expect(find.text('row:general'), findsOneWidget);
    expect(find.text('placeholder'), findsNothing);

    await tester.tap(find.text('row:devices'));
    await tester.pump();
    await tester.pump(TRMotion.slow ~/ 2);
    // Mid-transition both pages are laid out: the push animates.
    expect(find.text('detail:devices'), findsOneWidget);
    expect(find.text('row:general', skipOffstage: false), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('row:general'), findsNothing);

    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(TRMotion.slow ~/ 2);
    expect(find.text('detail:devices'), findsOneWidget);
    expect(find.text('row:general'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('detail:devices'), findsNothing);
    expect(find.text('row:general'), findsOneWidget);
  });

  testWidgets('wide layouts keep the list beside the selected detail', (
    tester,
  ) async {
    await _pump(tester, width: 1280);
    expect(find.text('row:general'), findsOneWidget);
    expect(find.text('placeholder'), findsOneWidget);

    await tester.tap(find.text('row:general'));
    await tester.pumpAndSettle();
    expect(find.text('detail:general'), findsOneWidget);
    expect(find.text('row:devices'), findsOneWidget);

    await tester.tap(find.text('row:devices'));
    await tester.pumpAndSettle();
    expect(find.text('detail:devices'), findsOneWidget);
    expect(find.text('detail:general'), findsNothing);
  });

  testWidgets('a detail keeps its state across breakpoint round trips', (
    tester,
  ) async {
    await _pump(tester, width: 390);
    await tester.tap(find.text('row:devices'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('count:0'));
    await tester.pump();

    tester.view.physicalSize = const Size(1280, 700);
    await tester.pumpAndSettle();
    expect(find.text('count:1'), findsOneWidget);
    expect(find.text('row:general'), findsOneWidget);

    tester.view.physicalSize = const Size(390, 700);
    await tester.pumpAndSettle();
    expect(find.text('count:1'), findsOneWidget);
    expect(find.text('row:general'), findsNothing);
  });

  testWidgets('Android system Back pops the compact detail', (tester) async {
    await _pump(tester, width: 390, platform: TargetPlatform.android);
    await tester.tap(find.text('row:devices'));
    await tester.pumpAndSettle();
    expect(find.text('detail:devices'), findsOneWidget);

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(handled, isTrue);
    expect(find.text('detail:devices'), findsNothing);
    expect(find.text('row:devices'), findsOneWidget);
  });
}
