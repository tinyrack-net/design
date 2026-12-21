import 'package:material_ui/material_ui.dart';

/// Composer triggers share the send button silhouette. Popup surfaces and
/// controls outside the action row keep their own shape and state colors.
class ComposerControls extends InheritedWidget {
  const ComposerControls({required super.child, super.key});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ComposerControls>() != null;

  @override
  bool updateShouldNotify(ComposerControls oldWidget) => false;
}
