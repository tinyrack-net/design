import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_ui/material_ui.dart';

import '../../ui_density.dart';
import '../../generated/tokens.g.dart';
import '../../internal/field_chrome.dart';
import '../../internal/focus_source.dart';
import '../../internal/form_registry.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../internal/field_layout.dart';
import '../../internal/header_controls.dart';
import '../button/button.dart';
import '../skeleton/skeleton.dart';
import '../disclosure/disclosure.dart' show TRDisclosureButton;
import '../../types.dart';
import '../../internal/settings_field.dart';

part 'template_field.dart';

/// An action whose target, icon size and edge inset are owned by the field.
@immutable
class TRFieldAction {
  const TRFieldAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });
  final IconData icon;

  /// Caller-provided tooltip and accessible name for the current state.
  final String label;
  final VoidCallback? onPressed;

  /// Shows a spinner in the same field-owned slot and blocks activation.
  final bool loading;
}

// @tinyrack-preview text-field
/// A themed text input that preserves Flutter form and editing contracts.
class TRTextField extends StatelessWidget implements SettingsTextInput {
  const TRTextField({
    this.appearance = TRFieldAppearance.solid,
    this.autovalidateMode,
    this.autofillHints,
    this.autofocus = false,
    this.controller,
    this.enabled,
    this.errorText,
    this.focusNode,
    this.helperText,
    this.reserveErrorSpace = false,
    this.help,
    this.initialValue,
    this.inlineValue = false,
    this.invalid = false,
    this.keyboardType,
    this.label,
    this.maxLines = 1,
    this.minLines,
    this.name,
    this.obscureText = false,
    this.onChanged,
    this.onReset,
    this.onSaved,
    this.onEditingComplete,
    this.onSubmitted,
    this.contentInsertionConfiguration,
    this.contextMenuBuilder,
    this.leadingIcon,
    this.trailingAction,
    this.prefix,
    this.placeholder,
    this.readOnly = false,
    this.restorationId,
    this.suffix,
    this.textInputAction,
    this.uiSize,
    this.validator,
    super.key,
  }) : assert(leadingIcon == null || prefix == null),
       assert(trailingAction == null || suffix == null),
       assert(
         controller == null || initialValue == null,
         'controller and initialValue cannot both be provided.',
       ),
       assert(
         minLines == null || maxLines == null || minLines <= maxLines,
         'minLines must not exceed maxLines.',
       ),
       assert(
         !obscureText || maxLines == 1,
         'obscured fields must use exactly one line.',
       );

  /// Whether the field paints a resting border and fill.
  ///
  /// [TRFieldAppearance.ghost] drops both so a host surface can frame the
  /// field. Unlike a bare surface, the field still paints its own hover,
  /// focus, and invalid emphasis.
  final TRFieldAppearance appearance;

  final AutovalidateMode? autovalidateMode;
  final Iterable<String>? autofillHints;
  final bool autofocus;
  final TextEditingController? controller;
  @override
  final bool? enabled;
  @override
  final String? errorText;
  @override
  final FocusNode? focusNode;
  final String? helperText;

  /// Prefer a trailing editor for short settings, stacking at narrow widths
  /// or large text. Long identifiers and secret fields should remain stacked.
  final bool inlineValue;

  /// Reserve one scaled support line when no help or error is visible.
  /// Longer messages still wrap and grow. No empty message is announced.
  final bool reserveErrorSpace;

  /// Optional disclosure below the helper or error, on the same leading rail.
  /// The field owns the gap; the disclosure owns its focus, activation and
  /// expanded semantics independently of the input.
  ///
  /// ```dart
  /// const TRTextField(
  ///   helperText: 'Enter your workspace URL.',
  ///   help: TRDisclosureButton(
  ///     label: Text('Where can I find it?'),
  ///     content: Text('Copy the URL from workspace settings.'),
  ///   ),
  /// )
  /// ```
  final TRDisclosureButton? help;
  final String? initialValue;

  /// Whether the field paints its invalid emphasis without owning a message.
  ///
  /// [errorText] already implies this. Set it directly when an enclosing
  /// component renders the message instead, so the frame and the explanation
  /// do not have to live at the same width.
  @override
  final bool invalid;
  final TextInputType? keyboardType;
  final String? label;
  final int? maxLines;
  final int? minLines;
  final String? name;
  final bool obscureText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onReset;
  final FormFieldSetter<String>? onSaved;

  /// Overrides Flutter's default focus change when an editing action completes.
  final VoidCallback? onEditingComplete;
  final ValueChanged<String>? onSubmitted;

  /// Rich content accepted from the platform input method. Off by default.
  final ContentInsertionConfiguration? contentInsertionConfiguration;

  /// Overrides the selection toolbar; null keeps the platform default.
  final EditableTextContextMenuBuilder? contextMenuBuilder;

  final IconData? leadingIcon;
  final TRFieldAction? trailingAction;
  final Widget? prefix;
  final String? placeholder;
  @override
  final bool readOnly;
  final String? restorationId;

  /// Trailing affordance rendered inside the field frame, such as a clear
  /// button. The decoration is unchanged when this is null.
  final Widget? suffix;
  final TextInputAction? textInputAction;

  /// Overrides the size supplied by [TRUiDensityScope].
  final TRUiSize? uiSize;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    if (inlineValue &&
        SettingsFieldScope.isTextRow(context) &&
        label != null &&
        maxLines == 1 &&
        help == null &&
        leadingIcon == null &&
        prefix == null &&
        trailingAction == null &&
        suffix == null) {
      return _adaptiveField(
        context,
        label!,
        uiSize,
        (inline) => _build(context, inline),
      );
    }
    return _build(context, false);
  }

  Widget _build(BuildContext context, bool inline, [SettingsTextInput? owner]) {
    final effectiveUiSize = TRUiDensityScope.resolveSize(context, uiSize);
    var registeredValue = controller?.text ?? initialValue ?? '';
    final layout = TRFieldLayout(effectiveUiSize);
    final editor = context
        .dependOnInheritedWidgetOfExactType<EmbeddedEditorScope>();
    final row = SettingsTextRow.of(context, owner ?? this);
    final leading = leadingIcon == null ? prefix : Icon(leadingIcon);
    final action = trailingAction;
    final headerSearch =
        textInputAction == TextInputAction.search && HeaderControls.of(context);
    final accessory = action == null
        ? null
        : TRIconButton(
            uiSize: effectiveUiSize,
            appearance: TRAppearance.ghost,
            label: action.label,
            loading: action.loading,
            icon: Icon(action.icon),
            onPressed: enabled == false ? null : action.onPressed,
          );
    final metrics = _inputMetrics(
      context,
      layout,
      editor: editor,
      maxLines: maxLines,
      textInputAction: textInputAction,
    );
    final fillColor = readOnly || enabled == false
        ? context.tinyrackTheme.surfaceMuted
        : context.tinyrackTheme.surface;
    final effectiveAppearance = row != null
        ? TRFieldAppearance.plain
        : FramedFields.resolve(
            context,
            appearance,
            search: textInputAction == TextInputAction.search,
          );
    final textField = _TRTextFieldInteractionFrame(
      appearance: effectiveAppearance,
      enabled: enabled != false,
      error: row == null && (invalid || errorText != null),
      radius: maxLines == 1 && textInputAction == TextInputAction.search
          ? effectiveAppearance == TRFieldAppearance.ghost
                ? TRRadii.of(context).sm
                : TRGeneratedRadii.full
          : TRRadii.of(context).md,
      fillColor: fillColor,
      headerSearch: headerSearch,
      focusNode: row?.focusNode ?? focusNode,
      readOnly: readOnly,
      childBuilder: (resolvedFocusNode) => TextFormField(
        statesController: row?.states,
        autovalidateMode: autovalidateMode,
        autofillHints: autofillHints,
        autofocus: autofocus,
        controller: controller,
        scrollController: editor?.scrollController,
        decoration: metrics.decoration.copyWith(
          disabledBorder: InputBorder.none,
          enabledBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          filled: false,
          focusedBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          hintStyle: editorHint(
            context,
            framed:
                row != null || effectiveAppearance == TRFieldAppearance.ghost,
          ),
          hintText: placeholder,
          hoverColor: Colors.transparent,
          prefixIcon: leading == null
              ? null
              : layout.slot(
                  leading,
                  leading: true,
                  materialPrefix: Theme.of(context).useMaterial3,
                ),
          prefixIconConstraints: const BoxConstraints(),
          suffixIcon: row == null && accessory != null
              ? accessory
              : switch (suffix) {
                  null => null,
                  TRIconButton button => button,
                  Icon icon => layout.slot(icon, leading: false),
                  final child => Padding(
                    padding: EdgeInsetsDirectional.only(
                      end: TRSpacing.of(context).xs,
                    ),
                    child: child,
                  ),
                },
          suffixIconConstraints: const BoxConstraints(),
        ),
        enabled: enabled,
        focusNode: resolvedFocusNode,
        initialValue: initialValue,
        keyboardType: keyboardType,
        textAlignVertical: metrics.single ? TextAlignVertical.center : null,
        maxLines: maxLines,
        minLines: minLines,
        obscureText: obscureText,
        onChanged: (value) {
          registeredValue = value;
          onChanged?.call(value);
        },
        onSaved: onSaved,
        onEditingComplete: onEditingComplete,
        onFieldSubmitted: onSubmitted,
        contentInsertionConfiguration: contentInsertionConfiguration,
        contextMenuBuilder:
            contextMenuBuilder ??
            (context, state) => SystemContextMenu.isSupportedByField(state)
                ? SystemContextMenu.editableText(editableTextState: state)
                : AdaptiveTextSelectionToolbar.editableText(
                    editableTextState: state,
                  ),
        readOnly: readOnly,
        restorationId: restorationId,
        textInputAction: textInputAction,
        textAlign: inline ? TextAlign.end : TextAlign.start,
        style: row != null && enabled != false
            ? metrics.style.copyWith(color: context.tinyrackTheme.text)
            : metrics.style,
        validator: validator,
      ),
    );
    Widget control = textField;

    if (onReset != null) {
      // TextFormField does not expose FormField.onReset. This transparent
      // FormField participates in the same Form lifecycle without replacing
      // Flutter's text editing, validation, or restoration implementation.
      final resetControl = control;
      control = FormField<void>(onReset: onReset, builder: (_) => resetControl);
    }

    Widget support(String message) =>
        textFieldSupport(context, message, error: errorText != null);
    final supportingText = errorText ?? helperText;
    final result = fieldContent(
      context,
      label: label,
      control: control,
      inlineValue: inline,
      uiSize: uiSize,
      separateHelp: help != null || owner != null,
      enabled: enabled != false,
      support: supportingText == null && help == null && !reserveErrorSpace
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: TRSpacing.extraSmall,
              children: [
                if (supportingText != null) support(supportingText),
                if (help case final toggle?)
                  KeyedSubtree(
                    key: const ValueKey("field-help"),
                    child: toggle,
                  ),
                // Keep the toggle adjacent to the editor. Reserve one
                // scaled line below it until validation uses that space.
                if (supportingText == null &&
                    (help != null || reserveErrorSpace))
                  ExcludeSemantics(child: support(' ')),
              ],
            ),
    );
    return TRFormRegistration(
      name: name,
      value: () => controller?.text ?? registeredValue,
      enabled: enabled != false,
      readOnly: readOnly,
      listenable: controller,
      // In a settings row the accessory belongs beside the complete field,
      // not in InputDecorator's clipped editable semantics subtree.
      child: row != null && accessory != null
          ? Row(
              spacing: TRSpacing.small,
              children: [
                Expanded(child: result),
                accessory,
              ],
            )
          : result,
    );
  }
}

class _TRTextFieldInteractionFrame extends StatefulWidget {
  const _TRTextFieldInteractionFrame({
    required this.appearance,
    required this.childBuilder,
    required this.enabled,
    required this.error,
    required this.radius,
    required this.fillColor,
    required this.headerSearch,
    required this.readOnly,
    this.focusNode,
  });

  final TRFieldAppearance appearance;
  final Widget Function(FocusNode focusNode) childBuilder;
  final bool enabled;
  final bool error;
  final double radius;
  final Color fillColor;
  final bool headerSearch;
  final FocusNode? focusNode;
  final bool readOnly;

  @override
  State<_TRTextFieldInteractionFrame> createState() =>
      _TRTextFieldInteractionFrameState();
}

class _TRTextFieldInteractionFrameState
    extends State<_TRTextFieldInteractionFrame>
    with TRFocusSourceMixin {
  FocusNode? _internalFocusNode;
  bool _hovered = false;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void initState() {
    super.initState();
    initFocusSource();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(_TRTextFieldInteractionFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode == widget.focusNode) return;
    (oldWidget.focusNode ?? _internalFocusNode)?.removeListener(
      _handleFocusChange,
    );
    if (widget.focusNode != null) {
      _internalFocusNode?.dispose();
      _internalFocusNode = null;
    }
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    disposeFocusSource();
    _focusNode.removeListener(_handleFocusChange);
    _internalFocusNode?.dispose();
    super.dispose();
  }

  void _handleFocusChange() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final theme = context.tinyrackTheme;
    final interactive = widget.enabled && !widget.readOnly;
    final editing = widget.enabled && _focusNode.hasFocus;
    final chrome = resolveFieldChrome(
      appearance: widget.appearance,
      colors: theme,
      solidFill: widget.fillColor,
      editingFill: editingSurface(context),
      brightness: Theme.of(context).brightness,
      enabled: widget.enabled,
      error: widget.error,
      focused: editing && TRFocusSource.instance.isFieldTraversal,
      editing: editing,
      hovered: _hovered,
      readOnly: widget.readOnly,
    );
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : TRMotion.fast;

    return MouseRegion(
      onEnter: interactive ? (_) => setState(() => _hovered = true) : null,
      onExit: interactive ? (_) => setState(() => _hovered = false) : null,
      child: AnimatedOpacity(
        curve: TRMotion.standard,
        duration: duration,
        opacity: widget.enabled ? 1 : TRGeneratedOpacity.disabled,
        child: AnimatedContainer(
          curve: TRMotion.standard,
          duration: duration,
          decoration: BoxDecoration(
            color: widget.headerSearch ? Colors.transparent : chrome.fill,
            borderRadius: BorderRadius.circular(widget.radius),
          ),
          // The border is painted in front so it never insets the field's
          // content, keeping both appearances on the same metrics.
          foregroundDecoration: BoxDecoration(
            border: Border.all(
              color: chrome.borderColor,
              width: chrome.borderWidth,
            ),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
          child: widget.childBuilder(_focusNode),
        ),
      ),
    );
  }
}

({InputDecoration decoration, TextStyle style, bool single}) _inputMetrics(
  BuildContext context,
  TRFieldLayout layout, {
  EmbeddedEditorScope? editor,
  int? maxLines = 1,
  TextInputAction? textInputAction,
}) {
  final effectiveUiSize = layout.size;
  final settings = SettingsFieldScope.of(context);
  final row = SettingsFieldScope.isTextRow(context) && editor == null;
  // Only a full text row paints outside its own content padding.
  final horizontalPadding =
      row ||
          (textInputAction == TextInputAction.search &&
              HeaderControls.of(context))
      ? 0.0
      : settings
      ? SettingsFieldScope.insetOf(context)
      : layout.inline -
            TRGeneratedFlutterRendering.textFieldPaddingInlineCorrection;
  final fontSize = editor != null
      ? TRGeneratedTypographySizes.md
      : TRControlMetrics.fontSizeOf(effectiveUiSize);
  final lineHeight = editor == null
      ? TRGeneratedTypographyLineHeights.sm
      : TRGeneratedTypographyLineHeights.md;
  final rowHeight = editor?.rowHeight;
  // Search surfaces also participate in popup placement. Keep their native
  // density at rest and switch to the scaled rail only if the text needs it.
  final standalone = maxLines == 1 && editor == null && !settings;
  final target = standalone
      ? singleLineHeight(context, effectiveUiSize)
      : layout.height;
  final single =
      standalone &&
      (textInputAction != TextInputAction.search ||
          HeaderControls.of(context) ||
          target > layout.height);
  final controlHeight = rowHeight ?? target;
  final scaledLine =
      MediaQuery.textScalerOf(context).scale(fontSize) * lineHeight;
  // Paragraph line boxes are snapped to logical pixels. Keep Material's
  // visual-density correction out of the standalone single-line frame.
  final verticalPadding = single || rowHeight != null
      ? ((controlHeight - (single ? scaledLine.roundToDouble() : scaledLine)) /
                2)
            .clamp(0.0, controlHeight)
      : (controlHeight - fontSize * lineHeight) / 2 +
            TRGeneratedFlutterRendering.textFieldPaddingBlockCorrection;
  return (
    single: single,
    decoration: InputDecoration(
      isCollapsed: true,
      // The adaptive row already resolves its height from the control density.
      // Applying Material density again shifts the text above the icons.
      visualDensity: !row && rowHeight == null && !single
          ? null
          : VisualDensity.standard,
      border: InputBorder.none,
      constraints: row
          ? const BoxConstraints()
          : BoxConstraints(minHeight: controlHeight),
      contentPadding: EdgeInsetsDirectional.only(
        start: editor?.inset ?? horizontalPadding,
        end: rowHeight == null
            ? horizontalPadding
            : editor?.inset ?? horizontalPadding,
        top: row ? 0 : verticalPadding,
        bottom: row ? 0 : verticalPadding,
      ).resolve(Directionality.of(context)),
    ),
    style: TextStyle(
      fontFamily: TRGeneratedFontFamilies.body,
      fontSize: fontSize,
      height: lineHeight,
      letterSpacing: TRGeneratedTypographyTracking.none,
    ),
  );
}

/// Reserves a labeled input or, for multiple lines, a textarea at its minimum
/// height. The enclosing loading region owns the accessible announcement.
class TRFieldSkeleton extends StatelessWidget
    implements SettingsTextPlaceholder {
  const TRFieldSkeleton({
    this.inlineValue = false,
    this.label,
    this.lines = 1,
    this.uiSize,
    super.key,
  }) : _input = lines == 1,
       helperText = null,
       assert(lines > 0);

  /// Reserve a growing TRTextField, distinct from the TRTextarea chrome.
  const TRFieldSkeleton.input({
    this.inlineValue = false,
    this.label,
    this.lines = 1,
    this.helperText,
    this.uiSize,
    super.key,
  }) : _input = true,
       assert(lines > 0);
  final bool _input;
  final bool inlineValue;
  final String? helperText;
  final String? label;
  final int lines;
  final TRUiSize? uiSize;

  @override
  Widget build(BuildContext context) {
    if (inlineValue &&
        lines == 1 &&
        label != null &&
        SettingsFieldScope.isTextRow(context)) {
      return _adaptiveField(
        context,
        label!,
        uiSize,
        (inline) => _build(context, inline),
      );
    }
    return _build(context, false);
  }

  Widget _build(BuildContext context, bool inline) {
    final layout = TRFieldLayout(TRUiDensityScope.resolveSize(context, uiSize));
    final input = _input
        ? _inputMetrics(context, layout, maxLines: lines == 1 ? 1 : null)
        : null;
    final style = input?.style ?? layout.textareaStyle;
    // Let Material measure the same collapsed decoration and scaled line boxes
    // as the editor, without registering an editable, focus target or form field.
    final measure = InputDecorator(
      decoration: input?.decoration ?? TRFieldLayout.textareaDecoration,
      baseStyle: style,
      textAlignVertical: input?.single == true
          ? TextAlignVertical.center
          : null,
      child: Text(
        '\n' * (lines - 1),
        style: style,
        // EditableText uses a forced strut, including for the empty line.
        strutStyle: input == null
            ? null
            : StrutStyle.fromTextStyle(style, forceStrutHeight: true),
      ),
    );
    return ExcludeSemantics(
      child: IgnorePointer(
        child: fieldContent(
          context,
          inlineValue: inline,
          uiSize: uiSize,
          label: label,
          support: helperText == null
              ? null
              : Visibility.maintain(
                  visible: false,
                  child: textFieldSupport(context, helperText!),
                ),
          control: Stack(
            children: [
              Visibility.maintain(
                visible: false,
                child: input != null
                    ? measure
                    : ConstrainedBox(
                        constraints: layout.textareaConstraints(context),
                        child: Padding(
                          padding: layout.textareaPadding(context),
                          child: measure,
                        ),
                      ),
              ),
              const Positioned.fill(
                child: TRSkeleton(shape: TRSkeletonShape.rectangle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Decide from the available rail and translated label only. Typing must
// never reparent the editor, move its caret, or change adjacent row heights.
Widget _adaptiveField(
  BuildContext context,
  String label,
  TRUiSize? uiSize,
  Widget Function(bool) build,
) {
  final scale = MediaQuery.textScalerOf(context);
  final direction = Directionality.of(context);
  final style = settingsLabelStyle(context, inline: true, uiSize: uiSize);
  return LayoutBuilder(
    builder: (_, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: direction,
        textScaler: scale,
        maxLines: 1,
      )..layout();
      final fits =
          constraints.hasBoundedWidth &&
          !painter.didExceedMaxLines &&
          painter.width.ceil() +
                  TRSpacing.medium +
                  scale.scale(TRMeasurements.measureSm) <=
              constraints.maxWidth;
      painter.dispose();
      return build(fits);
    },
  );
}
