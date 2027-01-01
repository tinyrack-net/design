import 'package:material_ui/material_ui.dart';

import '../../ui_density.dart';
import '../../generated/tokens.g.dart';
import '../../internal/field_chrome.dart';
import '../../internal/field_layout.dart';
import '../../internal/focus_source.dart';
import '../../internal/form_registry.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../internal/settings_field.dart';

// @tinyrack-preview textarea
/// A themed multi-line text input.
class TRTextarea extends StatefulWidget implements SettingsTextInput {
  const TRTextarea({
    this.appearance = TRFieldAppearance.solid,
    this.autofocus = false,
    this.controller,
    this.enabled = true,
    this.errorText,
    this.invalid = false,
    this.focusNode,
    this.initialValue,
    this.label,
    this.minLines = 2,
    this.name,
    this.onChanged,
    this.placeholder,
    this.readOnly = false,
    this.uiSize,
    super.key,
  }) : assert(
         controller == null || initialValue == null,
         'controller and initialValue cannot both be provided.',
       );

  /// Whether the textarea paints a resting border and fill.
  ///
  /// [TRFieldAppearance.ghost] drops both so a host surface can frame the
  /// textarea. Unlike a bare surface, the textarea still paints its own hover,
  /// focus, and invalid emphasis.
  final TRFieldAppearance appearance;

  final bool autofocus;
  final TextEditingController? controller;
  @override
  final bool enabled;

  /// Validation message below the editor. Also marks the field invalid.
  @override
  final String? errorText;

  /// Show invalid emphasis when a parent supplies the error message.
  @override
  final bool invalid;
  @override
  final FocusNode? focusNode;
  final String? initialValue;
  final String? label;
  final int minLines;
  final String? name;
  final ValueChanged<String>? onChanged;
  final String? placeholder;
  @override
  final bool readOnly;

  /// Overrides the size supplied by [TRUiDensityScope].
  final TRUiSize? uiSize;

  @override
  State<TRTextarea> createState() => _TRTextareaState();
}

class _TRTextareaState extends State<TRTextarea> with TRFocusSourceMixin {
  TextEditingController? _internalController;
  FocusNode? _internalFocusNode;
  bool _hovered = false;
  bool _focused = false;

  TextEditingController get _controller =>
      widget.controller ??
      (_internalController ??= TextEditingController(
        text: widget.initialValue,
      ));

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    initFocusSource();
    _focused = _focusNode.hasFocus;
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(TRTextarea oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusNode == oldWidget.focusNode) return;
    (oldWidget.focusNode ?? _internalFocusNode)?.removeListener(
      _handleFocusChange,
    );
    _focusNode.addListener(_handleFocusChange);
    _focused = _focusNode.hasFocus;
  }

  void _handleFocusChange() => setState(() => _focused = _focusNode.hasFocus);

  @override
  void dispose() {
    disposeFocusSource();
    _focusNode.removeListener(_handleFocusChange);
    _internalController?.dispose();
    _internalFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uiSize = TRUiDensityScope.resolveSize(context, widget.uiSize);
    final colors = context.tinyrackTheme;
    final row = SettingsTextRow.of(context, widget);
    final layout = TRFieldLayout(uiSize);
    final interactive = widget.enabled && !widget.readOnly;
    final editing = widget.enabled && _focused;
    final appearance = row != null
        ? TRFieldAppearance.plain
        : FramedFields.resolve(context, widget.appearance);
    final chrome = resolveFieldChrome(
      appearance: appearance,
      colors: colors,
      editingFill: editingSurface(context),
      solidFill: widget.readOnly || !widget.enabled
          ? colors.surfaceMuted
          : colors.surface,
      brightness: Theme.of(context).brightness,
      enabled: widget.enabled,
      error: row == null && (widget.invalid || widget.errorText != null),
      focused: editing && TRFocusSource.instance.isFieldTraversal,
      editing: editing,
      hovered: _hovered,
      readOnly: widget.readOnly,
    );
    final motionDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : TRMotion.fast;

    return fieldContent(
      context,
      label: widget.label,
      support: widget.errorText == null
          ? null
          : textFieldSupport(context, widget.errorText!, error: true),
      enabled: widget.enabled,
      control: TRFormRegistration(
        name: widget.name,
        value: () => _controller.text,
        enabled: widget.enabled,
        readOnly: widget.readOnly,
        listenable: _controller,
        child: MouseRegion(
          onEnter: interactive ? (_) => setState(() => _hovered = true) : null,
          onExit: interactive ? (_) => setState(() => _hovered = false) : null,
          child: AnimatedOpacity(
            curve: TRMotion.standard,
            duration: motionDuration,
            opacity: widget.enabled ? 1 : TRGeneratedOpacity.disabled,
            // The border-box minimum matches the web `min-block-size`.
            child: ConstrainedBox(
              constraints: layout.textareaConstraints(context),
              child: AnimatedContainer(
                curve: TRMotion.standard,
                duration: motionDuration,
                decoration: BoxDecoration(
                  color: chrome.fill,
                  borderRadius: BorderRadius.circular(TRRadii.of(context).md),
                ),
                // Match TRTextField: focus changes paint, never the content rail.
                foregroundDecoration: BoxDecoration(
                  border: Border.all(
                    color: chrome.borderColor,
                    width: chrome.borderWidth,
                  ),
                  borderRadius: BorderRadius.circular(TRRadii.of(context).md),
                ),
                padding: layout.textareaPadding(context),
                child: TextField(
                  controller: _controller,
                  decoration: TRFieldLayout.textareaDecoration.copyWith(
                    disabledBorder: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    filled: false,
                    focusedBorder: InputBorder.none,
                    hintStyle: editorHint(
                      context,
                      framed:
                          row != null || appearance == TRFieldAppearance.ghost,
                    ),
                    hintText: widget.placeholder,
                    hoverColor: Colors.transparent,
                  ),
                  enabled: widget.enabled,
                  focusNode: row?.focusNode ?? _focusNode,
                  maxLines: null,
                  minLines: widget.minLines,
                  onChanged: widget.onChanged,
                  readOnly: widget.readOnly,
                  style: row != null && widget.enabled
                      ? layout.textareaStyle.copyWith(color: colors.text)
                      : layout.textareaStyle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
