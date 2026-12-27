import 'package:material_ui/material_ui.dart';

import '../../internal/framed_actions.dart';
import '../../internal/settings_field.dart';
import '../../generated/tokens.g.dart';
import '../../internal/optical.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../ui_density.dart';
import '../button/button.dart';
import '../../types.dart';
import '../text/text.dart';
import '../tree_nav/tree_nav.dart' show TRSettingsForm;
import 'chat_request_parts.dart';

/// A request from an assistant that waits for the reader: approve an action,
/// choose an option, fill a form, connect an account.
///
/// While pending, the card is one dense surface up to [maxWidth]: an optional
/// context line ([eyebrow] or a custom [header] such as
/// [TRChatRequestSteps]), the [title], the [body] and a footer. Once resolved
/// it collapses to a single line, [resolvedLabel], so answered requests read
/// as history and do not invite a second answer.
///
/// The card owns the frame, every gap and the footer layout. The footer puts
/// [secondaryActions] (skip, not now, decline) at the start and [actions] at
/// the end, safest first, so the primary action always sits at the trailing
/// corner. The caller owns the content and what the actions do.
class TRChatRequestCard extends StatelessWidget {
  const TRChatRequestCard({
    required this.icon,
    required this.title,
    this.eyebrow,
    this.header,
    this.description,
    this.body,
    this.maxWidth = TRMeasurements.overlayWidthMd,
    this.actions = const <Widget>[],
    this.secondaryActions = const <Widget>[],
    this.intent = TRIntent.primary,
    this.resolvedLabel,
    this.resolvedIcon,
    super.key,
  }) : assert(
         eyebrow == null || header == null,
         'Use either an eyebrow line or a custom header.',
       );

  /// Leads the [eyebrow] line and the resolved line.
  final IconData icon;
  final String title;

  /// Short context above the title: where the request goes or what it acts
  /// on, e.g. a host or an environment. The icon is tinted by [intent].
  final String? eyebrow;

  /// Replaces the eyebrow line, e.g. with [TRChatRequestSteps].
  final Widget? header;

  /// Supporting text under the title.
  final String? description;

  /// Request content: a form, a preview of the action, a list of options.
  final Widget? body;

  /// Upper bound for the pending surface. The card fills the available width
  /// up to this bound so stacked requests share one edge.
  final double maxWidth;

  /// Buttons at the trailing end of the footer, safest first.
  final List<Widget> actions;

  /// Low-emphasis buttons at the leading end of the footer.
  final List<Widget> secondaryActions;

  /// Tints the eyebrow icon: primary for questions and forms, warning for
  /// actions that change something, danger for destructive ones.
  final TRIntent intent;

  /// Set once the request is answered; the card then shows only this line. It
  /// has the metrics of a joined compact activity row, so place it next to
  /// those rows without a gap.
  final String? resolvedLabel;

  /// Icon for the resolved line; defaults to [icon].
  final IconData? resolvedIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final resolved = resolvedLabel;
    if (resolved != null) {
      // One rhythm with the compact activity rows it sits between.
      final variant = TRUiDensityScope.of(context) == TRUiDensity.comfortable
          ? TRTextVariant.caption
          : TRTextVariant.bodySm;
      final style = TRTypography.resolve(context, variant);
      return Align(
        heightFactor: 1,
        alignment: AlignmentDirectional.topStart,
        child: Semantics(
          container: true,
          label: '$title. $resolved',
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: TRGeneratedControlMetrics.mdHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: TRGeneratedSpacing.xs,
              ),
              child: Center(
                heightFactor: 1,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: TRSpacing.small,
                  children: [
                    // Centered on the first line, however far the text wraps.
                    SizedBox(
                      width: TRGeneratedControlMetrics.mdIconSize,
                      height: MediaQuery.textScalerOf(
                        context,
                      ).scale(style.fontSize! * style.height!),
                      child: Icon(
                        resolvedIcon ?? icon,
                        size: TRVisualSize.sm.iconSize,
                        color: colors.textMuted,
                      ),
                    ),
                    Expanded(
                      child: TRText(
                        '$title · $resolved',
                        variant: variant,
                        color: TRTextColor.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    final lead =
        header ??
        switch (eyebrow) {
          final text? => _Eyebrow(icon: icon, text: text, intent: intent),
          null => null,
        };
    double insetOf(Widget? action, {bool start = false}) {
      if (action is TRButton && action.appearance == TRAppearance.ghost) {
        return RequestActions.ghostInset(
          TRUiDensityScope.resolveSize(context, action.uiSize),
        );
      }
      return opticalInset(context, action, start: start);
    }

    final start = insetOf(secondaryActions.firstOrNull, start: true);
    final end = insetOf(actions.lastOrNull);
    // Include the painted border and focus clearance. The header is never
    // positioned relative to an individual glyph or a particular language.
    final rail = surfaceRail(TRSpacing.large + TRControlMetrics.borderWidth, [
      start,
      end,
    ], paintedBorder: true);
    Widget inset(Widget child) => Padding(
      padding: EdgeInsets.symmetric(horizontal: rail),
      child: child,
    );
    final hasFooter = actions.isNotEmpty || secondaryActions.isNotEmpty;
    return Align(
      heightFactor: 1,
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              border: Border.all(
                color: colors.border,
                width: TRGeneratedBorders.defaultWidth,
              ),
              borderRadius: const BorderRadius.all(TRRadii.extraLarge),
            ),
            child: Padding(
              padding: EdgeInsets.only(
                top: TRSpacing.large + TRControlMetrics.borderWidth,
                bottom:
                    (hasFooter ? TRSpacing.medium : TRSpacing.large) +
                    TRControlMetrics.borderWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (lead != null) ...[
                    inset(lead),
                    const SizedBox(height: TRSpacing.small),
                  ],
                  inset(
                    Semantics(
                      header: true,
                      child: TRText(
                        title,
                        variant: TRTextVariant.body,
                        weight: TRTextWeight.heading,
                      ),
                    ),
                  ),
                  if (description case final description?) ...[
                    const SizedBox(height: TRSpacing.small),
                    inset(
                      TRText(
                        description,
                        variant: TRTextVariant.bodySm,
                        color: TRTextColor.muted,
                      ),
                    ),
                  ],
                  if (body case final body?) ...[
                    SizedBox(
                      height: body is TRChatRequestOptions
                          ? TRSpacing.small
                          : TRSpacing.large,
                    ),
                    // Option rows carry their own inset so their hover ink
                    // reaches closer to the frame while glyphs stay on the
                    // text rail.
                    if (body is TRChatRequestOptions)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: rail - chatRequestRowInset,
                        ),
                        child: body,
                      )
                    else if (body is TRSettingsForm)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: TRControlMetrics.borderWidth,
                        ),
                        child: RequestFormRail(
                          inset: rail - TRControlMetrics.borderWidth,
                          child: body,
                        ),
                      )
                    else
                      inset(FramedFields(child: body)),
                  ],
                  if (hasFooter) ...[
                    const SizedBox(height: TRSpacing.medium),
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: edgePadding(rail, start),
                        end: edgePadding(rail, end),
                      ),
                      child: FramedActions(
                        child: RequestActions(
                          child: _Footer(
                            secondaryActions: secondaryActions,
                            actions: actions,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Context line above the title. The icon carries the intent.
class _Eyebrow extends StatelessWidget {
  const _Eyebrow({
    required this.icon,
    required this.text,
    required this.intent,
  });

  final IconData icon;
  final String text;
  final TRIntent intent;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    return Row(
      spacing: TRSpacing.extraSmall,
      children: [
        Icon(
          icon,
          size: TRVisualSize.sm.iconSize,
          color: intent == TRIntent.primary || intent == TRIntent.neutral
              ? colors.textMuted
              : colors.foregroundFor(intent),
        ),
        Flexible(
          child: TRText(
            text,
            variant: TRTextVariant.caption,
            color: TRTextColor.muted,
          ),
        ),
      ],
    );
  }
}

/// Secondary actions hug the start; primary actions wrap from the end.
class _Footer extends StatelessWidget {
  const _Footer({required this.secondaryActions, required this.actions});

  final List<Widget> secondaryActions;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    Widget group(List<Widget> children, WrapAlignment alignment) => Wrap(
      alignment: alignment,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TRSpacing.small,
      runSpacing: TRSpacing.small,
      children: children,
    );
    final primary = group(actions, WrapAlignment.end);
    final secondary = group(secondaryActions, WrapAlignment.start);
    if (secondaryActions.isEmpty) return primary;
    if (actions.isEmpty) return secondary;
    // Move the primary group as a unit before separating a command from
    // its options menu. Both groups get the full width on narrow cards.
    return OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      spacing: TRSpacing.small,
      overflowSpacing: TRSpacing.small,
      overflowAlignment: OverflowBarAlignment.end,
      children: [secondary, primary],
    );
  }
}
