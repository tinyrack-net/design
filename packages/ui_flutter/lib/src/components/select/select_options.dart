part of 'select_widget.dart';

/// The option rows a [TRSelect] renders, shared by both of its surfaces.
///
/// The dropdown and the sheet differ in how they are presented, not in what a
/// row is, so the check indicator, densities, part-boundary names, and
/// disabled handling are defined once here rather than twice.
class _TRSelectOptions<T> extends StatelessWidget {
  const _TRSelectOptions({
    required this.items,
    required this.selectedValue,
    required this.interactive,
    required this.searchable,
    required this.noResultsText,
    required this.onSelected,
    required this.uiSize,
    this.minimumRowHeight,
    this.optionInset,
    this.focusNodes,
    this.onRowKeyEvent,
  });

  /// Rows to render, already filtered by the enclosing select.
  final List<TRSelectItem<T>> items;
  final T? selectedValue;
  final bool interactive;
  final bool searchable;

  final String noResultsText;
  final ValueChanged<T?> onSelected;
  final TRUiSize uiSize;

  /// Optional accessibility floor for the rendered option target.
  ///
  /// A sheet is touch-oriented even when its trigger uses compact metrics, so
  /// it supplies the `xl` control height while retaining the resolved density
  /// for the option's typography, padding, and icons.
  final double? minimumRowHeight;
  final double? optionInset;

  /// One node per entry in [items], or null when the surface does not move
  /// focus between rows itself.
  final List<FocusNode>? focusNodes;
  final KeyEventResult Function(KeyEvent event)? onRowKeyEvent;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    if (items.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: TRSpacing.of(context).sm,
          vertical: TRSpacing.of(context).xs,
        ),
        child: Text(
          noResultsText,
          style: TextStyle(
            color: colors.textMuted,
            fontFamily: TRGeneratedFontFamilies.body,
            fontFamilyFallback: TRGeneratedFontFamilies.fallback,
            fontSize: TRTypography.resolve(
              context,
              TRTextVariant.caption,
            ).fontSize,
            height: TRGeneratedTypographyLineHeights.md,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: TRSpacing.of(context).xs,
      children: [
        for (var index = 0; index < items.length; index += 1)
          _row(context, index),
      ],
    );
  }

  Widget _row(BuildContext context, int index) {
    final item = items[index];
    final enabled = interactive && item.enabled;
    final selected = item.value == selectedValue;
    // The fill marks the selected option; semantics announce it.
    final indicator = item.trailing;
    final button = TRMaterialPressable(
      enabled: enabled,
      builder: (context, states) => MenuItemButton(
        key: item.key,
        overflowAxis: Axis.vertical,
        // Select owns both presentations. Never close an unrelated ancestor
        // menu when a Select happens to be composed inside one.
        closeOnActivate: false,
        // Hover should highlight rows without interrupting search input.
        requestFocusOnHover: !searchable,
        focusNode: focusNodes?[index],
        leadingIcon: item.leading,
        onPressed: enabled ? () => onSelected(item.value) : null,
        statesController: states,
        style: _style(
          context,
          selected: selected,
          described: item.description != null,
        ),
        trailingIcon: indicator == null
            ? null
            : TRLayerPartBoundary(
                name: 'item${index}Indicator',
                child: indicator,
              ),
        child: item.description == null
            ? TRLayerPartBoundary(
                name: 'item${index}Label',
                // Grow for the scaled line, not the length of the label.
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: TRGeneratedMeasurements.measureLg,
                ),
                child: TRLayerPartBoundary(
                  name: 'item${index}Label',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.label,
                        softWrap: true,
                        overflow: TextOverflow.clip,
                      ),
                      SizedBox(height: TRSpacing.of(context).size2xs),
                      Text(
                        item.description!,
                        softWrap: true,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                          color: context.tinyrackTheme.textMuted,
                          fontFamily: TRGeneratedFontFamilies.body,
                          fontFamilyFallback: TRGeneratedFontFamilies.fallback,
                          fontSize: TRTypography.resolve(
                            context,
                            TRTextVariant.caption,
                          ).fontSize,
                          height: TRGeneratedTypographyLineHeights.md,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
    final onRowKeyEvent = this.onRowKeyEvent;
    final option = Semantics(selected: selected, child: button);
    if (onRowKeyEvent == null) return option;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: (_, event) => onRowKeyEvent(event),
      child: option,
    );
  }

  ButtonStyle _style(
    BuildContext context, {
    required bool selected,
    required bool described,
  }) {
    final colors = context.tinyrackTheme;
    final resolvedHeight = singleLineHeight(context, uiSize);
    final rowHeight = math.max(resolvedHeight, minimumRowHeight ?? 0);
    final gap = TRControlMetrics.gapOf(uiSize);
    final inset = described
        ? TRSpacing.of(context).xs
        : math.min(gap, (rowHeight - scaledLabelLine(context, uiSize)) / 2);
    Color background(Set<WidgetState> states) {
      if (states.contains(WidgetState.pressed)) return colors.surfacePressed;
      if (states.contains(WidgetState.focused) ||
          states.contains(WidgetState.hovered)) {
        return colors.surfaceHover;
      }
      return selected ? colors.surfaceSelected : Colors.transparent;
    }

    return ButtonStyle(
      mouseCursor: WidgetStateMouseCursor.clickable,
      alignment: AlignmentDirectional.centerStart,
      animationDuration: Duration.zero,
      // Material paints its side behind the animated fill. Paint the focus
      // stroke above the fill, or only anti-aliased corner pixels survive.
      backgroundBuilder: (context, states, child) {
        final radius = BorderRadius.circular(TRRadii.of(context).sm);
        final fill = trAnimatedPressBackground(
          context,
          states,
          child,
          color: background(states),
          borderRadius: radius,
        );
        final visible =
            states.contains(WidgetState.focused) &&
            TRFocusSource.instance.isKeyboardFocus &&
            TRFocusSource.instance.hasKeyboardInput;
        return DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: visible
                ? Border.all(
                    color: colors.focus,
                    width: TRGeneratedBorders.focusWidth,
                  )
                : null,
          ),
          child: fill,
        );
      },
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? colors.textMuted
            : colors.text,
      ),
      iconSize: WidgetStatePropertyAll(TRControlMetrics.iconSizeOf(uiSize)),
      minimumSize: WidgetStatePropertyAll(Size(0, rowHeight)),
      maximumSize: WidgetStatePropertyAll(
        described ? Size.infinite : Size(double.infinity, rowHeight),
      ),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: optionInset ?? TRControlMetrics.inlinePaddingOf(uiSize),
          vertical: inset,
        ),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TRRadii.of(context).sm),
        ),
      ),
      side: const WidgetStatePropertyAll(BorderSide.none),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: WidgetStatePropertyAll(TRControlMetrics.labelStyleOf(uiSize)),
      visualDensity: VisualDensity.standard,
    );
  }
}
