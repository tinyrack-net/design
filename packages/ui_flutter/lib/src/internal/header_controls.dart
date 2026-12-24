import 'package:flutter/widgets.dart';

/// Header slots inherit the neutral command treatment without replacing
/// controllers, callbacks, loading state, or application-specific builders.
class HeaderControls extends InheritedWidget {
  const HeaderControls({required super.child, super.key});
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HeaderControls>() != null;
  @override
  bool updateShouldNotify(HeaderControls oldWidget) => false;
}
