import 'package:material_ui/material_ui.dart';

/// Inherited only by controls in a mixed settings row, never by popups.
abstract interface class SettingsFullRow {}

abstract interface class SettingsChoice implements SettingsFullRow {}

class SettingsFieldScope extends InheritedWidget {
  const SettingsFieldScope({
    required this.select,
    required super.child,
    super.key,
  });
  final bool select;
  static bool selectOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SettingsFieldScope>()
          ?.select ??
      false;
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsFieldScope>() != null;
  @override
  bool updateShouldNotify(SettingsFieldScope oldWidget) =>
      oldWidget.select != select;
}
