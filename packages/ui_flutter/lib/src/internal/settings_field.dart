import 'package:material_ui/material_ui.dart';

import '../generated/tokens.g.dart';
import '../theme.dart';
import '../types.dart';
import 'disclosure.dart';
import 'field_chrome.dart';
import 'focus_source.dart';

/// Framed content owns the resting surface, not the layout of independent
/// controls inside it. In particular, this does not turn a nested select
/// into a full-width settings trigger or strip the inset of a search box.
class FramedFields extends InheritedWidget {
  const FramedFields({required super.child, super.key});
  static TRFieldAppearance resolve(
    BuildContext context,
    TRFieldAppearance appearance, {
    bool search = false,
  }) {
    if (appearance != TRFieldAppearance.solid || search) return appearance;
    final framed =
        context.dependOnInheritedWidgetOfExactType<FramedFields>() != null ||
        context.dependOnInheritedWidgetOfExactType<DisclosureContentScope>() !=
            null ||
        SettingsFieldScope.of(context);
    return framed ? TRFieldAppearance.ghost : appearance;
  }

  @override
  bool updateShouldNotify(FramedFields oldWidget) => false;
}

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
    this.endInset,
    required this.select,
    this.textRow = false,
    required super.child,
    super.key,
  });
  final double inset;
  final double? endInset;
  final bool select;
  final bool textRow;
  static bool isTextRow(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SettingsFieldScope>()
          ?.textRow ??
      false;

  static EdgeInsetsDirectional paddingOf(
    BuildContext context,
    double vertical,
  ) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<SettingsFieldScope>()!;
    return EdgeInsetsDirectional.fromSTEB(
      scope.inset,
      vertical,
      scope.endInset ?? scope.inset,
      vertical,
    );
  }

  static bool selectOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SettingsFieldScope>()
          ?.select ??
      false;
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsFieldScope>() != null;
  @override
  bool updateShouldNotify(SettingsFieldScope oldWidget) =>
      oldWidget.textRow != textRow ||
      oldWidget.select != select ||
      oldWidget.inset != inset ||
      oldWidget.endInset != endInset;
}

abstract interface class SettingsTextPlaceholder {}

/// Only direct inputs opt in. The host supplies its usual padded content so
/// loading and loaded rows keep exactly the same rails and hit bounds.
abstract interface class SettingsTextInput implements Widget {
  FocusNode? get focusNode;
  bool? get enabled;
  bool get readOnly;
  bool get invalid;
  String? get errorText;
}

class SettingsTextRow extends StatefulWidget {
  SettingsTextRow._(this.input, this.child)
    : super(key: ValueKey(input.runtimeType));
  final SettingsTextInput input;
  final Widget child;
  static Widget wrap(Widget input, Widget child) =>
      input is SettingsTextInput ? SettingsTextRow._(input, child) : child;
  static ({FocusNode focusNode, WidgetStatesController states})? of(
    BuildContext context,
    SettingsTextInput input,
  ) {
    final scope = context.dependOnInheritedWidgetOfExactType<_InputScope>();
    if (scope == null || !identical(scope.input, input)) return null;
    return (focusNode: scope.focusNode, states: scope.states);
  }

  @override
  State<SettingsTextRow> createState() => _SettingsTextRowState();
}

class _InputScope extends InheritedWidget {
  const _InputScope({
    required this.input,
    required this.focusNode,
    required this.states,
    required super.child,
  });
  final SettingsTextInput input;
  final FocusNode focusNode;
  final WidgetStatesController states;
  @override
  bool updateShouldNotify(_InputScope oldWidget) =>
      oldWidget.focusNode != focusNode ||
      oldWidget.states != states ||
      oldWidget.input != input;
}

class _SettingsTextRowState extends State<SettingsTextRow>
    with TRFocusSourceMixin {
  FocusNode? _owned;
  final _states = WidgetStatesController();
  bool _hovered = false;
  bool _validationError = false;
  @override
  void initState() {
    super.initState();
    initFocusSource();
    _states.addListener(_onStates);
  }

  // TextFormField publishes validation during build. Mirror only the error,
  // after that frame, without calling or replacing the caller's validator.
  void _onStates() {
    if (_states.value.contains(WidgetState.error) == _validationError) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final error = _states.value.contains(WidgetState.error);
      if (error != _validationError) setState(() => _validationError = error);
    });
  }

  @override
  void dispose() {
    disposeFocusSource();
    _owned?.dispose();
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final input = widget.input;
    final focus = input.focusNode ?? (_owned ??= FocusNode());
    final enabled = input.enabled != false;
    final colors = context.tinyrackTheme;
    final radius = RowListScope.radiusOf(context) ?? BorderRadius.zero;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.text : MouseCursor.defer,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => focus.requestFocus() : null,
        child: ListenableBuilder(
          listenable: focus,
          child: _InputScope(
            input: input,
            focusNode: focus,
            states: _states,
            child: widget.child,
          ),
          builder: (context, child) {
            final chrome = resolveFieldChrome(
              appearance: TRFieldAppearance.ghost,
              colors: colors,
              solidFill: colors.surface,
              editingFill: editingSurface(context),
              brightness: Theme.of(context).brightness,
              enabled: enabled,
              readOnly: input.readOnly,
              editing: enabled && focus.hasPrimaryFocus,
              focused:
                  enabled &&
                  focus.hasPrimaryFocus &&
                  TRFocusSource.instance.isFieldTraversal,
              error:
                  input.invalid || input.errorText != null || _validationError,
              hovered: _hovered,
            );
            return DecoratedBox(
              decoration: BoxDecoration(
                color: chrome.fill,
                borderRadius: radius,
              ),
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: chrome.borderColor,
                    width: chrome.borderWidth,
                  ),
                ),
                child: child,
              ),
            );
          },
        ),
      ),
    );
  }
}

Widget textFieldSupport(
  BuildContext context,
  String message, {
  bool error = false,
}) => Text(
  message,
  strutStyle: const StrutStyle(
    fontFamily: TRGeneratedFontFamilies.body,
    fontSize: TRGeneratedTypographySizes.xs,
    forceStrutHeight: true,
    height: TRGeneratedTypographyLineHeights.md,
  ),
  style: TextStyle(
    color: !error
        ? context.tinyrackTheme.textMuted
        : context.tinyrackTheme.dangerForeground,
    fontFamily: TRGeneratedFontFamilies.body,
    fontSize: TRGeneratedTypographySizes.xs,
    height: TRGeneratedTypographyLineHeights.md,
  ),
);

/// Only the direct request body borrows its host's rail. Descendant lists
/// (including popovers) keep their own chrome and measurements.
class RequestFormRail extends InheritedWidget {
  const RequestFormRail({required this.inset, required super.child, super.key});
  final double inset;
  static double? of(BuildContext context, Widget form) {
    final host = context.dependOnInheritedWidgetOfExactType<RequestFormRail>();
    return identical(host?.child, form) ? host?.inset : null;
  }

  @override
  bool updateShouldNotify(RequestFormRail oldWidget) =>
      oldWidget.inset != inset || !identical(oldWidget.child, child);
}
