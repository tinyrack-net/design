import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../internal/optical.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../text/text.dart';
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

  /// Set once the request is answered; the card then shows only this line.
  final String? resolvedLabel;

  /// Icon for the resolved line; defaults to [icon].
  final IconData? resolvedIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    final resolved = resolvedLabel;
    if (resolved != null) {
      return Align(
        heightFactor: 1,
        alignment: AlignmentDirectional.topStart,
        child: Semantics(
          container: true,
          label: '$title. $resolved',
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: TRGeneratedSpacing.xs,
            ),
            child: Row(
              spacing: TRSpacing.small,
              children: [
                SizedBox(
                  width: TRGeneratedControlMetrics.mdIconSize,
                  child: Icon(
                    resolvedIcon ?? icon,
                    size: TRGeneratedControlMetrics.mdIconSize,
                    color: colors.textMuted,
                  ),
                ),
                Expanded(
                  child: TRText(
                    '$title · $resolved',
                    variant: TRTextVariant.bodySm,
                    color: TRTextColor.muted,
                  ),
                ),
              ],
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
              padding: const EdgeInsets.symmetric(vertical: TRSpacing.medium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (lead != null) ...[
                    _inset(lead),
                    const SizedBox(height: TRSpacing.extraSmall),
                  ],
                  _inset(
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
                    const SizedBox(height: TRSpacing.extraSmall),
                    _inset(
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
                          ? TRSpacing.extraSmall
                          : TRSpacing.small,
                    ),
                    // Option rows carry their own inset so their hover ink
                    // reaches closer to the frame while glyphs stay on the
                    // text rail.
                    if (body is TRChatRequestOptions)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: TRSpacing.medium - chatRequestRowInset,
                        ),
                        child: body,
                      )
                    else
                      _inset(body),
                  ],
                  if (hasFooter) ...[
                    SizedBox(
                      height: body is TRChatRequestOptions
                          ? TRSpacing.extraSmall
                          : TRSpacing.small,
                    ),
                    Padding(
                      padding: EdgeInsetsDirectional.only(
                        start: edgePadding(
                          TRSpacing.medium,
                          opticalInset(
                            context,
                            secondaryActions.firstOrNull,
                            start: true,
                          ),
                        ),
                        end: edgePadding(
                          TRSpacing.medium,
                          opticalInset(context, actions.lastOrNull),
                        ),
                      ),
                      child: _Footer(
                        secondaryActions: secondaryActions,
                        actions: actions,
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

  static Widget _inset(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: TRSpacing.medium),
    child: child,
  );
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
          size: TRGeneratedControlMetrics.smIconSize,
          color: intent == TRIntent.primary || intent == TRIntent.neutral
              ? colors.textMuted
              : colors.foregroundFor(intent),
        ),
        Flexible(
          child: TRText(
            text,
            variant: TRTextVariant.caption,
            color: TRTextColor.muted,
            truncate: true,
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
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: TRSpacing.small,
    children: [
      ...secondaryActions,
      Expanded(
        child: Wrap(
          alignment: WrapAlignment.end,
          spacing: TRSpacing.small,
          runSpacing: TRSpacing.small,
          children: actions,
        ),
      ),
    ],
  );
}
