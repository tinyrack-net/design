import 'package:material_ui/material_ui.dart';

/// Inherited only by controls in a mixed settings row, never by popups.
abstract interface class SettingsFullRow {}

abstract interface class SettingsChoice implements SettingsFullRow {}

/// Only the final accessory shares the settings row's logical end inset.
/// Controls align their paint, not just their larger pointer targets.
class SettingsTrailingScope extends InheritedWidget {
  const SettingsTrailingScope({required super.child, super.key});
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsTrailingScope>() !=
      null;
  @override
  bool updateShouldNotify(SettingsTrailingScope oldWidget) => false;
}

class SettingsFieldScope extends InheritedWidget {
  const SettingsFieldScope({
    required this.inset,
    required this.select,
    required super.child,
    super.key,
  });
  final double inset;
  final bool select;
  static double insetOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsFieldScope>()!.inset;
  static bool selectOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SettingsFieldScope>()
          ?.select ??
      false;
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsFieldScope>() != null;
  @override
  bool updateShouldNotify(SettingsFieldScope oldWidget) =>
      oldWidget.select != select || oldWidget.inset != inset;
}
