import 'package:material_ui/material_ui.dart';

import '../../generated/tokens.g.dart';
import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../text/text.dart';

/// A request from an assistant that waits for the reader: approve an action,
/// choose an option, fill a form, connect an account.
///
/// While pending, the card shows [body] and [actions] in a framed surface so
/// it stands apart from the transcript. Once resolved it collapses to a
/// single line, [resolvedLabel], so answered requests read as history and do
/// not invite a second answer.
///
/// The card owns the frame, spacing and the pending/resolved transition. The
/// caller owns the content (fields, option buttons) and what the actions do.
class TRChatRequestCard extends StatelessWidget {
  const TRChatRequestCard({
    required this.icon,
    required this.title,
    this.description,
    this.body,
    this.maxWidth = TRMeasurements.measureXl,
    this.actions = const <Widget>[],
    this.intent = TRIntent.primary,
    this.resolvedLabel,
    this.resolvedIcon,
    super.key,
  });

  final IconData icon;
  final String title;

  /// Supporting text under the title, e.g. why the assistant asks.
  final String? description;

  /// Request content: a form, a preview of the action, a list of options.
  final Widget? body;

  /// Upper bound for the pending surface. Wider forms can opt into overlayWidthMd.
  final double maxWidth;

  /// Buttons at the end of the card, safest first.
  final List<Widget> actions;

  /// Colors the leading badge: primary for questions and forms, warning for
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
    return Align(
      heightFactor: 1,
      alignment: AlignmentDirectional.topStart,
      child: resolved != null
          ? Semantics(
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
            )
          : ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(
                      color: colors.border,
                      width: TRGeneratedBorders.defaultWidth,
                    ),
                    borderRadius: const BorderRadius.all(TRRadii.large),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(TRSpacing.large),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      spacing: TRSpacing.medium,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: TRSpacing.medium,
                          children: [
                            _IntentBadge(icon: icon, intent: intent),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: TRSpacing.extraSmall,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: TRText(
                                      title,
                                      variant: TRTextVariant.headingSm,
                                    ),
                                  ),
                                  if (description case final description?)
                                    TRText(
                                      description,
                                      variant: TRTextVariant.bodySm,
                                      color: TRTextColor.muted,
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        ?body,
                        if (actions.isNotEmpty)
                          Wrap(
                            spacing: TRSpacing.small,
                            runSpacing: TRSpacing.small,
                            children: actions,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// The square icon badge at the start of a pending request.
class _IntentBadge extends StatelessWidget {
  const _IntentBadge({required this.icon, required this.intent});

  final IconData icon;
  final TRIntent intent;

  @override
  Widget build(BuildContext context) {
    final colors = context.tinyrackTheme;
    const size = TRGeneratedControlMetrics.mdHeight;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.surfaceFor(intent),
        borderRadius: const BorderRadius.all(TRRadii.medium),
      ),
      child: Icon(
        icon,
        size: TRGeneratedControlMetrics.mdIconSize,
        color: colors.foregroundFor(intent),
      ),
    );
  }
}
