import 'package:flutter/widgets.dart';

/// Header slots inherit the neutral command treatment without replacing
/// controllers, callbacks, loading state, or application-specific builders.
class HeaderControls extends InheritedWidget {
  const HeaderControls({required super.child, super.key}) : _active = true;

  /// A layer opened from a header is its own surface with its own hierarchy.
  const HeaderControls.reset({required super.child, super.key})
    : _active = false;
  final bool _active;
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HeaderControls>()?._active ??
      false;
  @override
  bool updateShouldNotify(HeaderControls oldWidget) =>
      _active != oldWidget._active;
}
