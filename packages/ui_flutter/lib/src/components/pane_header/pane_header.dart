import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import '../../tokens.dart';
import '../../types.dart';
import '../../ui_density.dart';
import '../separator/separator.dart';

/// Shared title, description, and action chrome for one application pane.
class TRPaneHeader extends StatelessWidget {
  const TRPaneHeader({
    required this.title,
    this.description,
    this.leading,
    this.actions = const <Widget>[],
    this.contentMaxWidth,
    this.divider = true,
    super.key,
  });

  /// The pane's primary heading.
  final Widget title;

  /// Optional supporting text rendered below [title].
  final Widget? description;

  /// Optional content before the title group, such as a Back action.
  final Widget? leading;

  /// Actions associated with the entire pane.
  ///
  /// Actions wrap onto additional rows when they do not fit the pane width.
  final List<Widget> actions;

  /// Optional maximum width for the header identity and action rail.
  ///
  /// The divider continues to span the complete pane. A pane whose body caps
  /// and centres its readable content can pass the same cap here so its title,
  /// actions, and body retain one leading edge on a wide window.
  final double? contentMaxWidth;

  /// Whether to separate the header from the pane body.
  final bool divider;

  /// Height a header rests at in [context], with or without controls.
  ///
  /// The header token, or the scope's control plus the header's block inset
  /// when that is taller: a header must hold its own controls without growing,
  /// or a header with a back button stands taller than the one beside it and
  /// their rules part. [TRAppShellHeader] and product chrome that sits beside
  /// a pane header (a sidebar brand bar) use the same height.
  static double restingHeightOf(BuildContext context) {
    final comfortable = TRUiDensityScope.of(context) == TRUiDensity.comfortable;
    final base = comfortable
        ? TRMeasurements.headerHeight + TRSpacing.large
        : TRMeasurements.headerHeight;
    final control = TRControlMetrics.heightOf(
      TRUiDensityScope.resolveSize(context, null),
    );
    return math.max(base, control + TRSpacing.small * 2);
  }

  @override
  Widget build(BuildContext context) {
    // A resting height rather than an inset that the content adds to. Sized by
    // its contents, a header carrying an action stood a control taller than a
    // title-only one, so two panes side by side put their titles and their
    // rules on different lines. The inset that remains is breathing room for
    // content that outgrows the resting height, not the thing that sets it.
    final minHeight = TRPaneHeader.restingHeightOf(context);
    final content = Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      // Centres the runs inside the resting height, so a short identity sits
      // on the header's middle line rather than against its top inset.
      runAlignment: WrapAlignment.center,
      spacing: TRSpacing.extraLarge,
      runSpacing: TRSpacing.medium,
      children: <Widget>[
        _TRPaneHeaderIdentity(
          title: title,
          description: description,
          leading: leading,
        ),
        if (actions.isNotEmpty)
          Wrap(
            spacing: TRSpacing.small,
            runSpacing: TRSpacing.small,
            children: actions,
          ),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              TRSpacing.extraLarge,
              TRSpacing.small,
              TRSpacing.extraLarge,
              TRSpacing.small,
            ),
            child: contentMaxWidth == null
                ? content
                : Align(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: contentMaxWidth!),
                      child: SizedBox(width: double.infinity, child: content),
                    ),
                  ),
          ),
        ),
        if (divider)
          const TRSeparator(
            orientation: TRSeparatorOrientation.horizontal,
            variant: TRSeparatorVariant.muted,
          ),
      ],
    );
  }
}

class _TRPaneHeaderIdentity extends StatelessWidget {
  const _TRPaneHeaderIdentity({
    required this.title,
    required this.description,
    required this.leading,
  });

  final Widget title;
  final Widget? description;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: DefaultTextStyle.merge(
            style: TRTypography.resolve(context, TRTextVariant.headingSm),
            child: title,
          ),
        ),
        if (description case final description?) ...<Widget>[
          const SizedBox(height: TRSpacing.extraSmall),
          DefaultTextStyle.merge(
            style: TRTypography.resolve(
              context,
              TRTextVariant.bodySm,
            ).copyWith(color: context.tinyrackTheme.textMuted),
            child: description,
          ),
        ],
      ],
    );
    final leading = this.leading;
    if (leading == null) return content;
    // A title can itself be a row of controls, taller than one text line.
    // Centre its actual box unless supporting text needs a first-line anchor.
    if (description == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          leading,
          const SizedBox(width: TRSpacing.medium),
          Flexible(child: content),
        ],
      );
    }
    // The leading control sits on the title's line, whatever its size. It is
    // a control of the scope's size (a back or menu button), so the line it
    // centres on is that control's height: the title gets half the
    // difference as top inset and the control is centred within the line.
    // Top-aligned, a control taller than the title's line box left the title
    // riding high; a description below the title must not move the control
    // either, which centring the whole row would do.
    final titleStyle = TRTypography.resolve(context, TRTextVariant.headingSm);
    final titleLine =
        MediaQuery.textScalerOf(context).scale(titleStyle.fontSize!) *
        titleStyle.height!;
    final control = TRControlMetrics.heightOf(
      TRUiDensityScope.resolveSize(context, null),
    );
    final line = math.max(control, titleLine);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: line,
          child: Center(widthFactor: 1, child: leading),
        ),
        const SizedBox(width: TRSpacing.medium),
        Flexible(
          child: Padding(
            padding: EdgeInsets.only(top: (line - titleLine) / 2),
            child: content,
          ),
        ),
      ],
    );
  }
}
