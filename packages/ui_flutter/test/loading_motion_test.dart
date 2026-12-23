import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/src/internal/motion_boundary.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Widget _app({bool enabled = true, bool reduced = false, bool extra = false}) =>
    MaterialApp(
      theme: TinyrackTheme.light(),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: TickerMode(
          enabled: enabled,
          child: Column(
            children: [
              const TRSpinner(),
              if (extra) ...[
                const TRProgress(),
                const TRSkeleton(),
                const TRChatStatusRow(
                  label: 'Working',
                  status: TRChatToolStatus.running,
                ),
              ],
            ],
          ),
        ),
      ),
    );

List<double> phases(WidgetTester t) => t
    .renderObjectList<RenderTRMotionBoundary>(find.byType(TRMotionBoundary))
    .map((r) => r.progress)
    .toList();
void main() {
  testWidgets(
    'staggered loading indicators share one phase and do not request every vsync',
    (t) async {
      await t.pumpWidget(_app());
      await t.pump(const Duration(milliseconds: 100));
      await t.pumpWidget(_app(extra: true));
      // Allow the status row’s entrance transition to finish.
      await t.pump(const Duration(seconds: 1));
      await t.pump();
      final p = phases(t);
      expect(p.length, greaterThanOrEqualTo(4));
      expect(p.first, greaterThan(0));
      expect(p.toSet(), hasLength(1));
      await t.pump(const Duration(milliseconds: 8));
      expect(phases(t), p);
      expect(t.binding.transientCallbackCount, 0);
      await t.pump(const Duration(milliseconds: 40));
      expect(phases(t).first, isNot(p.first));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    },
  );
  testWidgets(
    'hidden, muted and reduced motion stop scheduling; inactive ticks more slowly',
    (t) async {
      final b = t.binding;
      b.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpWidget(_app());
      await t.pump(const Duration(milliseconds: 40));
      b.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      final p = phases(t);
      await t.pump(const Duration(milliseconds: 60));
      expect(phases(t), p);
      await t.pump(const Duration(milliseconds: 50));
      expect(phases(t), isNot(p));
      b.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      final h = phases(t);
      await t.pump(const Duration(milliseconds: 300));
      expect(phases(t), h);
      b.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      b.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pump(const Duration(milliseconds: 40));
      expect(phases(t), isNot(h));
      for (final app in [_app(enabled: false), _app(reduced: true)]) {
        await t.pumpWidget(app);
        await t.pump(const Duration(milliseconds: 100));
        expect(phases(t), [0.0]);
      }
    },
  );
}
