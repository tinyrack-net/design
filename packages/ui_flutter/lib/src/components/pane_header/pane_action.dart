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

  /// In a session header only a primary [iconOnly] command is filled.
  /// Labelled commands stay neutral, also when they collapse to their icon.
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
    this.session = false,
    this.endInset = 0,
    this.minimumEnd = 0,
  });
  final bool session;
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
      final room = available - leadingWidth - TRSpacing.medium;
      final rail = math.max(side, room - TRMeasurements.measureXs);
      final budget = session
          ? math.min(room - titleWidth, rail)
          : room - titleWidth;
      final inset = session
          ? TRControlMetrics.ghostInsetOf(target)
          : TRControlMetrics.buttonInsetOf(target);
      double width(TRPaneAction action, bool collapse) {
        if (action.iconOnly || (collapse && action.icon != null)) return side;
        return math.max(
          side,
          measure(action.label, TRControlMetrics.labelStyleOf(target)) +
              2 * inset +
              (action.icon == null && (session || !action.loading)
                  ? 0
                  : TRControlMetrics.iconSizeOf(target) +
                        TRControlMetrics.gapOf(target)),
        );
      }

      double total(bool secondary, bool last) => actions.indexed.fold<double>(
        gap * (actions.length - 1),
        (sum, item) =>
            sum +
            width(item.$2, item.$1 == actions.length - 1 ? last : secondary),
      );
      // Session chrome has two slots. Reserve the final command before
      // considering earlier labels; documents can use the full toolbar.
      final menuOnly = session && actions.length > 1 && room < 2 * side + gap;
      final overflow = session
          ? menuOnly ||
                actions.length > 2 ||
                (actions.length == 2 &&
                    actions.first.icon == null &&
                    total(true, true) > rail)
          : actions.length > 2 && (compact || total(true, true) > budget);
      final hideSecondary = compact || overflow || total(false, false) > budget;
      final hideLast =
          compact ||
          (overflow && session
              ? side + gap + width(actions.last, false) > budget
              : total(hideSecondary, false) > budget);

      Widget button(TRPaneAction action, bool collapse) {
        final icon = action.icon;
        final intent =
            session && !(action.iconOnly && action.intent == TRIntent.primary)
            ? TRIntent.neutral
            : action.intent;
        final primary = intent == TRIntent.primary;
        final iconOnly = icon != null && (collapse || action.iconOnly);
        return iconOnly
            ? TRIconButton(
                uiSize: target,
                icon: Icon(icon),
                label: action.label,
                intent: intent,
                appearance: primary ? TRAppearance.solid : TRAppearance.ghost,
                loading: action.loading,
                onPressed: action.onPressed,
              )
            : TRButton(
                uiSize: target,
                intent: intent,
                appearance: session ? TRAppearance.ghost : TRAppearance.solid,
                leading: icon == null ? null : Icon(icon),
                loading: action.loading,
                onPressed: action.onPressed,
                loadingLabel: session ? action.label : null,
                child: Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              );
      }

      final prefix = !session || actions.length == 1
          ? 0.0
          : gap + (overflow ? side : width(actions.first, hideSecondary));
      final secondary = actions.take(actions.length - (menuOnly ? 0 : 1));
      final pending = session
          ? secondary.where((action) => action.loading).firstOrNull
          : null;
      final last = button(actions.last, hideLast);
      // A labelled icon aligns its group surface as before; standalone
      // ghost text and glyphs reclaim their transparent trailing margin.
      final optical = menuOnly
          ? TRControlMetrics.iconInsetOf(target)
          : session && last is TRButton && last.leading != null
          ? 0.0
          // Filled or not, a session icon mirrors the leading control.
          : session && last is TRIconButton
          ? TRControlMetrics.iconInsetOf(target)
          : opticalInset(context, last);
      Widget command(Widget child, double limit) => session && child is TRButton
          ? ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: side,
                maxWidth: math.max(side, limit),
              ),
              child: child,
            )
          : child;
      return Padding(
        padding: EdgeInsetsDirectional.only(
          end: math.max(minimumEnd, edgePadding(endInset, optical)),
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
                      icon: pending == null
                          ? const Icon(LucideIcons.ellipsis)
                          : TRSpinner(
                              uiSize: target.visual,
                              label: pending.label,
                            ),
                      label: [
                        MaterialLocalizations.of(context).moreButtonTooltip,
                        ?pending?.label,
                      ].join(' · '),
                      menuChildren: [
                        for (final action in secondary)
                          TRMenuItem(
                            leadingIcon: action.icon == null
                                ? null
                                : Icon(action.icon),
                            onPressed: action.loading ? null : action.onPressed,
                            child: Text(
                              action.label,
                              maxLines: session ? 1 : null,
                              overflow: session ? TextOverflow.ellipsis : null,
                            ),
                          ),
                      ],
                    ),
                    if (!menuOnly) SizedBox(width: gap),
                  ] else
                    for (final action in secondary) ...[
                      command(button(action, hideSecondary), prefix - gap),
                      SizedBox(width: gap),
                    ],
                  if (!menuOnly) command(last, rail - prefix),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
