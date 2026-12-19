import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tinyrack_ui/tinyrack_ui.dart';

Future<void> _systemBack(WidgetTester tester) async {
  final messenger = tester.binding.defaultBinaryMessenger;
  Future<void> send(String method, [Object? args]) =>
      messenger.handlePlatformMessage(
        'flutter/backgesture',
        const StandardMethodCodec().encodeMethodCall(MethodCall(method, args)),
        (_) {},
      );
  await send('startBackGesture', <String, dynamic>{
    'touchOffset': <double>[5.0, 300.0],
    'progress': 0.0,
    'swipeEdge': 0,
  });
  await tester.pump();
  await send('updateBackGestureProgress', <String, dynamic>{
    'x': 100.0,
    'y': 300.0,
    'progress': 0.35,
    'swipeEdge': 0,
  });
  await tester.pump();
  await send('commitBackGesture');
  await tester.pumpAndSettle();
}

/// A settings-style layout: the app's root navigator hosts a nested
/// navigator whose second page is open.
Widget _app(GlobalKey<NavigatorState> nested, ValueChanged<bool> report) =>
    MaterialApp(
      theme: TinyrackTheme.light(),
      // Injected gestures bypass Android's decision to deliver Back. Observe
      // that decision separately, including after a root modal is dismissed.
      onNavigationNotification: (notification) {
        report(notification.canHandlePop);
        return true;
      },
      home: NavigatorPopHandler<void>(
        onPopWithResult: (_) => nested.currentState!.maybePop(),
        child: Navigator(
          key: nested,
          onGenerateRoute: (settings) => MaterialPageRoute<void>(
            settings: settings,
            builder: (context) => Scaffold(
              body: Center(
                child: Text(settings.name == '/' ? 'list' : 'detail'),
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets(
    'a system back gesture closes a sheet over a nested page, not the page',
    (tester) async {
      final nested = GlobalKey<NavigatorState>();
      bool? handlesBack;
      await tester.pumpWidget(_app(nested, (value) => handlesBack = value));
      nested.currentState!.pushNamed('/detail');
      await tester.pumpAndSettle();
      expect(find.text('detail'), findsOneWidget);

      showTRDrawer<void>(
        context: nested.currentContext!,
        builder: (_) => const TRDrawer(content: Text('sheet')),
      );
      await tester.pumpAndSettle();
      expect(find.text('sheet'), findsOneWidget);

      await _systemBack(tester);
      expect(find.text('sheet'), findsNothing);
      expect(find.text('detail'), findsOneWidget);

      expect(handlesBack, isTrue);
      // With nothing above it, the page goes back as usual.
      await _systemBack(tester);
      expect(find.text('detail'), findsNothing);
      expect(find.text('list'), findsOneWidget);
      expect(handlesBack, isFalse);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'a dialog over a nested page is closed by Back as well',
    (tester) async {
      final nested = GlobalKey<NavigatorState>();
      bool? handlesBack;
      await tester.pumpWidget(_app(nested, (value) => handlesBack = value));
      nested.currentState!.pushNamed('/detail');
      await tester.pumpAndSettle();
      showTRDialog<void>(
        context: nested.currentContext!,
        builder: (_) => const TRDialog(content: Text('dialog')),
      );
      await tester.pumpAndSettle();

      await _systemBack(tester);
      expect(find.text('dialog'), findsNothing);
      expect(handlesBack, isTrue);
      expect(find.text('detail'), findsOneWidget);
    },
    variant: const TargetPlatformVariant(<TargetPlatform>{
      TargetPlatform.android,
    }),
  );
}
