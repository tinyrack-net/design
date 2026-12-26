import 'package:material_ui/material_ui.dart';

import '../generated/tokens.g.dart';
import '../theme.dart';
import '../types.dart';
import 'floating.dart';

/// The fill and border a field paints for one interaction state.
@immutable
class TRFieldChrome {
  const TRFieldChrome({
    required this.fill,
    required this.borderColor,
    required this.borderWidth,
  });

  final Color fill;
  final Color borderColor;
  final double borderWidth;
}

/// Ghost text editors have their own active surface. Selection, hover and
/// the page background must remain distinguishable while typing.
Color editingSurface(BuildContext context) =>
    (Theme.of(context).brightness == Brightness.light
            ? TRGeneratedColors.light
            : TRGeneratedColors.dark)
        .surfaceEditing;

/// Resolves the chrome a field paints for the current interaction state.
///
/// Controls supply their fill and interaction state, never their own border
/// tokens. Ghost fields hide the resting frame; plain fields defer to their
/// enclosing group except when invalid.
///
/// Every appearance returns a border at a real width, transparent when it
/// should not be seen, so switching appearance never changes a field's
/// metrics.
TRFieldChrome resolveFieldChrome({
  required TRFieldAppearance appearance,
  required TinyrackThemeData colors,
  required Color solidFill,
  Color? editingFill,
  required Brightness brightness,
  bool enabled = true,
  bool error = false,
  bool focused = false,
  bool editing = false,
  bool hovered = false,
  bool open = false,
  bool readOnly = false,
}) {
  // A keyboard ring needs contrast without looking like white ink in dark mode.
  final focusColor = brightness == Brightness.dark
      ? colors.textMuted
      : colors.focus;
  if (appearance == TRFieldAppearance.solid) {
    final tokens = brightness == Brightness.light
        ? TRGeneratedColors.light
        : TRGeneratedColors.dark;
    final emphasized = enabled && focused;
    return TRFieldChrome(
      fill: solidFill,
      borderColor: error
          ? (emphasized ? colors.dangerForeground : colors.dangerBorder)
          : emphasized
          ? focusColor
          // Editing by pointer keeps the quiet resting edge.
          : enabled && !readOnly && hovered
          ? tokens.borderStrong
          : TRFloatingContent.controlEdgeOf(colors, tokens.controlBorder),
      borderWidth: emphasized
          ? TRGeneratedBorders.focusWidth
          : TRGeneratedBorders.defaultWidth,
    );
  }
  if (appearance == TRFieldAppearance.plain) {
    // The framing surface answers hover and focus for the whole group, so the
    // field adds nothing there. It keeps invalid emphasis, which is the one
    // state the surface cannot know about.
    if (error) {
      return TRFieldChrome(
        fill: Colors.transparent,
        borderColor: focused ? colors.dangerForeground : colors.dangerBorder,
        borderWidth: focused
            ? TRGeneratedBorders.focusWidth
            : TRGeneratedBorders.defaultWidth,
      );
    }
    return const TRFieldChrome(
      fill: Colors.transparent,
      borderColor: Colors.transparent,
      borderWidth: TRGeneratedBorders.defaultWidth,
    );
  }
  if (error && (focused || editing)) {
    return TRFieldChrome(
      fill: editingFill ?? colors.surface,
      borderColor: colors.dangerForeground,
      borderWidth: TRGeneratedBorders.focusWidth,
    );
  }
  if (focused) {
    return TRFieldChrome(
      fill: editingFill ?? colors.surface,
      borderColor: focusColor,
      borderWidth: TRGeneratedBorders.focusWidth,
    );
  }
  if (open) {
    return TRFieldChrome(
      fill: colors.surfaceSelected,
      borderColor: Colors.transparent,
      borderWidth: TRGeneratedBorders.defaultWidth,
    );
  }
  if (error) {
    return TRFieldChrome(
      fill: Colors.transparent,
      borderColor: colors.dangerBorder,
      borderWidth: TRGeneratedBorders.defaultWidth,
    );
  }
  // A disabled or read-only ghost field stays flat; the caller still applies
  // the shared disabled opacity.
  if (!enabled || readOnly) {
    return const TRFieldChrome(
      fill: Colors.transparent,
      borderColor: Colors.transparent,
      borderWidth: TRGeneratedBorders.defaultWidth,
    );
  }
  if (editing) {
    return TRFieldChrome(
      fill: editingFill ?? colors.surface,
      borderColor: Colors.transparent,
      borderWidth: TRGeneratedBorders.defaultWidth,
    );
  }
  if (hovered) {
    return TRFieldChrome(
      fill: colors.surfaceHover,
      borderColor: Colors.transparent,
      borderWidth: TRGeneratedBorders.defaultWidth,
    );
  }
  return const TRFieldChrome(
    fill: Colors.transparent,
    borderColor: Colors.transparent,
    borderWidth: TRGeneratedBorders.defaultWidth,
  );
}
