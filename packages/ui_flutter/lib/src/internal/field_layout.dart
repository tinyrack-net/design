import 'package:material_ui/material_ui.dart';

import '../generated/tokens.g.dart';
import '../theme.dart';
import '../tokens.dart';
import 'settings_field.dart';
import 'row_surface.dart' show SettingsRowMetrics, settingsChoiceStyle;
import '../ui_density.dart';
import '../types.dart';

/// Hint contrast follows the editing surface, irrespective of input device.
TextStyle editorHint(BuildContext context, {required bool framed}) {
  final colors = context.tinyrackTheme;
  final normal = TextStyle(color: colors.textPlaceholder);
  if (!framed || Theme.of(context).brightness == Brightness.dark) return normal;
  return WidgetStateTextStyle.resolveWith(
    (states) => states.contains(WidgetState.focused)
        ? TextStyle(color: colors.textMuted)
        : normal,
  );
}

double scaledLabelLine(BuildContext context, TRUiSize size) {
  final font = TRControlMetrics.fontSizeOf(size);
  final scale = MediaQuery.textScalerOf(context).scale(font) / font;
  return (TRControlMetrics.lineHeightOf(size) * scale).ceilToDouble();
}

/// Retain the normal target until the line no longer clears the focus stroke.
/// Icon-only targets and embedded editors have their own sizing contracts.
double singleLineHeight(BuildContext context, TRUiSize size) {
  final height = TRControlMetrics.heightOf(size);
  final required =
      scaledLabelLine(context, size) + 2 * TRControlMetrics.focusWidth;
  return required > height ? required : height;
}

/// Aligns an embedded editor with adjacent controls while keeping its typography.
class EmbeddedEditorScope extends InheritedWidget {
  const EmbeddedEditorScope({
    required this.inset,
    this.rowHeight,
    required this.scrollController,
    required super.child,
    super.key,
  });
  final ScrollController scrollController;
  final double? inset;

  /// Adaptive editors share a square action row. Use its height and mirror
  /// the glyph inset on both sides, without standalone field corrections.
  final double? rowHeight;

  @override
  bool updateShouldNotify(EmbeddedEditorScope oldWidget) =>
      rowHeight != oldWidget.rowHeight ||
      inset != oldWidget.inset ||
      scrollController != oldWidget.scrollController;
}

/// Shared directional rails for field decorations. Both glyph centres are
/// half a control height from the frame. An action occupies the full square
/// instead of adding a second inset around its own target.
class TRFieldLayout {
  const TRFieldLayout(this.size);
  final TRUiSize size;
  double get height => TRControlMetrics.heightOf(size);
  double get inline => TRControlMetrics.inlinePaddingOf(size);
  double get gap => TRControlMetrics.labelGapOf(size);
  double get inset => TRControlMetrics.iconInsetOf(size);
  double get glyph => TRControlMetrics.iconSizeOf(size);

  BoxConstraints textareaConstraints(BuildContext context) =>
      SettingsFieldScope.isTextRow(context)
      ? const BoxConstraints()
      : BoxConstraints(minHeight: height * 2);
  EdgeInsets textareaPadding(BuildContext context) => EdgeInsets.symmetric(
    horizontal: SettingsFieldScope.of(context) ? 0 : inline,
    vertical: SettingsFieldScope.isTextRow(context)
        ? 0
        : TRSpacing.of(context).sm,
  );
  static const textareaDecoration = InputDecoration(
    border: InputBorder.none,
    isCollapsed: true,
  );
  TextStyle get textareaStyle => TextStyle(
    fontFamily: TRGeneratedFontFamilies.body,
    fontSize: TRControlMetrics.fontSizeOf(size),
    height: TRGeneratedTypographyLineHeights.sm,
    letterSpacing: TRGeneratedTypographyTracking.none,
  );

  Widget slot(
    Widget child, {
    required bool leading,
    bool flush = false,
    bool materialPrefix = false,
  }) {
    final edge = flush ? 0.0 : inset;
    // Material 3 adds prefixToInputGap after the prefix itself.
    final inner = flush
        ? TRControlMetrics.gapOf(size)
        : gap - (materialPrefix ? TRSpacing.extraSmall : 0);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        start: leading ? edge : inner,
        end: leading ? inner : edge,
      ),
      child: IconTheme.merge(
        data: IconThemeData(size: glyph),
        child: child,
      ),
    );
  }
}

/// Inline labels are peers of navigation and toggle labels. Stacked
/// captions remain secondary so the editable value carries primary ink.
TextStyle settingsLabelStyle(
  BuildContext context, {
  required bool inline,
  TRUiSize? uiSize,
}) => inline
    ? settingsChoiceStyle(
        context,
        TRUiDensityScope.resolveSize(context, uiSize),
      )
    : TRGeneratedTextStyles.caption.copyWith(
        color: context.tinyrackTheme.textMuted,
        fontWeight: TRGeneratedFontWeights.regular,
      );

Widget fieldContent(
  BuildContext context, {
  required String? label,
  required Widget control,
  bool enabled = true,
  Widget? support,
  bool separateHelp = false,
  bool inlineValue = false,
  TRUiSize? uiSize,
}) {
  final row = SettingsFieldScope.isTextRow(context);
  if (!row && label == null && support == null) return control;
  final settings = SettingsFieldScope.of(context);
  final inline = row && inlineValue && label != null;
  final content = Column(
    mainAxisAlignment: row ? MainAxisAlignment.center : MainAxisAlignment.start,
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: settings ? TRSpacing.extraSmall : TRGeneratedControlMetrics.mdGap,
    children: [
      if (inline)
        Row(
          spacing: TRSpacing.medium,
          children: [
            ExcludeSemantics(
              child: Text(
                label,
                style: settingsLabelStyle(
                  context,
                  inline: true,
                  uiSize: uiSize,
                ),
              ),
            ),
            Expanded(
              child: Semantics(label: label, child: control),
            ),
          ],
        )
      else ...[
        if (label != null)
          ExcludeSemantics(
            excluding: separateHelp,
            child: Text(
              label,
              strutStyle: const StrutStyle(
                fontFamily: TRGeneratedFontFamilies.body,
                fontSize: TRGeneratedTypographySizes.xs,
                fontWeight: TRGeneratedFontWeights.medium,
                forceStrutHeight: true,
                height: TRGeneratedTypographyLineHeights.xs,
              ),
              style: row
                  ? settingsLabelStyle(context, inline: false)
                  : TextStyle(
                      color: !enabled
                          ? context.tinyrackTheme.textMuted
                          : context.tinyrackTheme.text,
                      fontFamily: TRGeneratedFontFamilies.body,
                      fontSize: TRGeneratedTypographySizes.xs,
                      fontWeight: TRGeneratedFontWeights.medium,
                      height: TRGeneratedTypographyLineHeights.xs,
                      letterSpacing:
                          TRGeneratedTypographyTracking.lg *
                          TRGeneratedTypographySizes.xs,
                    ),
            ),
          ),
        // A disclosure adds a separate focus boundary. Keep the label on the
        // editable node without folding the help button into its actions.
        Semantics(label: separateHelp ? label : null, child: control),
      ],
      ?support,
    ],
  );
  if (!row) return content;
  // One target per row, not a standalone control plus two sets of insets.
  // Real text, supporting messages and accessories can expand this minimum.
  return ConstrainedBox(
    constraints: BoxConstraints(
      minHeight: inline || label == null
          ? SettingsRowMetrics.oneLine
          : SettingsRowMetrics.twoLine,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: TRSpacing.small),
      child: content,
    ),
  );
}
