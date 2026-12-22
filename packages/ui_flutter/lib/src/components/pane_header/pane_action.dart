part of 'pane_header.dart';

/// A header command. Omit [icon] for a persistent label such as Save.
class TRPaneAction {
  const TRPaneAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.iconOnly = false,
    this.intent = TRIntent.neutral,
    this.loading = false,
  }) : assert(!iconOnly || icon != null);
  final String label;
  final IconData? icon;
  final bool iconOnly;
  final TRIntent intent;
  final bool loading;
  final VoidCallback? onPressed;
}

class _PaneActionRow extends StatelessWidget {
  const _PaneActionRow({
    required this.identity,
    required this.actions,
    required this.title,
    required this.leadingWidth,
    this.endInset = 0,
    this.minimumEnd = 0,
  });
  final Widget identity;
  final Widget title;
  final double leadingWidth;
  final double endInset, minimumEnd;
  final List<TRPaneAction> actions;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final touch = TRUiDensityScope.of(context) == TRUiDensity.comfortable;
      final target = TRUiDensityScope.resolveSize(context, null);
      final side = TRControlMetrics.heightOf(target);
      final gap = touch ? 0.0 : TRSpacing.small;
      final available = constraints.maxWidth - endInset;
      final compact = available < TRPaneHeader.compactWidth;
      double measure(String value, TextStyle style) {
        final painter = TextPainter(
          text: TextSpan(text: value, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final width = painter.width.ceilToDouble();
        painter.dispose();
        return width;
      }

      final heading = title;
      final titleWidth = heading is Text && heading.data != null
          ? measure(
              heading.data!,
              TRTypography.resolve(context, TRTextVariant.headingSm),
            )
          : TRPaneHeader.compactWidth / 3;
      final budget = available - leadingWidth - titleWidth - TRSpacing.medium;
      double width(TRPaneAction action, bool collapse) {
        if (action.iconOnly || (collapse && action.icon != null)) return side;
        return math.max(
          side,
          measure(action.label, TRControlMetrics.labelStyleOf(target)) +
              2 * TRControlMetrics.buttonInsetOf(target) +
              (action.icon == null && !action.loading
                  ? 0
                  : TRControlMetrics.iconSizeOf(
                          action.loading ? TRUiSize.md : target,
                        ) +
                        TRControlMetrics.gapOf(target)),
        );
      }

      double total(bool secondary, bool last) => actions.indexed.fold<double>(
        gap * (actions.length - 1),
        (sum, item) =>
            sum +
            width(item.$2, item.$1 == actions.length - 1 ? last : secondary),
      );
      final hideSecondary = compact || total(false, false) > budget;
      final hideLast = compact || total(hideSecondary, false) > budget;
      final overflow =
          actions.length > 2 && (compact || total(true, true) > budget);
      Widget button(TRPaneAction action, bool collapse) {
        final icon = action.icon;
        final primary = action.intent == TRIntent.primary;
        final iconOnly = icon != null && (collapse || action.iconOnly);
        return iconOnly
            ? TRIconButton(
                uiSize: target,
                icon: Icon(icon),
                label: action.label,
                intent: action.intent,
                appearance: primary ? TRAppearance.solid : TRAppearance.ghost,
                loading: action.loading,
                onPressed: action.onPressed,
              )
            : TRButton(
                uiSize: target,
                intent: action.intent,
                appearance: primary ? TRAppearance.solid : TRAppearance.outline,
                leading: icon == null ? null : Icon(icon),
                loading: action.loading,
                onPressed: action.onPressed,
                child: Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
      }

      final secondary = actions.take(actions.length - 1);
      final last = button(actions.last, hideLast);
      return Padding(
        padding: EdgeInsetsDirectional.only(
          end: math.max(
            minimumEnd,
            edgePadding(endInset, opticalInset(context, last)),
          ),
        ),
        child: Row(
          children: [
            Expanded(child: identity),
            const SizedBox(width: TRSpacing.medium),
            _FloatingGroup(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (overflow) ...[
                    TRMenu.icon(
                      uiSize: target,
                      icon: const Icon(LucideIcons.ellipsis),
                      label: MaterialLocalizations.of(
                        context,
                      ).moreButtonTooltip,
                      menuChildren: [
                        for (final action in secondary)
                          TRMenuItem(
                            leadingIcon: action.icon == null
                                ? null
                                : Icon(action.icon),
                            onPressed: action.loading ? null : action.onPressed,
                            child: Text(action.label),
                          ),
                      ],
                    ),
                    SizedBox(width: gap),
                  ] else
                    for (final action in secondary) ...[
                      button(action, hideSecondary),
                      SizedBox(width: gap),
                    ],
                  last,
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
